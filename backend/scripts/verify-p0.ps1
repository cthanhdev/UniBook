$ErrorActionPreference = "Stop"

$ComposeFile = "backend/docker-compose.yml"
$EnvFile = "backend/.env"
if (-not (Test-Path $EnvFile)) {
    Copy-Item "backend/.env.example" $EnvFile
}

Write-Host "==> [1/6] Booting 4-block Docker Compose stack..." -ForegroundColor Cyan
docker compose -f $ComposeFile --env-file $EnvFile up -d --build
if ($LASTEXITCODE -ne 0) {
    throw "docker compose up --build failed with exit code $LASTEXITCODE"
}

Write-Host "==> [2/6] Waiting for all 5 containers to become healthy..." -ForegroundColor Cyan
$containers = @(
    "unibook-postgres",
    "unibook-ocr-python",
    "unibook-spring-api-1",
    "unibook-spring-api-2",
    "unibook-gateway-pingora"
)
$deadline = (Get-Date).AddMinutes(4)
while ((Get-Date) -lt $deadline) {
    $allHealthy = $true
    foreach ($c in $containers) {
        $status = docker inspect --format "{{.State.Health.Status}}" $c 2>$null
        if ($status -ne "healthy") { $allHealthy = $false; break }
    }
    if ($allHealthy) { break }
    Start-Sleep -Seconds 3
}
foreach ($c in $containers) {
    $status = docker inspect --format "{{.State.Health.Status}}" $c 2>$null
    if ($status -ne "healthy") {
        throw "Container $c is not healthy (status=$status)"
    }
    Write-Host "  [OK] $c -> $status" -ForegroundColor Green
}

Write-Host "==> [3/6] Verifying Pingora Round-Robin LB across spring-api-1 and spring-api-2..." -ForegroundColor Cyan
$seen = @{}
for ($i = 1; $i -le 10; $i++) {
    $resp = Invoke-WebRequest -Uri "http://localhost:8080/api/v1/system/ping" -UseBasicParsing
    $json = $resp.Content | ConvertFrom-Json
    $inst = $json.instanceId
    $seen[$inst] = ($seen[$inst] -as [int]) + 1
}
Write-Host ("  Seen instances: " + ($seen | ConvertTo-Json -Compress))
if (-not ($seen.ContainsKey("spring-api-1") -and $seen.ContainsKey("spring-api-2"))) {
    throw "Expected both spring-api-1 and spring-api-2 to serve traffic!"
}

Write-Host "==> [4/6] Verifying Pingora Failover when spring-api-1 stops..." -ForegroundColor Cyan
docker stop unibook-spring-api-1 | Out-Null
Start-Sleep -Seconds 12
try {
    for ($i = 1; $i -le 4; $i++) {
        $resp = Invoke-WebRequest -Uri "http://localhost:8080/api/v1/system/ping" -UseBasicParsing
        $json = $resp.Content | ConvertFrom-Json
        if ($json.instanceId -ne "spring-api-2") {
            throw "Expected failover to spring-api-2, got $($json.instanceId)"
        }
    }
    Write-Host "  [OK] Failover to spring-api-2 verified (4/4 requests)." -ForegroundColor Green
} finally {
    docker start unibook-spring-api-1 | Out-Null
    Start-Sleep -Seconds 15
}

Write-Host "==> [5/6] Verifying Edge Rate Limit (429) and OCR Isolation..." -ForegroundColor Cyan
$got429 = $false
for ($i = 1; $i -le 15; $i++) {
    try {
        Invoke-WebRequest -Uri "http://localhost:8080/api/v1/auth/otp/request" -Method POST -UseBasicParsing -ErrorAction Stop | Out-Null
    } catch {
        $statusCode = [int]$_.Exception.Response.StatusCode
        if ($statusCode -eq 429) {
            $got429 = $true
            break
        }
    }
}
if (-not $got429) { throw "Expected HTTP 429 after exceeding OTP rate limit!" }
Write-Host "  [OK] Rate limiting returned HTTP 429." -ForegroundColor Green

$ocrPorts = docker port unibook-ocr-python 2>$null
if ($ocrPorts) { throw "Security violation: ocr-python has published host ports: $ocrPorts" }
Write-Host "  [OK] ocr-python has zero published host ports." -ForegroundColor Green

$internalStatus = docker exec unibook-spring-api-1 curl -s -o /dev/null -w "%{http_code}" http://ocr-python:8000/internal/ping
if ($internalStatus -ne "401") { throw "Expected 401 without X-Internal-Secret, got $internalStatus" }
Write-Host "  [OK] ocr-python /internal/ping without secret rejected with $internalStatus." -ForegroundColor Green

Write-Host "==> [6/6] Running pytest inside ocr-python..." -ForegroundColor Cyan
docker exec -e OCR_SKIP_MODEL_WARMUP=true unibook-ocr-python python -m pytest -q
if ($LASTEXITCODE -ne 0) {
    throw "pytest failed with exit code $LASTEXITCODE"
}

Write-Host "ALL PHASE 0 SMOKE & CONTAINER VERIFICATION CHECKS PASSED!" -ForegroundColor Green
