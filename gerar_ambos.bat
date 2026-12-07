@echo off
setlocal
cd /d "%~dp0\.."
call scripts\preparar_plataformas.bat
if errorlevel 1 exit /b 1

echo.
echo [1/2] Compilando aplicativo Android (APK)...
flutter build apk --release
if errorlevel 1 exit /b 1
if not exist "build\app\outputs\flutter-apk\app-release.apk" (
  echo ERRO: APK nao encontrado apos a compilacao.
  exit /b 1
)

echo.
echo [2/2] Compilando aplicativo Windows (EXE)...
flutter build windows --release
if errorlevel 1 exit /b 1
if not exist "build\windows\x64\runner\Release\vistoria_obras.exe" (
  echo ERRO: EXE nao encontrado. Verifique se o target Windows esta habilitado.
  exit /b 1
)

echo.
echo ================================================
echo COMPILACAO CONCLUIDA
echo APK: build\app\outputs\flutter-apk\app-release.apk
echo EXE: build\windows\x64\runner\Release\vistoria_obras.exe
echo Para distribuir no Windows, envie a pasta Release inteira.
echo ================================================
