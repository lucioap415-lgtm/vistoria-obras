import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class ResultadoDeteccao {
  final bool modeloDisponivel;
  final bool fissuraDetectada;
  final double confianca;
  final List<double>? boundingBox;
  final String aviso;

  ResultadoDeteccao({
    required this.modeloDisponivel,
    required this.fissuraDetectada,
    required this.confianca,
    this.boundingBox,
    this.aviso = '',
  });
}

class CrackDetectorService {
  Interpreter? _interpreter;
  bool _falhaCarregamento = false;
  final int inputSize = 640;

  Future<bool> _garantirModelo() async {
    if (_interpreter != null) return true;
    if (_falhaCarregamento) return false;
    try {
      _interpreter = await Interpreter.fromAsset(
        'assets/models/crack_detector.tflite',
      );
      return true;
    } catch (_) {
      _falhaCarregamento = true;
      return false;
    }
  }

  Future<ResultadoDeteccao> detectarFissura(Uint8List imageBytes) async {
    final ok = await _garantirModelo();
    if (!ok || _interpreter == null) {
      return ResultadoDeteccao(
        modeloDisponivel: false,
        fissuraDetectada: false,
        confianca: 0.0,
        aviso: 'Modelo não instalado. A análise visual automática por IA está desativada; preencha os dados técnicos manualmente.',
      );
    }

    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      return ResultadoDeteccao(
        modeloDisponivel: true,
        fissuraDetectada: false,
        confianca: 0.0,
        aviso: 'Não foi possível decodificar a imagem.',
      );
    }

    final resized = img.copyResize(decoded, width: inputSize, height: inputSize);
    final input = [
      List.generate(
        inputSize,
        (y) => List.generate(inputSize, (x) {
          final pixel = resized.getPixel(x, y);
          return [pixel.r / 255.0, pixel.g / 255.0, pixel.b / 255.0];
        }),
      ),
    ];

    // Compatível com o modelo YOLO exportado no formato [1, 5, 8400].
    final output = [
      List.generate(5, (_) => List<double>.filled(8400, 0.0)),
    ];
    try {
      _interpreter!.run(input, output);
    } catch (e) {
      return ResultadoDeteccao(
        modeloDisponivel: true,
        fissuraDetectada: false,
        confianca: 0.0,
        aviso: 'O modelo foi carregado, mas sua entrada/saída não corresponde ao formato esperado: $e',
      );
    }

    double melhorConfianca = 0.0;
    List<double>? melhorCaixa;
    for (int i = 0; i < 8400; i++) {
      final confianca = (output[0][4][i] as num).toDouble();
      if (confianca > 0.50 && confianca > melhorConfianca) {
        melhorConfianca = confianca;
        melhorCaixa = [
          (output[0][0][i] as num).toDouble(),
          (output[0][1][i] as num).toDouble(),
          (output[0][2][i] as num).toDouble(),
          (output[0][3][i] as num).toDouble(),
        ];
      }
    }

    return ResultadoDeteccao(
      modeloDisponivel: true,
      fissuraDetectada: melhorConfianca > 0.50,
      confianca: melhorConfianca,
      boundingBox: melhorCaixa,
    );
  }

  void dispose() {
    _interpreter?.close();
  }
}
