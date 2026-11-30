@echo off
setlocal
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0publish.ps1" %*
set "EXITCODE=%ERRORLEVEL%"
echo.
if not "%EXITCODE%"=="0" (
  echo Publish failed with exit code %EXITCODE%.
) else (
  echo Done. Open the Pages URL printed above.
)
pause
exit /b %EXITCODE%
