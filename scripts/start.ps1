# start.ps1 — 서버(8000)와 웹(3000)을 각각 새 창으로 켭니다.
# 실행: 저장소 폴더에서  powershell -ExecutionPolicy Bypass -File scripts\start.ps1
#       로컬 Docker DB 도 함께 켜려면 뒤에  -LocalDb  를 붙입니다.
# 끄기: scripts\stop.ps1

param([switch]$LocalDb)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

function Test-Port($port) {
    [bool](Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue)
}

if (-not (Test-Path "$root\api\.venv") -or -not (Test-Path "$root\web\node_modules")) {
    Write-Host '먼저 scripts\setup.ps1 로 설치해 주세요.'
    exit 1
}

if ($LocalDb) {
    Write-Host '로컬 DB(Docker) 켜는 중...'
    docker compose -f "$root\dev\docker-compose.yml" up -d
}

# 이미 켜져 있으면 또 켜지 않습니다. (같은 포트를 두 번 쓰면 두 번째가 실패합니다)
if (Test-Port 8000) {
    Write-Host '서버(8000)는 이미 켜져 있습니다.'
} else {
    Start-Process powershell -WorkingDirectory "$root\api" -ArgumentList @(
        '-NoExit', '-Command',
        '$env:PYTHONUTF8=1; $host.UI.RawUI.WindowTitle=''jeju api 8000''; .\.venv\Scripts\python.exe -m uvicorn main:app --reload --host 0.0.0.0 --port 8000'
    )
    Write-Host '서버(8000) 창을 열었습니다.'
}

if (Test-Port 3000) {
    Write-Host '웹(3000)은 이미 켜져 있습니다.'
} else {
    Start-Process powershell -WorkingDirectory "$root\web" -ArgumentList @(
        '-NoExit', '-Command',
        '$host.UI.RawUI.WindowTitle=''jeju web 3000''; npm run dev'
    )
    Write-Host '웹(3000) 창을 열었습니다.'
}

Write-Host ''
Write-Host '웹    http://localhost:3000'
Write-Host '서버  http://localhost:8000/docs'
Write-Host '끄기  scripts\stop.ps1'
