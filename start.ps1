# Interview Helper - sobe o servidor em segundo plano (se ainda não estiver no ar) e abre o navegador.
# start.ps1 -Stop  derruba o servidor.
param([switch]$Stop, [switch]$NoBrowser)
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Here

$port = 8765
if (Test-Path ".env") {
  $m = Select-String -Path ".env" -Pattern '^\s*PORT\s*=\s*(\d+)' | Select-Object -First 1
  if ($m) { $port = [int]$m.Matches[0].Groups[1].Value }
}
$url = "http://127.0.0.1:$port"

function Test-Up {
  try { $null = Invoke-WebRequest -Uri "$url/sw.js" -UseBasicParsing -TimeoutSec 2; return $true } catch { return $false }
}

if ($Stop) {
  $pids = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue | Select-Object -ExpandProperty OwningProcess -Unique
  foreach ($p in $pids) { Stop-Process -Id $p -Force -ErrorAction SilentlyContinue }
  Write-Host "Servidor parado."
  exit 0
}

if (-not (Test-Path ".venv\Scripts\pythonw.exe")) {
  Write-Host "Ainda não instalado. Rode install.bat primeiro." -ForegroundColor Red
  Start-Sleep -Seconds 5
  exit 1
}

if (-not (Test-Up)) {
  Start-Process -FilePath (Join-Path $Here ".venv\Scripts\pythonw.exe") -ArgumentList ('"' + (Join-Path $Here "run_server.py") + '"') -WorkingDirectory $Here -WindowStyle Hidden
  for ($i = 0; $i -lt 30 -and -not (Test-Up); $i++) { Start-Sleep -Milliseconds 500 }
  if (-not (Test-Up)) {
    Write-Host "O servidor não subiu. Veja o arquivo server.log nesta pasta." -ForegroundColor Red
    Start-Sleep -Seconds 8
    exit 1
  }
}
if (-not $NoBrowser) { Start-Process $url }
