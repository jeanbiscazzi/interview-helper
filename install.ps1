# Interview Helper - instalador Windows
# Uso normal: clique duas vezes em install.bat
# Uso avançado: powershell -ExecutionPolicy Bypass -File install.ps1 [-GroqKey ...] [-OpenRouterKey ...] [-Autostart] [-NoAutostart] [-NoLaunch]
param(
  [string]$GroqKey = "",
  [string]$OpenRouterKey = "",
  [switch]$Autostart,
  [switch]$NoAutostart,
  [switch]$NoLaunch
)
$ErrorActionPreference = "Stop"
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Here

function Write-Step($msg) { Write-Host ""; Write-Host "==> $msg" -ForegroundColor Cyan }
function Stop-Install($msg) { Write-Host ""; Write-Host "ERRO: $msg" -ForegroundColor Red; exit 1 }

# 1. Python 3.10+
Write-Step "Procurando Python 3.10 ou mais novo"
$py = $null
$cands = @(@{ exe = "py"; args = @("-3") }, @{ exe = "python"; args = @() })
foreach ($cand in $cands) {
  try {
    $a = $cand.args
    $v = & $cand.exe @a -c "import sys; print('%d.%d' % sys.version_info[:2])" 2>$null
    if ($LASTEXITCODE -eq 0 -and "$v" -match '^3\.(\d+)$' -and [int]$Matches[1] -ge 10) { $py = $cand; break }
  } catch {}
}
if (-not $py) {
  Stop-Install "Python 3.10+ não encontrado. Instale em https://www.python.org/downloads/ (marque 'Add python.exe to PATH') ou rode: winget install Python.Python.3.12 . Depois rode o instalador de novo."
}
Write-Host "Python OK: $($py.exe) $($py.args -join ' ') ($v)"

# 2. Ambiente virtual + dependências
Write-Step "Criando ambiente Python isolado (.venv) e instalando dependências"
if (-not (Test-Path ".venv\Scripts\python.exe")) {
  $a = $py.args
  & $py.exe @a -m venv .venv
  if ($LASTEXITCODE -ne 0) { Stop-Install "Falha ao criar .venv" }
}
& .venv\Scripts\python.exe -m pip install -q --upgrade pip
& .venv\Scripts\python.exe -m pip install -q -r requirements.txt
if ($LASTEXITCODE -ne 0) { Stop-Install "Falha ao instalar dependências (pip)" }
Write-Host "Dependências OK"

# 3. Chaves de API (.env)
Write-Step "Configurando chaves de API"
if (Test-Path ".env") {
  Write-Host ".env já existe, mantendo. Para trocar as chaves, edite o arquivo .env nesta pasta."
} else {
  if (-not $GroqKey) {
    Write-Host "Groq (transcrição do áudio, gratuito): crie em https://console.groq.com/keys"
    $GroqKey = Read-Host "Cole sua GROQ_API_KEY (começa com gsk_)"
  }
  if (-not $OpenRouterKey) {
    Write-Host "OpenRouter (gera as respostas, pago por uso): crie em https://openrouter.ai/keys"
    $OpenRouterKey = Read-Host "Cole sua OPENROUTER_API_KEY (começa com sk-or-)"
  }
  $envText = (Get-Content ".env.example" -Raw -Encoding UTF8)
  $envText = $envText -replace '(?m)^GROQ_API_KEY=.*$', ("GROQ_API_KEY=" + $GroqKey.Trim())
  $envText = $envText -replace '(?m)^OPENROUTER_API_KEY=.*$', ("OPENROUTER_API_KEY=" + $OpenRouterKey.Trim())
  [IO.File]::WriteAllText((Join-Path $Here ".env"), $envText, (New-Object System.Text.UTF8Encoding($false)))
  Write-Host ".env criado"
}

# 4. Perfil
if (-not (Test-Path "profile.md")) {
  Copy-Item "profile.example.md" "profile.md"
  Write-Host "profile.md criado a partir do modelo. Preencha com o seu histórico (em inglês)."
}

# 5. Atalhos
Write-Step "Criando atalhos"
$shell = New-Object -ComObject WScript.Shell
$desktop = [Environment]::GetFolderPath("Desktop")
$lnkPath = Join-Path $desktop "Interview Helper.lnk"
$ourTarget = Join-Path $Here "start.bat"
if ((Test-Path $lnkPath) -and ($shell.CreateShortcut($lnkPath).TargetPath -ne $ourTarget)) {
  $lnkPath = Join-Path $desktop "Interview Helper (iniciar).lnk"
}
$lnk = $shell.CreateShortcut($lnkPath)
$lnk.TargetPath = $ourTarget
$lnk.WorkingDirectory = $Here
$lnk.WindowStyle = 7
$lnk.Description = "Abre o Interview Helper"
$lnk.Save()
Write-Host "Atalho '$([IO.Path]::GetFileNameWithoutExtension($lnkPath))' criado na Área de Trabalho"

$doAuto = $false
if ($Autostart) { $doAuto = $true }
elseif (-not $NoAutostart) {
  $ans = Read-Host "Iniciar o servidor automaticamente quando o Windows ligar? (s/N)"
  $doAuto = $ans -match '^[sSyY]'
}
$startup = [Environment]::GetFolderPath("Startup")
$autoLnk = Join-Path $startup "Interview Helper (servidor).lnk"
if ($doAuto) {
  $a = $shell.CreateShortcut($autoLnk)
  $a.TargetPath = Join-Path $Here ".venv\Scripts\pythonw.exe"
  $a.Arguments = '"' + (Join-Path $Here "run_server.py") + '"'
  $a.WorkingDirectory = $Here
  $a.WindowStyle = 7
  $a.Save()
  Write-Host "Servidor vai subir sozinho no login (atalho em shell:startup)"
} elseif (Test-Path $autoLnk) {
  Remove-Item $autoLnk
}

# 6. Abrir
Write-Host ""
Write-Host "Instalação concluída." -ForegroundColor Green
Write-Host "Use o atalho 'Interview Helper' na Área de Trabalho. Abra no Chrome ou Edge."
if (-not $NoLaunch) { & (Join-Path $Here "start.bat") }
