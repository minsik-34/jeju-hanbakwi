# setup.ps1 — 처음 한 번: 서버(api)와 웹(web)에 필요한 것을 설치하고 설정 파일 틀을 만듭니다.
# 실행: 저장소 폴더에서  powershell -ExecutionPolicy Bypass -File scripts\setup.ps1
# 여러 번 실행해도 안전합니다. 이미 있는 설정 파일(.env 등)은 덮어쓰지 않습니다.

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

function Copy-IfMissing($example, $target) {
    # 비밀 값이 든 파일은 git 에 없으므로 예시 파일에서 틀만 만듭니다. 값은 직접 채웁니다.
    if (-not (Test-Path $target)) {
        Copy-Item $example $target
        Write-Host "  만듦: $target  (값을 채워 주세요)"
    } else {
        Write-Host "  있음: $target"
    }
}

Write-Host '[1/3] 서버(api) 설치'
Push-Location "$root\api"
if (-not (Test-Path '.venv')) { python -m venv .venv }
.\.venv\Scripts\python.exe -m pip install -q -r requirements-dev.txt
Copy-IfMissing '.env.example' '.env'
Pop-Location

Write-Host '[2/3] 웹(web) 설치'
Push-Location "$root\web"
npm install --no-fund --no-audit
Copy-IfMissing '.env.local.example' '.env.local'
Pop-Location

Write-Host '[3/3] 앱(app) 설정 파일'
Copy-IfMissing "$root\app\env.example.json" "$root\app\env.json"

Write-Host ''
Write-Host '설치 끝. 설정 파일 값을 채운 뒤  scripts\start.ps1  로 켭니다.'
