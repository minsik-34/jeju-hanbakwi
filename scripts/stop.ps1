# stop.ps1 — start.ps1 로 켠 서버(8000)와 웹(3000)을 끕니다.
# 실행: 저장소 폴더에서  powershell -ExecutionPolicy Bypass -File scripts\stop.ps1
#       로컬 Docker DB 도 끄려면 뒤에  -LocalDb  를 붙입니다. (자료는 남습니다)

param([switch]$LocalDb)

$root = Split-Path -Parent $PSScriptRoot

foreach ($port in 8000, 3000) {
    $owners = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue |
        Select-Object -ExpandProperty OwningProcess -Unique
    if (-not $owners) {
        Write-Host "$port 번: 켜져 있지 않음"
        continue
    }
    foreach ($id in $owners) {
        # uvicorn --reload 와 next dev 는 자식 프로세스를 만들므로 /T 로 묶어서 끕니다.
        taskkill /PID $id /T /F | Out-Null
    }
    Write-Host "$port 번: 껐습니다"
}

if ($LocalDb) {
    docker compose -f "$root\dev\docker-compose.yml" stop
    Write-Host '로컬 DB(Docker) 껐습니다'
}
