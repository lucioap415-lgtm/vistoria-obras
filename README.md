# Vistoria de Obras — vistoria_obras

Projeto Flutter configurado com o código enviado: captura/seleção de fotos, dados
da inspeção, classificação orientativa de risco, histórico local e relatório PDF
com compartilhamento.

## Requisitos

- Flutter SDK instalado e configurado no PATH
- Android Studio/Android SDK para APK
- Visual Studio com a carga de trabalho **Desenvolvimento para desktop com C++**
  para gerar o executável Windows
- Para iOS: macOS com Xcode

## Preparar o projeto

No Windows, execute `scripts\\preparar_plataformas.bat` ou, no terminal na pasta:

```bash
flutter create --platforms=android,ios,windows --org br.com.vistoria .
flutter pub get
```

Se a pasta `android` já existir, basta executar `flutter pub get`.

## Gerar executável Windows

```bash
flutter build windows --release
```

Ou execute `scripts\\gerar_windows.bat`.

O executável e as bibliotecas necessárias ficam em
`build\\windows\\x64\\runner\\Release\\`. Para distribuir, copie a pasta
Release inteira, não apenas o `.exe`.

## Gerar aplicativo Android

```bash
flutter build apk --release
```

Ou execute `scripts\\gerar_android.bat`.

O APK fica em `build\\app\\outputs\\flutter-apk\\app-release.apk`.

## Modelo de inteligência artificial

O modelo `assets/models/crack_detector.tflite` não foi incluído nos arquivos
recebidos. Coloque nessa pasta um modelo compatível com a entrada RGB 640x640
e saída `[1, 5, 8400]` esperada pelo serviço. Sem o modelo, o aplicativo funciona
com análise manual, histórico e PDF, mas não faz detecção por IA.

## Observações importantes

- A classificação de risco é uma triagem baseada nas regras implementadas no
  código fornecido; não substitui vistoria presencial, laudo ou ART de profissional
  habilitado.
- O projeto foi organizado e recebeu os arquivos de configuração e scripts de
  compilação. O script `scripts\gerar_ambos.bat` prepara as plataformas e tenta
  gerar APK e EXE em sequência. Este ambiente de preparação não possui Flutter SDK,
  portanto não foi possível compilar nem testar os binários aqui.


## Instalar no celular Android

1. Gere o APK com `scripts\gerar_android.bat` (ou baixe o artefato do fluxo GitHub Actions `Gerar APK Android`).
2. Transfira `app-release.apk` para o celular por USB, Google Drive ou outro meio.
3. No Android, abra o APK usando o app Arquivos e autorize a instalacao desta fonte, se o sistema solicitar.
4. Toque em **Instalar** e depois em **Abrir**.

### Gerar APK pela nuvem (sem instalar Flutter no PC)

O repositorio inclui `.github/workflows/android-apk.yml`. Envie a pasta do projeto para um repositorio GitHub e abra a aba **Actions**; execute **Gerar APK Android**. Ao terminar, baixe o artefato `VISTORIA_OBRAS-Android-APK` na execucao concluida. O GitHub exige uma conta e que o projeto esteja em um repositorio.

**Nota:** este pacote ainda e codigo-fonte, nao um APK ja compilado. A compilacao precisa ocorrer no Windows com Flutter ou na nuvem pelo GitHub Actions. Sem `crack_detector.tflite`, a deteccao automatica por IA nao estara ativa; nao use a classificacao orientativa como laudo tecnico.
