@echo off
setlocal
cd /d "%~dp0"
where ISCC.exe >nul 2>nul || (
  echo Inno Setup 6 compiler ISCC.exe was not found on PATH.
  echo Install Inno Setup 6, then run this script again.
  exit /b 1
)
if not exist "..\dist\windows\game.exe" (
  echo Run build_windows.bat from the repository root first.
  exit /b 1
)
if not exist "..\dist\installer" mkdir "..\dist\installer"
ISCC.exe setup.iss
if errorlevel 1 exit /b 1
echo Installer created in dist\installer\IronwakeSetup.exe
