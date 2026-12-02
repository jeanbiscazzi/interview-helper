# Interview Helper

Assistente para entrevistas e reuniões em inglês. Ele escuta a aba da chamada (Google Meet, Zoom web, Teams web), transcreve o que a outra pessoa fala e escreve na hora uma sugestão de resposta em inglês simples, baseada no seu perfil.

Roda só no seu computador (`http://127.0.0.1:8765`). As chaves de API ficam num arquivo local e nunca vão para o navegador.

## Antes de instalar: duas chaves de API

| Serviço | Para quê | Custo | Onde criar |
|---|---|---|---|
| Groq | Transcrever o áudio (Whisper) | Gratuito no plano free | https://console.groq.com/keys |
| OpenRouter | Gerar as respostas (Claude, GPT, Gemini, Llama) | Pago por uso, centavos por entrevista. Coloque US$ 5 de crédito | https://openrouter.ai/keys |

Guarde as duas chaves. O instalador vai pedir.

## Instalar no macOS

1. Instale o Python 3.10 ou mais novo: baixe em https://www.python.org/downloads/macos/ e rode o instalador (ou `brew install python`).
2. Abra o **Terminal** (Cmd+Espaço, digite Terminal) e cole:

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/jeanbiscazzi/interview-helper/main/bootstrap.sh)"
```

3. Cole as chaves quando pedir. Responda `s` se quiser que o servidor ligue sozinho no login (recomendado).
4. Pronto. O app **Interview Helper** fica em `~/Applications`: abra pelo Spotlight (Cmd+Espaço, digite Interview Helper) ou arraste para o Dock.

Os arquivos ficam em `~/interview-helper`. Para **atualizar**, rode o mesmo comando do passo 2. Suas chaves e seu perfil são mantidos.

## Instalar no Windows

1. Instale o Python 3.10+ em https://www.python.org/downloads/ e marque **"Add python.exe to PATH"** na primeira tela.
2. Baixe o projeto: botão verde **Code → Download ZIP** nesta página. Extraia numa pasta fixa (ex.: `Documentos\interview-helper`).
3. Clique duas vezes em **`install.bat`**. Cole as chaves quando pedir.
4. Use o atalho **Interview Helper** criado na Área de Trabalho.

## Instalar no Linux

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/jeanbiscazzi/interview-helper/main/bootstrap.sh)"
```

Depois, `~/interview-helper/start.sh` abre o app.

## Primeiro uso: preencha seu perfil

Abra o app e clique em **Profile and interview context**:

- **Profile**: quem você é, ferramentas, resultados com números, o que você NÃO fez. Escreva em inglês. O assistente nunca inventa experiência fora do que está aqui. (Também dá para editar o arquivo `profile.md` na pasta de instalação.)
- **Interview-specific instructions**: antes de cada chamada, coloque empresa, cargo, quem vai entrevistar e o foco.

## Como usar na chamada

1. Use **Chrome, Edge ou Brave**. Safari e Firefox não capturam o áudio da aba.
2. Abra a chamada numa aba e o Interview Helper em outra janela.
3. Clique **Share meeting tab**, escolha a aba da chamada e **ligue "Also share tab audio"** (Compartilhar áudio da aba).
4. Cada fala da outra pessoa abre um card. Clique **Answer now** (ou `Ctrl+Enter` / `Cmd+Enter`) para gerar a resposta.
5. **Auto answer on silence** responde sozinho quando a pessoa para de falar. Bom para treinar com vídeos; numa chamada real prefira o botão.
6. No fim, **Export** baixa um `.md` com todas as perguntas e respostas.

Seu microfone não entra na transcrição: só o áudio da aba (a outra pessoa).

## Ligar, desligar, desinstalar

| | macOS / Linux | Windows |
|---|---|---|
| Abrir | App Interview Helper, ou `./start.sh` | Atalho na Área de Trabalho, ou `start.bat` |
| Parar o servidor | `./start.sh --stop` | `stop.bat` |
| Trocar chaves ou porta | editar `.env` e reiniciar | editar `.env` e reiniciar |

Desinstalar no macOS:

```bash
~/interview-helper/start.sh --stop
rm -f ~/Library/LaunchAgents/com.interviewhelper.server.plist
rm -rf ~/interview-helper "$HOME/Applications/Interview Helper.app"
```

Desinstalar no Windows: rode `stop.bat`, apague a pasta, o atalho da Área de Trabalho e, se escolheu início automático, o atalho em `shell:startup` (Win+R, digite `shell:startup`).

## Problemas comuns

- **"no tab audio"**: faltou ligar "Also share tab audio" no diálogo de compartilhamento. Compartilhe uma **aba**, não a janela nem a tela inteira.
- **Mac pede permissão de gravação de tela**: Ajustes do Sistema → Privacidade e Segurança → Gravação de Tela → ative o navegador e reabra ele.
- **`stt 401`**: chave Groq errada no `.env`.
- **`llm 401` ou `402`**: chave OpenRouter errada ou sem crédito.
- **Resposta demorando**: troque o modelo para Llama 3.3 70B no menu (mais rápido e barato).
- **O app não abre**: veja o arquivo `server.log` na pasta de instalação. Se a porta 8765 estiver ocupada, mude `PORT=` no `.env`.
- **"python3 não encontrado" no Mac**: o Python que vem com o Xcode é antigo. Instale pelo python.org (passo 1).

## Privacidade

- O áudio vai só para a Groq (transcrição) e o texto só para o OpenRouter (resposta). Nada é gravado em disco, a não ser que você clique em Export.
- `.env` (chaves) e `profile.md` (seu perfil) ficam só na sua máquina e estão no `.gitignore`.

## Arquivos

| Arquivo | O que é |
|---|---|
| `bootstrap.sh` | Instalação por um comando (macOS/Linux): baixa para `~/interview-helper` e roda o `install.sh` |
| `install.sh` / `install.bat` + `install.ps1` | Instaladores: ambiente Python, chaves, perfil, atalhos, início automático |
| `start.sh` / `start.bat` + `start.ps1` | Sobe o servidor em segundo plano e abre o navegador |
| `server.py` | Servidor local (FastAPI) que repassa as chamadas para Groq e OpenRouter |
| `index.html` | O app (página única, instalável como PWA pelo navegador) |
| `profile.example.md` | Modelo de perfil |
| `.env.example` | Modelo de configuração (chaves, modelo padrão, idioma, porta) |
