@echo off
rem IcoMender - double-click this file. You can also drag folders onto it.
setlocal DisableDelayedExpansion
title IcoMender

if not exist "%~dp0IcoMender.ps1" goto :notextracted

"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0IcoMender.ps1" -Pause %*
set "CODE=%ERRORLEVEL%"

rem 0, 10 and 11 come from the script, which has already waited for Enter.
if "%CODE%"=="0" goto :end
if "%CODE%"=="10" goto :end
if "%CODE%"=="11" goto :end
echo.
echo IcoMender could not start. PowerShell may be blocked on this PC.
pause
goto :end

:notextracted
set "CODE=12"
echo.
echo IcoMender.ps1 was not found next to this file.
echo Please extract the whole ZIP file first, then run IcoMender.cmd again.
echo.
pause

:end
exit /b %CODE%
