@echo off
setlocal
cd /d "%~dp0\.."
where flutter >nul 2>nul
if errorlevel 1 (
  echo ERRO: Flutter nao encontrado. Instale o Flutter SDK e adicione flutter\bin ao PATH.
  exit /b 1
)

REM Gera os projetos nativos Android, iOS e Windows sem substituir lib/ ou pubspec.yaml.
flutter create --platforms=android,ios,windows --org br.com.vistoria .
if errorlevel 1 exit /b 1

flutter pub get
if errorlevel 1 exit /b 1

echo Projeto preparado com sucesso.
exit /b 0
