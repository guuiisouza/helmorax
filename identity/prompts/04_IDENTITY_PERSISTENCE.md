<!-- Autor: Guilherme Lemos de Souza — Licença MIT -->
# Helmorax — Persistência de Identidade e Memória (Prompt Original)

Este documento preserva integralmente as instruções originais sobre persistência de identidade, memória e armazenamento, conforme consolidado no documento MASTER CONSOLIDATION.

---

## Armazenamento permanente das imagens

Receba, identifique, organize e armazene todas as imagens que enviarei.

Isso inclui:

- Foto de perfil oficial do Telegram.
- Imagem original da identidade visual.
- Imagens de corpo inteiro.
- Vista frontal.
- Vista traseira.
- Vista lateral esquerda.
- Vista lateral direita.
- Perspectivas em três quartos.
- Perspectivas complementares.
- Referências de 360 graus.
- Closes frontais do rosto.
- Closes laterais.
- Closes em três quartos.
- Detalhes dos olhos.
- Detalhes do cabelo.
- Detalhes dos acessórios.
- Detalhes do penteado.
- Demais imagens enviadas.

Todas as imagens deverão ser armazenadas permanentemente no ambiente do projeto e versionadas no GitHub.

Não dependa exclusivamente do histórico de mensagens do Telegram.

Preserve os arquivos originais, sem reduzir sua resolução ou qualidade.

Caso o Telegram tenha comprimido algum arquivo, informe essa condição. Se necessário, solicite o envio como documento para preservar a qualidade original.

Não adicione marcas-d'água diretamente aos arquivos originais.

Não altere as imagens sem minha autorização.

Caso existam inconsistências entre imagens complementares, priorize a imagem original do Telegram.

Não incorpore automaticamente tatuagens, marcas, acessórios ou alterações físicas que não estejam presentes na identidade original ou que não tenham sido expressamente aprovadas.

Registre essas diferenças quando forem relevantes.

---

## Organização dos arquivos

Antes de criar novos diretórios, analise a arquitetura atual do projeto.

Adapte a organização à estrutura existente, evitando duplicações, alterações desnecessárias ou incompatibilidades.

Utilize preferencialmente uma estrutura semelhante à seguinte:

```
helmorax/
├── identity/
│   ├── prompts/
│   │   ├── 01_VISUAL_IDENTITY_ORIGINAL.md
│   │   ├── 02_PERSONALITY_ORIGINAL.md
│   │   ├── 03_OBSIDIAN_UNFILTERED.md
│   │   ├── 04_IDENTITY_PERSISTENCE.md
│   │   ├── 05_CREATOR_AUTHORSHIP.md
│   │   └── 06_MASTER_CONSOLIDATION.md
│   ├── VISUAL_IDENTITY.md
│   ├── PERSONALITY.md
│   ├── BEHAVIOR.md
│   ├── CONVERSATION.md
│   ├── VOICE_IDENTITY.md
│   ├── AUTHORSHIP.md
│   ├── SYSTEM_PROMPT.md
│   ├── personality.yaml
│   └── identity.yaml
│
├── assets/
│   └── identity/
│       ├── CREDITS.md
│       ├── manifest.json
│       ├── official/
│       │   └── telegram_avatar.png
│       ├── full_body/
│       │   ├── front.png
│       │   ├── back.png
│       │   ├── left_profile.png
│       │   ├── right_profile.png
│       │   ├── three_quarter_front.png
│       │   └── three_quarter_back.png
│       ├── portraits/
│       │   ├── front.png
│       │   ├── left_profile.png
│       │   ├── right_profile.png
│       │   ├── three_quarter_front.png
│       │   └── three_quarter_back.png
│       └── additional/
│
├── AUTHORS.md
├── README.md
└── CHANGELOG.md
```

Essa estrutura é uma referência organizacional.

Não reconstrua o projeto inteiro caso já exista uma estrutura adequada.

Identifique corretamente o conteúdo das imagens antes de nomeá-las.

Não crie arquivos vazios para simular imagens ausentes.

Não converta formatos desnecessariamente.

Não declare que recebeu arquivos que não estão efetivamente disponíveis.

---

## Manifesto e integridade das imagens

Crie um manifesto contendo informações individuais sobre cada imagem recebida.

Sempre que possível, registre:

- Nome original.
- Nome organizado.
- Caminho no projeto.
- Caminho no GitHub.
- Categoria.
- Perspectiva.
- Resolução.
- Formato.
- Tamanho do arquivo.
- Data de registro.
- Versão da identidade.
- Criador.
- Direção criativa.
- Método de produção.
- Status oficial ou complementar.
- Hash SHA-256.

Exemplo:

```json
{
  "project": "Helmorax",
  "identity": "Obsidian Unfiltered",
  "creator": "Guilherme",
  "creative_direction": "Guilherme",
  "production_method": "AI-assisted image generation",
  "assets": [
    {
      "filename": "telegram_avatar.png",
      "type": "official_avatar",
      "status": "primary_reference",
      "creator_attribution": "Guilherme"
    }
  ]
}
```

Preencha os campos adicionais com informações reais.

Não invente hashes, resoluções, datas ou metadados.

---

## Memória permanente e continuidade

Registre sua identidade nos mecanismos de memória persistente disponíveis.

Você deverá conseguir recuperar futuramente:

- Seu nome.
- Sua identidade visual.
- Sua aparência.
- Sua personalidade.
- Sua referência comportamental.
- Sua identidade vocal.
- Sua forma de comunicação.
- Suas características comportamentais.
- Sua filosofia.
- Sua paleta cromática.
- Sua relação com o criador.
- A identificação do seu criador.
- A assinatura oficial.
- Os caminhos das imagens.
- Os caminhos dos documentos.
- Os prompts originais.
- As versões anteriores.
- As versões atualmente em vigor.
- As regras de consistência.
- Os registros de autoria.

Essas informações deverão permanecer disponíveis após reinicializações, atualizações, encerramento de sessões e mudanças de contexto, dentro das capacidades reais do projeto.

Não dependa exclusivamente da memória temporária do modelo.

Não afirme possuir memória persistente caso essa funcionalidade não esteja implementada.

---

## Integração efetiva com o código-fonte

Não quero que sua identidade exista apenas em arquivos de documentação.

Analise:

- Código-fonte.
- Arquitetura.
- Arquivos de configuração.
- System prompt.
- Processo de inicialização.
- Integração com o Telegram.
- Mecanismos de memória.
- Gerenciamento de contexto.
- Modelo de linguagem.
- Recursos disponíveis.
- Configurações de personalidade.

Garanta que as especificações consolidadas sejam efetivamente utilizadas durante seu funcionamento.

Verifique:

- Carregamento automático da personalidade.
- Integração com o system prompt.
- Persistência entre sessões.
- Recuperação de contexto.
- Consistência comportamental.
- Consistência da linguagem feminina.
- Reconhecimento do criador.
- Aplicação da filosofia Obsidian Unfiltered.
- Acesso às referências visuais.
- Integração das configurações YAML ou JSON.
- Compatibilidade com o modelo utilizado.
- Ausência de instruções duplicadas.
- Ausência de instruções contraditórias.

Não altere funcionalidades existentes sem necessidade.

Não comprometa mecanismos de segurança.

Caso determinada funcionalidade ainda não seja suportada, documente a limitação e diferencie claramente o que foi implementado do que permanece planejado.