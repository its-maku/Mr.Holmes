@ECHO OFF
setlocal
powershell.exe -NoProfile -File "%~dp0Win_File\Install.ps1"
exit /b %ERRORLEVEL%
