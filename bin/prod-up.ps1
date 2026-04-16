$ErrorActionPreference = "Stop"

$RootDir = Split-Path -Parent $PSScriptRoot
$EnvFile = Join-Path $RootDir ".env.docker"
$MasterKeyFile = Join-Path $RootDir "config/master.key"
$TempDir = Join-Path $RootDir "tmp"
$TempEnvFile = Join-Path $TempDir ".env.docker.runtime"
$ComposeFile = Join-Path $RootDir "docker-compose.production.yml"

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
  Write-Host "Docker não está instalado ou não está disponível no PATH."
  exit 1
}

if (-not (Test-Path $MasterKeyFile)) {
  Write-Host "Não foi encontrado config/master.key."
  Write-Host "Coloque a chave de produção nesse ficheiro antes de continuar."
  exit 1
}

if (-not (Test-Path $TempDir)) {
  New-Item -ItemType Directory -Path $TempDir | Out-Null
}

if (-not (Test-Path $EnvFile)) {
  @(
    "APP_PORT=8080"
    "SOLID_QUEUE_IN_PUMA=1"
  ) | Set-Content -Path $EnvFile -Encoding UTF8
}

$MasterKey = ((Get-Content -Path $MasterKeyFile -Raw) -replace "`r", "" -replace "`n", "")
$BaseEnv = Get-Content -Path $EnvFile

@(
  $BaseEnv
  "RAILS_MASTER_KEY=$MasterKey"
) | Set-Content -Path $TempEnvFile -Encoding UTF8

try {
  & docker compose --env-file $TempEnvFile -f $ComposeFile up --build -d
  if ($LASTEXITCODE -ne 0) {
    throw "O Docker Compose terminou com erro (exit code $LASTEXITCODE)."
  }

  $AppPortLine = ($BaseEnv | Where-Object { $_ -match "^APP_PORT=" } | Select-Object -Last 1)
  $AppPort = if ($AppPortLine) { ($AppPortLine -split "=", 2)[1] } else { "8080" }

  Write-Host ""
  Write-Host "Aplicação iniciada com sucesso."
  Write-Host "URL: http://localhost:$AppPort"
}
finally {
  if (Test-Path $TempEnvFile) {
    Remove-Item $TempEnvFile -Force
  }
}
