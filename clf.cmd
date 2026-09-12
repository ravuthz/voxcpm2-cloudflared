@echo off
setlocal

if "%~1"=="" goto help

if /I "%~1"=="tunnel" goto tunnel
if /I "%~1"=="cloudflared" goto cloudflared
if /I "%~1"=="clf" goto cloudflared

goto help

:cloudflared
shift
docker compose run --rm --entrypoint cloudflared clf %*
exit /b %ERRORLEVEL%

:tunnel
shift

if "%~1"=="" (
    echo Usage: clf.cmd tunnel TUNNEL_NAME DOMAIN [SERVICE]
    exit /b 1
)

if "%~2"=="" (
    echo Usage: clf.cmd tunnel TUNNEL_NAME DOMAIN [SERVICE]
    exit /b 1
)

set "TUNNEL_NAME=%~1"
set "DOMAIN=%~2"
set "SERVICE=%~3"

if "%SERVICE%"=="" set "SERVICE=http://%TUNNEL_NAME%:7860"

docker compose up -d --force-recreate --no-deps clf
if errorlevel 1 exit /b %ERRORLEVEL%

docker compose run --rm --entrypoint /bin/bash clf ^
    /root/.cloudflared/init.sh ^
    "%TUNNEL_NAME%" ^
    "%SERVICE%" ^
    "%DOMAIN%"

exit /b %ERRORLEVEL%

:help
echo.
echo Cloudflared Docker helper
echo.
echo Usage:
echo   clf.cmd cloudflared --help
echo   clf.cmd cloudflared tunnel list
echo   clf.cmd tunnel TUNNEL_NAME DOMAIN [SERVICE]
echo.
echo Examples:
echo   clf.cmd cloudflared --help
echo   clf.cmd cloudflared tunnel list
echo   clf.cmd tunnel voxcmp2 gradio-voxcmp2.appkh.online
echo   clf.cmd tunnel voxcmp2 gradio-voxcmp2.appkh.online http://voxcmp2:9000
echo.
exit /b 1