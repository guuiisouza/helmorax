#!/usr/bin/env python3
"""
Helmorax Live - FastAPI WebSocket Backend
Real-time voice conversation with STT (Faster-Whisper) + TTS (Edge TTS) + Nemotron 3 Ultra
"""

import asyncio
import json
import logging
import os
import time
import uuid
from dataclasses import dataclass, field
from typing import Dict, Optional, List
from contextlib import asynccontextmanager

import psutil
from fastapi import FastAPI, WebSocket, WebSocketDisconnect, Request
from fastapi.responses import HTMLResponse, FileResponse
from fastapi.staticfiles import StaticFiles
from fastapi.middleware.cors import CORSMiddleware
from faster_whisper import WhisperModel

# Configuration
MODEL_NAME = "base"
COMPUTE_TYPE = "int8"
DEVICE = "cpu"
LANGUAGE = "pt"
VAD_FILTER = True
VAD_PARAMETERS = {"min_silence_duration_ms": 500, "speech_pad_ms": 300}
SAMPLE_RATE = 16000
CHUNK_DURATION_MS = 500
MAX_BUFFER_SECONDS = 30

TTS_VOICE = "pt-BR-ThalitaMultilingualNeural"

WORKSPACE_ROOT = "/home/Gui/.openclaw/workspace"
VOICE_VENV_PYTHON = f"{WORKSPACE_ROOT}/voice-messages/bin/python"
FRONTEND_DIR = f"{WORKSPACE_ROOT}/helmorax-live/frontend"
STATIC_DIR = f"{WORKSPACE_ROOT}/helmorax-live/static"

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("helmorax-live")

whisper_model: Optional[WhisperModel] = None
model_load_time: float = 0.0


@dataclass
class SessionState:
    session_id: str
    created_at: float = field(default_factory=time.time)
    audio_buffer: bytearray = field(default_factory=bytearray)
    last_process_time: float = field(default_factory=time.time)
    is_processing: bool = False
    is_speaking: bool = False
    current_tts_task: Optional[asyncio.Task] = None
    conversation_history: List[Dict] = field(default_factory=list)
    websocket: Optional[WebSocket] = None


sessions: Dict[str, SessionState] = {}


def get_whisper_model() -> WhisperModel:
    global whisper_model, model_load_time
    if whisper_model is None:
        logger.info("Loading Faster-Whisper model (base, CPU, INT8)...")
        start = time.time()
        whisper_model = WhisperModel(MODEL_NAME, device=DEVICE, compute_type=COMPUTE_TYPE)
        model_load_time = time.time() - start
        logger.info(f"Model loaded in {model_load_time:.2f}s")
    return whisper_model


def transcribe_audio(audio_bytes: bytes) -> str:
    import tempfile
    model = get_whisper_model()
    
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        tmp.write(audio_bytes)
        tmp_path = tmp.name
    
    try:
        segments, info = model.transcribe(
            tmp_path,
            language=LANGUAGE,
            vad_filter=VAD_FILTER,
            vad_parameters=VAD_PARAMETERS
        )
        text = " ".join(seg.text.strip() for seg in segments if seg.text and seg.text.strip()).strip()
        return text
    finally:
        os.unlink(tmp_path)


async def synthesize_tts(text: str) -> bytes:
    import tempfile
    
    with tempfile.NamedTemporaryFile(suffix=".mp3", delete=False) as tmp:
        tmp_path = tmp.name
    
    try:
        proc = await asyncio.create_subprocess_exec(
            VOICE_VENV_PYTHON, "-m", "edge_tts",
            "--voice", TTS_VOICE,
            "--text", text,
            "--write-media", tmp_path,
            stdout=asyncio.subprocess.PIPE,
            stderr=asyncio.subprocess.PIPE
        )
        await proc.wait()
        
        with open(tmp_path, "rb") as f:
            audio_data = f.read()
        return audio_data
    finally:
        if os.path.exists(tmp_path):
            os.unlink(tmp_path)


async def call_nemotron(prompt: str, history: List[Dict]) -> str:
    import httpx
    
    # Build conversation context - the agent already has its system prompt
    messages = []
    
    for msg in history[-10:]:
        messages.append({"role": msg["role"], "content": msg["content"]})
    
    messages.append({"role": "user", "content": prompt})
    
    gateway_url = "http://localhost:18789"
    token = os.getenv("OPENCLAW_GATEWAY_TOKEN")
    if not token:
        raise RuntimeError("OPENCLAW_GATEWAY_TOKEN environment variable not set");
    
    try:
        async with httpx.AsyncClient(timeout=60.0) as client:
            resp = await client.post(
                f"{gateway_url}/v1/chat/completions",
                headers={"Authorization": f"Bearer {token}"},
                json={
                    "model": "openclaw/main",  # Helmorax agent
                    "messages": messages,
                    "temperature": 0.7,
                    "max_tokens": 500,
                    "stream": False
                }
            )
            if resp.status_code == 200:
                data = resp.json()
                return data["choices"][0]["message"]["content"].strip()
            else:
                error_data = resp.json()
                logger.error(f"OpenClaw API error: {error_data}")
                raise Exception(f"OpenClaw API error: {error_data.get('error', {}).get('message', 'Unknown error')}")
    except Exception as e:
        logger.error(f"Nemotron call failed: {e}")
        raise  # Re-raise to avoid silent fallback


