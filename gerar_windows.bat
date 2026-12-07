@echo off
setlocal
cd /d "%~dp0\.."
call scripts\preparar_plataformas.bat
if errorlevel 1 exit /b 1
flutter build windows --release
if errorlevel 1 exit /b 1
echo Executavel e bibliotecas em: build\windows\x64\runner\Release\
