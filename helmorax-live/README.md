# Helmorax Live

Real-time voice conversation interface for Helmorax (Nemotron 3 Ultra via OpenClaw).

## Features

- **Real-time STT**: Faster-Whisper Base (CPU, INT8, PT-BR) with Silero VAD
- **LLM Integration**: Native OpenClaw Gateway integration (`openclaw/main` agent)
- **TTS**: Edge TTS with Thalita Multilingual voice
- **WebSocket API**: Bidirectional audio streaming with VAD
- **Hands-free & Push-to-Talk**: Voice activity detection + manual mode
- **Barge-in**: Interrupt assistant speech naturally

## Architecture

```
Browser (WebGL UI) ←→ WebSocket (18790) ←→ FastAPI Backend
                                                    ↓
                                            Faster-Whisper (STT)
                                                    ↓
                                            OpenClaw Gateway (18789) → Nemotron 3 Ultra
                                                    ↓
                                            Edge TTS (Thalita) → Audio playback
```

## Quick Start

```bash
# 1. Set gateway token
export OPENCLAW_GATEWAY_TOKEN="your-gateway-token"

# 2. Install dependencies
cd backend
pip install -r requirements.txt

# 3. Run backend
uvicorn main:app --host 0.0.0.0 --port 18790

# 4. Open frontend
open frontend/index.html
```

## Configuration

| Variable | Required | Description |
|----------|----------|-------------|
| `OPENCLAW_GATEWAY_TOKEN` | Yes | OpenClaw Gateway bearer token |
| `GATEWAY_URL` | No | Default: `http://localhost:18789` |
| `TTS_VOICE` | No | Default: `pt-BR-ThalitaMultilingualNeural` |

## API

### WebSocket `/ws`

**Client → Server**: Binary audio chunks (16kHz, 16-bit mono PCM)

**Server → Client**: JSON messages
- `{"type": "welcome", "session_id": "..."}`
- `{"type": "response_text", "text": "..."}`
- `{"type": "response_audio", "audio": "<hex>", "format": "mp3"}`

### Health Check

```
GET /health
```

## Security

- Gateway token via environment variable only
- Backend binds to loopback by default
- Tailscale for secure remote access
- No public ports exposed

## License

MIT