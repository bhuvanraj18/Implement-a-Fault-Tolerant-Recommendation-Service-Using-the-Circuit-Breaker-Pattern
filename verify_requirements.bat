@echo off
setlocal EnableDelayedExpansion

set BASE_URL=http://localhost:8081
set USER_SVC=user-profile
set CONTENT_SVC=content

echo Waiting for services...
timeout /t 5 >nul

echo 1. Testing Normal Flow...
curl -s "%BASE_URL%/simulate/%USER_SVC%/normal" >nul
curl -s "%BASE_URL%/simulate/%CONTENT_SVC%/normal" >nul
curl -s "%BASE_URL%/recommendations/1" | findstr "Inception" >nul
if %errorlevel% equ 0 (
    echo [PASS] Normal flow
) else (
    echo [FAIL] Normal flow
)

echo 2. Testing Timeout Circuit Breaker...
curl -s -X POST "%BASE_URL%/simulate/%USER_SVC%/slow" >nul
echo Sending 5 slow requests...
for /l %%i in (1, 1, 5) do (
    curl -s "%BASE_URL%/recommendations/1" >nul
)

echo Sending 6th request (Fail Fast)...
set START=%time%
curl -s "%BASE_URL%/recommendations/1" | findstr "fallback_triggered_for" >nul
if %errorlevel% equ 0 (
    echo [PASS] Fallback triggered
) else (
    echo [FAIL] Fallback not triggered
)

echo Checking Metrics...
curl -s "%BASE_URL%/metrics/circuit-breakers" | findstr /C:"\"state\":\"OPEN\"" >nul
if %errorlevel% equ 0 (
    echo [PASS] Circuit state OPEN
) else (
    echo [FAIL] Circuit state NOT OPEN
)

echo 3. Testing Double Fallback...
curl -s -X POST "%BASE_URL%/simulate/%CONTENT_SVC%/fail" >nul
echo Tripping Content Service Breaker...
for /l %%i in (1, 1, 10) do (
    curl -s "%BASE_URL%/recommendations/1" >nul
)

curl -s "%BASE_URL%/recommendations/1" | findstr "trending" >nul
if %errorlevel% equ 0 (
    echo [PASS] Double Fallback verified
) else (
    echo [FAIL] Double Fallback failed
)

echo 4. Testing Half-Open Recovery...
echo Waiting 30s...
timeout /t 31 >nul
curl -s -X POST "%BASE_URL%/simulate/%USER_SVC%/normal" >nul

curl -s "%BASE_URL%/recommendations/1" | findstr "Inception" >nul
if %errorlevel% equ 0 (
    echo [PASS] Half-Open recovery started
) else (
    echo [FAIL] Half-Open recovery failed
)

echo Sending success requests to close...
curl -s "%BASE_URL%/recommendations/1" >nul
curl -s "%BASE_URL%/recommendations/1" >nul

curl -s "%BASE_URL%/metrics/circuit-breakers" | findstr "CLOSED" >nul
if %errorlevel% equ 0 (
    echo [PASS] Circuit CLOSED
) else (
    echo [FAIL] Circuit NOT CLOSED
)

echo Done.
