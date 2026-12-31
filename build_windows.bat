@echo off
setlocal EnableExtensions
cd /d "%~dp0"
echo.
echo === IRONWAKE WINDOWS BUILD ===
echo.
where cmake >nul 2>nul || (echo CMake 3.24+ is required.& exit /b 1)
where python >nul 2>nul || (echo Python 3 is required.& exit /b 1)
where powershell >nul 2>nul || (echo PowerShell is required.& exit /b 1)
python scripts\generate_assets.py
if errorlevel 1 exit /b 1

if "%VCPKG_ROOT%"=="" (echo VCPKG_ROOT is not set. Install vcpkg and set VCPKG_ROOT.& exit /b 1)
if not exist "%VCPKG_ROOT%\vcpkg.exe" (echo vcpkg.exe not found under VCPKG_ROOT.& exit /b 1)

set TOOLS=%CD%\.tools
set WGPU_NATIVE_ROOT=%TOOLS%\wgpu-native
set WGPU_ZIP=%TOOLS%\wgpu-windows-x86_64-msvc-release.zip
if not exist "%TOOLS%" mkdir "%TOOLS%"
if not exist "%WGPU_NATIVE_ROOT%\include\webgpu\webgpu.h" (
  echo Downloading wgpu-native v29.0.1.1 Windows x64 MSVC SDK...
  powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-WebRequest -Uri 'https://github.com/gfx-rs/wgpu-native/releases/download/v29.0.1.1/wgpu-windows-x86_64-msvc-release.zip' -OutFile '%WGPU_ZIP%'"
  if errorlevel 1 exit /b 1
  if exist "%WGPU_NATIVE_ROOT%" rmdir /s /q "%WGPU_NATIVE_ROOT%"
  mkdir "%WGPU_NATIVE_ROOT%"
  powershell -NoProfile -ExecutionPolicy Bypass -Command "Expand-Archive -LiteralPath '%WGPU_ZIP%' -DestinationPath '%WGPU_NATIVE_ROOT%' -Force"
  if errorlevel 1 exit /b 1
)
echo Installing SDL2 through vcpkg...
"%VCPKG_ROOT%\vcpkg.exe" install sdl2:x64-windows
if errorlevel 1 exit /b 1

echo Configuring CMake...
cmake -S . -B build\windows -A x64 -DCMAKE_TOOLCHAIN_FILE="%VCPKG_ROOT%\scripts\buildsystems\vcpkg.cmake" -DWGPU_NATIVE_ROOT="%WGPU_NATIVE_ROOT%" -DIW_BUILD_NATIVE=ON -DIW_BUILD_WEB=OFF -DIW_BUILD_TESTS=ON
if errorlevel 1 exit /b 1

echo Building native game executables...
cmake --build build\windows --config Release --parallel
if errorlevel 1 exit /b 1

if not exist dist\windows mkdir dist\windows
copy /y build\windows\Release\game.exe dist\windows\game.exe
copy /y build\windows\Release\game-2d.exe dist\windows\game-2d.exe
for /r "%VCPKG_ROOT%\installed\x64-windows\bin" %%F in (SDL2.dll) do copy /y "%%F" dist\windows\SDL2.dll
for /r "%WGPU_NATIVE_ROOT%" %%F in (wgpu_native.dll) do copy /y "%%F" dist\windows\wgpu_native.dll
if not exist dist\windows\assets mkdir dist\windows\assets
if not exist dist\windows\shaders mkdir dist\windows\shaders
copy /y assets\icon.ico dist\windows\assets\icon.ico
copy /y assets\icon.png dist\windows\assets\icon.png
copy /y assets\thumbnail.png dist\windows\assets\thumbnail.png
copy /y shaders\*.wgsl dist\windows\shaders\
echo.
echo Native executables are in dist\windows.
echo Run installer\build_installer.bat to create the setup program.
exit /b 0
