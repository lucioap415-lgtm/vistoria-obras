@echo off
setlocal
cd /d "%~dp0\.."
where flutter >nul 2>nul
if errorlevel 1 (
  echo ERRO: Flutter nao encontrado. Instale o Flutter SDK e adicione flutter\bin ao PATH.
  exit /b 1
)
if not exist android (
  flutter create --platforms=android --org br.com.vistoria .
  if errorlevel 1 exit /b 1
)
flutter pub get
if errorlevel 1 exit /b 1
flutter build apk --release
if errorlevel 1 exit /b 1
if not exist "build\app\outputs\flutter-apk\app-release.apk" (
  echo ERRO: APK nao encontrado.
  exit /b 1
)
echo.
echo APK pronto: build\app\outputs\flutter-apk\app-release.apk
echo Copie esse arquivo para seu Android e abra-o para instalar.
