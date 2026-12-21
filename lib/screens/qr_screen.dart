import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

class QrScreen extends StatefulWidget {
  const QrScreen({super.key});

  @override
  State<QrScreen> createState() => _QrScreenState();
}

class _QrScreenState extends State<QrScreen> with TickerProviderStateMixin {
  late final TabController _tab;
  late final AnimationController _scanLineCtrl;

  final MobileScannerController _scannerCtrl = MobileScannerController(
    formats: const <BarcodeFormat>[
      BarcodeFormat.qrCode,
      BarcodeFormat.ean13,
      BarcodeFormat.upcA,
      BarcodeFormat.code128,
    ],
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
    torchEnabled: false,
  );
  final ImagePicker _picker = ImagePicker();

  String? _scannedValue;
  String? _scannedFormat;
  bool _torchOn = false;
  bool _checkingGallery = false;

  final List> _history = >[];
  final TextEditingController _genCtrl =
      TextEditingController(text: 'https://example.com');

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _scanLineCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _tab.dispose();
    _scanLineCtrl.dispose();
    _scannerCtrl.dispose();
    _genCtrl.dispose();
    super.dispose();
  }

  void _onCodeFound(String raw, {String format = 'code'}) {
    final String cleaned = raw.trim();
    if (cleaned.isEmpty) return;

    final bool isDuplicate =
        _scannedValue == cleaned && _scannedFormat == format;
    _scanLineCtrl.stop();
    if (!isDuplicate) {
      HapticFeedback.mediumImpact();
    }

    setState(() {
      _scannedValue = cleaned;
      _scannedFormat = format;
      _history.removeWhere(
        (item) => item['value'] == cleaned && item['format'] == format,
      );
      _history.insert(0, <String, String>{
        'value': cleaned,
        'format': format,
        'time': DateTime.now().toIso8601String(),
      });
      if (_history.length > 50) {
        _history.removeLast();
      }
    });
  }

  void _resetScan() {
    setState(() {
      _scannedValue = null;
      _scannedFormat = null;
    });
    if (!_scanLineCtrl.isAnimating) {
      _scanLineCtrl.repeat(reverse: true);
    }
  }

  Future<void> _toggleTorch() async {
    await _scannerCtrl.toggleTorch();
    if (!mounted) return;
    setState(() => _torchOn = !_torchOn);
  }

  Future<void> _scanFromGallery() async {
    if (_checkingGallery) return;
    setState(() => _checkingGallery = true);
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image == null) return;

      final BarcodeCapture? capture = await _scannerCtrl.analyzeImage(image.path);
      final Barcode? barcode = capture?.barcodes.firstOrNull;
      final String? raw = barcode?.rawValue;

      if (!mounted) return;
      if (raw != null && raw.trim().isNotEmpty) {
        _onCodeFound(raw, format: barcode?.format.name ?? 'image');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No QR code or barcode found in this image'),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not read the selected image')),
      );
    } finally {
      if (mounted) {
        setState(() => _checkingGallery = false);
      }
    }
  }

  Future<void> _copyText(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied to clipboard')),
    );
  }

  Future<void> _shareText(String text) async {
    await Share.share(text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('QR & Barcode'),
        bottom: TabBar(
          controller: _tab,
          tabs: const <Tab>[
            Tab(icon: Icon(Icons.qr_code_scanner), text: 'Scan'),
            Tab(icon: Icon(Icons.qr_code_2), text: 'Generate'),
            Tab(icon: Icon(Icons.history), text: 'History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: <Widget>[
          _buildScanTab(context),
          _buildGenerateTab(context),
          _buildHistoryTab(context),
        ],
      ),
    );
  }

  Widget _buildScanTab(BuildContext context) {
    final bool hasResult = _scannedValue != null;

    return Column(
      children: <Widget>[
        Expanded(
          flex: hasResult ? 4 : 6,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              MobileScanner(
                controller: _scannerCtrl,
                onDetect: (BarcodeCapture capture) {
                  final Barcode? code = capture.barcodes.firstOrNull;
                  final String? raw = code?.rawValue;
                  if (raw != null) {
                    _onCodeFound(raw, format: code?.format.name ?? 'unknown');
                  }
                },
              ),
              CustomPaint(
                painter: _QrScannerOverlayPainter(
                  scanLineProgress: _scanLineCtrl,
                  isDetected: hasResult,
                ),
              ),
              Positioned(
                top: 16,
                right: 16,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Material(
                      color: Colors.black54,
                      shape: const CircleBorder(),
                      child: IconButton(
                        icon: _checkingGallery
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.photo_library_outlined,
                                color: Colors.white,
                              ),
                        tooltip: 'Scan from Gallery',
                        onPressed: _checkingGallery ? null : _scanFromGallery,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: Colors.black54,
                      shape: const CircleBorder(),
                      child: IconButton(
                        icon: Icon(
                          _torchOn ? Icons.flash_on : Icons.flash_off,
                          color: _torchOn ? Colors.amber : Colors.white,
                        ),
                        tooltip: 'Flash',
                        onPressed: _toggleTorch,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Flexible(
          flex: hasResult ? 5 : 2,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                top: BorderSide(color: Theme.of(context).dividerColor),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      hasResult ? 'Result (${_scannedFormat ?? ''})' : 'Result',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const Spacer(),
                    if (hasResult)
                      TextButton.icon(
                        onPressed: _resetScan,
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Scan Again'),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest
                          .withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        _scannedValue ??
                            'Point camera at a QR, EAN-13, UPC-A, or Code 128 barcode',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
                ),
                if (hasResult) ...<Widget>[
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _copyText(_scannedValue!),
                          icon: const Icon(Icons.copy, size: 18),
                          label: const Text('Copy'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _shareText(_scannedValue!),
                          icon: const Icon(Icons.share, size: 18),
                          label: const Text('Share'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGenerateTab(BuildContext context) {
    final String trimmed = _genCtrl.text.trim();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: <Widget>[
          TextField(
            controller: _genCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Text or URL',
              border: const OutlineInputBorder(),
              suffixIcon: _genCtrl.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _genCtrl.clear();
                        setState(() {});
                      },
                    ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 20),
          if (trimmed.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: <Widget>[
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(12),
                      child: QrImageView(
                        data: trimmed,
                        size: 220,
                        backgroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        OutlinedButton.icon(
                          onPressed: () => _copyText(trimmed),
                          icon: const Icon(Icons.copy, size: 18),
                          label: const Text('Copy'),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: () => _shareText(trimmed),
                          icon: const Icon(Icons.share, size: 18),
                          label: const Text('Share'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHistoryTab(BuildContext context) {
    if (_history.isEmpty) {
      return const Center(child: Text('No scan history yet'));
    }

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: <Widget>[
              Text('Recent Scans (${_history.length})'),
              const Spacer(),
              TextButton(
                onPressed: () => setState(() => _history.clear()),
                child: const Text('Clear'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: _history.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (BuildContext context, int index) {
              final Map<String, String> item = _history[index];
              final String value = item['value'] ?? '';
              final String format = item['format'] ?? '';
              return ListTile(
                title: Text(value, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(format),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    IconButton(
                      icon: const Icon(Icons.copy),
                      onPressed: () => _copyText(value),
                    ),
                    IconButton(
                      icon: const Icon(Icons.share),
                      onPressed: () => _shareText(value),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _QrScannerOverlayPainter extends CustomPainter {
  final Animation<double> scanLineProgress;
  final bool isDetected;

  _QrScannerOverlayPainter({
    required this.scanLineProgress,
    required this.isDetected,
  }) : super(repaint: scanLineProgress);

  @override
  void paint(Canvas canvas, Size size) {
    final double boxSize = (size.width * 0.64).clamp(160.0, 270.0);
    final double left = (size.width - boxSize) / 2;
    final double top = (size.height - boxSize) / 2 - 10;
    final Rect scanRect = Rect.fromLTWH(left, top, boxSize, boxSize);

    final Path dimPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(RRect.fromRectAndRadius(scanRect, const Radius.circular(16)))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(
      dimPath,
      Paint()..color = Colors.black.withValues(alpha: 0.55),
    );

    final double lineY = top + 12 + (boxSize - 24) * scanLineProgress.value;
    final Rect lineRect = Rect.fromLTWH(left + 10, lineY - 1.5, boxSize - 20, 3);
    final Paint linePaint = Paint()
      ..shader = LinearGradient(
        colors: <Color>[
          Colors.transparent,
          (isDetected ? Colors.greenAccent : Colors.redAccent)
              .withValues(alpha: 0.9),
          Colors.transparent,
        ],
      ).createShader(lineRect);

    canvas.drawRect(lineRect, linePaint);
  }

  @override
  bool shouldRepaint(covariant _QrScannerOverlayPainter oldDelegate) {
    return oldDelegate.isDetected != isDetected ||
        oldDelegate.scanLineProgress != scanLineProgress;
  }
}