async def process_audio_buffer(session: SessionState) -> Optional[str]:
    if len(session.audio_buffer) < SAMPLE_RATE * 2:
        return None
    
    session.is_processing = True
    try:
        import wave
        import io
        
        wav_buffer = io.BytesIO()
        with wave.open(wav_buffer, 'wb') as wf:
            wf.setnchannels(1)
            wf.setsampwidth(2)
            wf.setframerate(SAMPLE_RATE)
            wf.writeframes(session.audio_buffer)
        
        audio_bytes = wav_buffer.getvalue()
        session.audio_buffer.clear()
        
        start = time.time()
        text = transcribe_audio(audio_bytes)
        elapsed = time.time() - start
        
        logger.info(f"Transcription took {elapsed:.2f}s: {text[:100]}")
        return text
    except Exception as e:
        logger.error(f"Transcription error: {e}")
        return None
    finally:
        session.is_processing = False


async def handle_user_message(session: SessionState, text: str):
    if not text or len(text.strip()) < 3:
        return
    
    logger.info(f"User: {text}")
    
    if session.current_tts_task and not session.current_tts_task.done():
        session.current_tts_task.cancel()
        try:
            await session.current_tts_task
        except asyncio.CancelledError:
            pass
    
    session.conversation_history.append({"role": "user", "content": text})
    
    response = await call_nemotron(text, session.conversation_history)
    logger.info(f"Helmorax: {response}")
    
    session.conversation_history.append({"role": "assistant", "content": response})
    
    await session.websocket.send_json({
        "type": "response_text",
        "text": response
    })
    
    async def tts_task():
        try:
            session.is_speaking = True
            audio_data = await synthesize_tts(response)
            session.is_speaking = False
            
            if session.websocket.client_state.name == "CONNECTED":
                await session.websocket.send_json({
                    "type": "response_audio",
                    "audio": audio_data.hex(),
                    "format": "mp3"
                })
        except asyncio.CancelledError:
            session.is_speaking = False
            logger.info("TTS cancelled (barge-in)")
        except Exception as e:
            session.is_speaking = False
            logger.error(f"TTS error: {e}")
    
    session.current_tts_task = asyncio.create_task(tts_task())


@asynccontextmanager
async def lifespan(app: FastAPI):
    logger.info("Starting Helmorax Live backend...")
    get_whisper_model()
    logger.info("Helmorax Live ready")
    yield
    logger.info("Shutting down Helmorax Live...")


app = FastAPI(title="Helmorax Live", lifespan=lifespan)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.mount("/static", StaticFiles(directory=STATIC_DIR), name="static")


@app.get("/")
async def root():
    return FileResponse(f"{FRONTEND_DIR}/index.html")


@app.get("/health")
async def health():
    process = psutil.Process(os.getpid())
    mem = process.memory_info().rss / 1024 / 1024
    system_mem = psutil.virtual_memory()
    
    return {
        "status": "ok",
        "model": MODEL_NAME,
        "model_load_time": model_load_time,
        "process_ram_mb": round(mem, 1),
        "system_ram_available_mb": round(system_mem.available / 1024 / 1024, 1),
        "system_ram_percent": system_mem.percent,
        "active_sessions": len(sessions),
        "uptime_seconds": round(time.time() - app.state.start_time if hasattr(app.state, 'start_time') else 0, 1)
    }


@app.websocket("/ws")
async def websocket_endpoint(websocket: WebSocket):
    await websocket.accept()
    session_id = str(uuid.uuid4())[:8]
    session = SessionState(session_id=session_id, websocket=websocket)
    sessions[session_id] = session
    
    logger.info(f"Session {session_id} connected")
    
    await websocket.send_json({
        "type": "welcome",
        "session_id": session_id,
        "message": "Conexão estabelecida. Helmorax Live ativo."
    })
    
    try:
        while True:
            data = await websocket.receive()
            
            if "bytes" in data:
                audio_chunk = data["bytes"]
                session.audio_buffer.extend(audio_chunk)
                
                now = time.time()
                buffer_duration = len(session.audio_buffer) / SAMPLE_RATE / 2
                
                should_process = (
                    buffer_duration >= CHUNK_DURATION_MS / 1000 or
                    (now - session.last_process_time) > 2.0
                )
                
                if should_process and not session.is_processing:
                    session.last_process_time = now
                    text = await process_audio_buffer(session)
                    if text:
                        await handle_user_message(session, text)
            
            elif "text" in data:
                try:
                    msg = json.loads(data["text"])
                    msg_type = msg.get("type")
                    
                    if msg_type == "ping":
                        await websocket.send_json({"type": "pong"})
                    elif msg_type == "interrupt":
                        if session.current_tts_task and not session.current_tts_task.done():
                            session.current_tts_task.cancel()
                            logger.info(f"Session {session_id}: barge-in interrupt")
                    elif msg_type == "clear_history":
                        session.conversation_history.clear()
                        await websocket.send_json({"type": "history_cleared"})
                        
                except json.JSONDecodeError:
                    pass
                    
    except WebSocketDisconnect:
        logger.info(f"Session {session_id} disconnected")
    except Exception as e:
        logger.error(f"Session {session_id} error: {e}")
    finally:
        sessions.pop(session_id, None)


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=18790, log_level="info")