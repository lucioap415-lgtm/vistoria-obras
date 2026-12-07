import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'services/crack_detector_service.dart';
import 'painters/crack_overlay_painter.dart';

void main() {
  runApp(const VistoriaApp());
}

class VistoriaApp extends StatelessWidget {
  const VistoriaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vistoria de Obras',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E3A5F)),
        useMaterial3: true,
      ),
      home: const VistoriaHomePage(),
    );
  }
}

enum NivelRisco { baixo, atencao, alto }

class RegistroVistoria {
  final String id;
  final DateTime data;
  final String local;
  final String elemento;
  final String padrao;
  final String comportamento;
  final double aberturaMm;
  final NivelRisco risco;
  final String diagnostico;
  final String recomendacao;
  final Uint8List imagemBytes;
  final double indiceContrasteFissura;
  final bool fissuraDetectadaIA;
  final double confiancaIA;

  RegistroVistoria({
    required this.id,
    required this.data,
    required this.local,
    required this.elemento,
    required this.padrao,
    required this.comportamento,
    required this.aberturaMm,
    required this.risco,
    required this.diagnostico,
    required this.recomendacao,
    required this.imagemBytes,
    required this.indiceContrasteFissura,
    required this.fissuraDetectadaIA,
    required this.confiancaIA,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'data': data.toIso8601String(),
        'local': local,
        'elemento': elemento,
        'padrao': padrao,
        'comportamento': comportamento,
        'aberturaMm': aberturaMm,
        'risco': risco.name,
        'diagnostico': diagnostico,
        'recomendacao': recomendacao,
        'imagemBase64': base64Encode(imagemBytes),
        'indiceContrasteFissura': indiceContrasteFissura,
        'fissuraDetectadaIA': fissuraDetectadaIA,
        'confiancaIA': confiancaIA,
      };

  factory RegistroVistoria.fromJson(Map<String, dynamic> json) {
    final riscoStr = json['risco'] as String? ?? 'baixo';
    final nivel = NivelRisco.values.firstWhere(
      (e) => e.name == riscoStr,
      orElse: () => NivelRisco.baixo,
    );
    return RegistroVistoria(
      id: json['id'] ?? '',
      data: DateTime.tryParse(json['data'] ?? '') ?? DateTime.now(),
      local: json['local'] ?? 'Local não especificado',
      elemento: json['elemento'] ?? 'Alvenaria de Vedação',
      padrao: json['padrao'] ?? 'Mapeada / Retração',
      comportamento: json['comportamento'] ?? 'Passiva / Estacionária',
      aberturaMm: (json['aberturaMm'] as num?)?.toDouble() ?? 0.0,
      risco: nivel,
      diagnostico: json['diagnostico'] ?? '',
      recomendacao: json['recomendacao'] ?? '',
      imagemBytes: base64Decode(json['imagemBase64'] ?? ''),
      indiceContrasteFissura:
          (json['indiceContrasteFissura'] as num?)?.toDouble() ?? 0.0,
      fissuraDetectadaIA: json['fissuraDetectadaIA'] as bool? ?? false,
      confiancaIA: (json['confiancaIA'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class VistoriaHomePage extends StatefulWidget {
  const VistoriaHomePage({super.key});

  @override
  State<VistoriaHomePage> createState() => _VistoriaHomePageState();
}

class _VistoriaHomePageState extends State<VistoriaHomePage> {
  final ImagePicker _picker = ImagePicker();
  final CrackDetectorService _detector = CrackDetectorService();
  final List<RegistroVistoria> _historico = [];

  Uint8List? _imagemSelecionada;
  ResultadoDeteccao? _resultadoIA;
  double _indiceContraste = 0.0;
  bool _processando = false;

  final TextEditingController _localController = TextEditingController();
  final TextEditingController _aberturaController =
      TextEditingController(text: '0.4');

  String _elementoSelecionado = 'Alvenaria de Vedação';
  String _padraoSelecionado = 'Mapeada / Retração';
  String _comportamentoSelecionado = 'Passiva / Estacionária';

  final List<String> _elementos = [
    'Alvenaria de Vedação',
    'Viga',
    'Pilar',
    'Laje',
    'Fundação / Baldrame',
  ];

  final List<String> _padroes = [
    'Mapeada / Retração',
    'Diagonal (45° / Escada)',
    'Horizontal (Topo / Rodapé)',
    'Vertical',
  ];

  final List<String> _comportamentos = [
    'Passiva / Estacionária',
    'Ativa Progressiva',
  ];

  @override
  void initState() {
    super.initState();
    _carregarHistorico();
  }

  @override
  void dispose() {
    _detector.dispose();
    _localController.dispose();
    _aberturaController.dispose();
    super.dispose();
  }

  Future<File> _arquivoHistorico() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/historico_vistorias.json');
  }

  Future<void> _carregarHistorico() async {
    try {
      final file = await _arquivoHistorico();
      if (!await file.exists()) return;
      final conteudo = await file.readAsString();
      final List<dynamic> lista = jsonDecode(conteudo);
      setState(() {
        _historico.clear();
        _historico.addAll(lista.map((e) => RegistroVistoria.fromJson(e)));
      });
    } catch (_) {}
  }

  Future<void> _salvarHistoricoDisco() async {
    try {
      final file = await _arquivoHistorico();
      await file.writeAsString(
        jsonEncode(_historico.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> _capturarImagem(ImageSource source) async {
    final XFile? foto = await _picker.pickImage(source: source, maxWidth: 1280);
    if (foto == null) return;

    setState(() => _processando = true);
    try {
      final bytes = await foto.readAsBytes();
      final contraste = _analisarContrasteFissura(bytes);
      final deteccao = await _detector.detectarFissura(bytes);
      if (!mounted) return;
      setState(() {
      _imagemSelecionada = bytes;
      _indiceContraste = contraste;
      _resultadoIA = deteccao;
        _processando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _processando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível processar a imagem: $e')),
      );
    }
  }

  double _analisarContrasteFissura(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return 0.0;

    final resized = img.copyResize(decoded, width: 300);
    final gray = img.grayscale(resized);

    int darkPixels = 0;
    int totalPixels = gray.width * gray.height;

    for (final pixel in gray) {
      if (pixel.r < 75) {
        darkPixels++;
      }
    }
    return (darkPixels / totalPixels) * 100.0;
  }

  RegistroVistoria _avaliarRisco() {
    final double abertura =
        double.tryParse(_aberturaController.text.replaceAll(',', '.')) ?? 0.0;
    final bool isEstrutural = _elementoSelecionado != 'Alvenaria de Vedação';
    final bool isProgressiva = _comportamentoSelecionado == 'Ativa Progressiva';
    final bool padraoCritico = _padraoSelecionado == 'Diagonal (45° / Escada)';

    NivelRisco risco;
    String diagnostico;
    String recomendacao;

    if (isProgressiva ||
        abertura > 1.0 ||
        (isEstrutural && abertura >= 0.3) ||
        (padraoCritico && abertura >= 0.8)) {
      risco = NivelRisco.alto;
      diagnostico = isProgressiva
          ? 'Fissura ativa progressiva (${abertura}mm) em $_elementoSelecionado ($_padraoSelecionado).'
          : isEstrutural
              ? 'Manifestação em elemento estrutural ($_elementoSelecionado) com abertura de ${abertura}mm e padrão $_padraoSelecionado.'
              : 'Padrão $_padraoSelecionado com abertura de ${abertura}mm (possível recalque ou concentração de tensões).';
      recomendacao =
          'ALTO RISCO: Isolar a área se necessário e solicitar avaliação presencial de Engenheiro Civil/Estrutural com ART.';
    } else if (abertura >= 0.5 ||
        padraoCritico ||
        _padraoSelecionado == 'Vertical') {
      risco = NivelRisco.atencao;
      diagnostico =
          'Fissura/trinca (${abertura}mm) com padrão $_padraoSelecionado em $_elementoSelecionado ($_comportamentoSelecionado).';
      recomendacao =
          'ATENÇÃO: Monitorar evolução da abertura e investigar causas (juntas, vergas/contravergas, umidade ou recalque).';
    } else {
      risco = NivelRisco.baixo;
      diagnostico =
          'Fissura superficial/capilar (${abertura}mm), compatível com retração ou acomodação em $_elementoSelecionado.';
      recomendacao =
          'RISCO BAIXO: Tratamento superficial compatível com o revestimento/acabamento e acompanhamento periódico.';
    }

    return RegistroVistoria(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      data: DateTime.now(),
      local: _localController.text.isEmpty
          ? 'Local não especificado'
          : _localController.text,
      elemento: _elementoSelecionado,
      padrao: _padraoSelecionado,
      comportamento: _comportamentoSelecionado,
      aberturaMm: abertura,
      risco: risco,
      diagnostico: diagnostico,
      recomendacao: recomendacao,
      imagemBytes: _imagemSelecionada!,
      indiceContrasteFissura: _indiceContraste,
      fissuraDetectadaIA: _resultadoIA?.fissuraDetectada ?? false,
      confiancaIA: _resultadoIA?.confianca ?? 0.0,
    );
  }

  Future<void> _salvarVistoria() async {
    if (_imagemSelecionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Capture ou selecione uma foto da fissura primeiro.')),
      );
      return;
    }

    final registro = _avaliarRisco();
    setState(() {
      _historico.insert(0, registro);
    });
    await _salvarHistoricoDisco();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Vistoria salva no histórico! Você já pode gerar ou enviar o PDF.')),
    );
  }

  Future<pw.Document> _montarDocumentoPdf(RegistroVistoria reg) async {
    final pdf = pw.Document();
    final imagePdf = pw.MemoryImage(reg.imagemBytes);

    final String textoRisco = reg.risco == NivelRisco.alto
        ? 'ALTO RISCO'
        : reg.risco == NivelRisco.atencao
            ? 'ATENÇÃO / MONITORAR'
            : 'RISCO BAIXO';

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'RELATÓRIO TÉCNICO DE VISTORIA DE FISSURAS',
                style:
                    pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'Data: ${reg.data.day}/${reg.data.month}/${reg.data.year} - ${reg.data.hour}:${reg.data.minute.toString().padLeft(2, '0')}',
              ),
              pw.Text('Local / Pavimento: ${reg.local}'),
              pw.Divider(),
              pw.SizedBox(height: 10),
              pw.Center(
                child: pw.Image(imagePdf, height: 240, fit: pw.BoxFit.contain),
              ),
              pw.SizedBox(height: 14),
              pw.Text('DADOS DA INSPEÇÃO:',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.Bullet(text: 'Elemento Construtivo: ${reg.elemento}'),
              pw.Bullet(text: 'Padrão Geométrico: ${reg.padrao}'),
              pw.Bullet(text: 'Comportamento: ${reg.comportamento}'),
              pw.Bullet(text: 'Abertura Informada: ${reg.aberturaMm} mm'),
              pw.Bullet(
                text:
                    'Índice de Descontinuidade Visual: ${reg.indiceContrasteFissura.toStringAsFixed(2)}%',
              ),
              pw.Bullet(
                text: reg.fissuraDetectadaIA
                    ? 'Detecção IA (.tflite): Sim (${(reg.confiancaIA * 100).toStringAsFixed(0)}%)'
                    : 'Detecção IA (.tflite): Não detectada / Modelo não carregado',
              ),
              pw.SizedBox(height: 12),
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(border: pw.Border.all()),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'CLASSIFICAÇÃO: $textoRisco',
                      style: pw.TextStyle(
                          fontSize: 14, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text('Diagnóstico: ${reg.diagnostico}'),
                    pw.SizedBox(height: 6),
                    pw.Text('Recomendação: ${reg.recomendacao}'),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf;
  }

  Future<void> _gerarPdf(RegistroVistoria reg) async {
    final pdf = await _montarDocumentoPdf(reg);
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  Future<void> _salvarECompartilharWhatsApp(RegistroVistoria reg) async {
    try {
      final pdf = await _montarDocumentoPdf(reg);
      final Uint8List pdfBytes = await pdf.save();
      final Directory dir = await getApplicationDocumentsDirectory();
      final String nomeArquivo = 'vistoria_${reg.id}.pdf';
      final File arquivoPdf = File('${dir.path}/$nomeArquivo');
      await arquivoPdf.writeAsBytes(pdfBytes);

      final String textoRisco = reg.risco == NivelRisco.alto
          ? 'ALTO RISCO'
          : reg.risco == NivelRisco.atencao
              ? 'ATENÇÃO / MONITORAR'
              : 'RISCO BAIXO';

      await Share.shareXFiles(
        [XFile(arquivoPdf.path, mimeType: 'application/pdf', name: nomeArquivo)],
        text: 'Relatório de Vistoria - ${reg.local} ($textoRisco)',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao salvar ou compartilhar PDF: $e')),
      );
    }
  }

  Color _corRisco(NivelRisco risco) {
    switch (risco) {
      case NivelRisco.alto:
        return Colors.red.shade700;
      case NivelRisco.atencao:
        return Colors.orange.shade700;
      case NivelRisco.baixo:
        return Colors.green.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vistoria de Obras'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _capturarImagem(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Tirar Foto'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _capturarImagem(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Galeria / Arquivo'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_processando) const Center(child: CircularProgressIndicator()),
            if (_imagemSelecionada != null && !_processando) ...[
              SizedBox(
                height: 240,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(_imagemSelecionada!, fit: BoxFit.cover),
                    ),
                    if (_resultadoIA?.fissuraDetectada == true &&
                        _resultadoIA?.boundingBox != null)
                      CustomPaint(
                        painter: CrackBoxPainter(
                          box: _resultadoIA!.boundingBox!,
                          confidence: _resultadoIA!.confianca,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Contraste escuro: ${_indiceContraste.toStringAsFixed(2)}%'
                '${_resultadoIA?.modeloDisponivel == true ? ' • IA: ${((_resultadoIA?.confianca ?? 0) * 100).toStringAsFixed(0)}%' : ''}',
                style:
                    const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                textAlign: TextAlign.center,
              ),
              if (_resultadoIA?.aviso.isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _resultadoIA!.aviso,
                    style:
                        TextStyle(fontSize: 11, color: Colors.amber.shade900),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _localController,
              decoration: const InputDecoration(
                labelText: 'Local / Pavimento (ex: Pilar P4 - 2º Andar)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _elementoSelecionado,
              decoration: const InputDecoration(
                labelText: 'Elemento Construtivo',
                border: OutlineInputBorder(),
              ),
              items: _elementos
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (v) => setState(() => _elementoSelecionado = v!),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _padraoSelecionado,
              decoration: const InputDecoration(
                labelText: 'Padrão Geométrico da Fissura',
                border: OutlineInputBorder(),
              ),
              items: _padroes
                  .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                  .toList(),
              onChanged: (v) => setState(() => _padraoSelecionado = v!),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _comportamentoSelecionado,
              decoration: const InputDecoration(
                labelText: 'Comportamento no Tempo',
                border: OutlineInputBorder(),
              ),
              items: _comportamentos
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _comportamentoSelecionado = v!),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _aberturaController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Abertura estimada (mm)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _salvarVistoria,
              icon: const Icon(Icons.analytics),
              label: const Text('Avaliar Risco e Registrar'),
            ),
            const Divider(height: 32),
            const Text('Histórico de Vistorias',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (_historico.isEmpty)
              const Text('Nenhuma vistoria registrada até o momento.')
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _historico.length,
                itemBuilder: (context, index) {
                  final item = _historico[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: _corRisco(item.risco),
                        child: const Icon(Icons.warning, color: Colors.white),
                      ),
                      title: Text('${item.local} (${item.aberturaMm} mm)'),
                      subtitle: Text(
                          '${item.elemento} • ${item.comportamento}\n${item.diagnostico}'),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.picture_as_pdf),
                            tooltip: 'Visualizar / Imprimir PDF',
                            onPressed: () => _gerarPdf(item),
                          ),
                          IconButton(
                            icon: const Icon(Icons.share),
                            tooltip: 'Salvar e Enviar no WhatsApp',
                            onPressed: () => _salvarECompartilharWhatsApp(item),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
