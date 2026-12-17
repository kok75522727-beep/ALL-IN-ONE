import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

class QrScreen extends StatefulWidget {
  const QrScreen({super.key});

  @override
  State<QrScreen> createState() => _QrScreenState();
}

class _QrScreenState extends State<QrScreen> with TickerProviderStateMixin {
  late final TabController _tab;
  late final AnimationController _scanLineCtrl;
  final MobileScannerController _scannerCtrl = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
    torchEnabled: false,
  );
  final ImagePicker _picker = ImagePicker();

  String? _scannedValue;
  bool _torchOn = false;
  bool _checkingGallery = false;
  final TextEditingController _genCtrl =
      TextEditingController(text: 'https://example.com');

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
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

  void _onCodeFound(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty || cleaned == _scannedValue) return;
    _scanLineCtrl.stop();
    HapticFeedback.mediumImpact();
    setState(() => _scannedValue = cleaned);
  }

  void _resetScan() {
    setState(() => _scannedValue = null);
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
      final String? raw = capture?.barcodes.firstOrNull?.rawValue;

      if (!mounted) return;
      if (raw != null && raw.trim().isNotEmpty) {
        _onCodeFound(raw);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No QR code or barcode found in this image')),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('QR Code'),
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(icon: Icon(Icons.qr_code_scanner), text: 'Scan'),
            Tab(icon: Icon(Icons.qr_code_2), text: 'Generate'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _buildScanTab(context),
          _buildGenerateTab(context),
        ],
      ),
    );
  }

  Widget _buildScanTab(BuildContext context) {
    final bool hasResult = _scannedValue != null;

    return Column(
      children: [
        Expanded(
          flex: hasResult ? 4 : 6,
          child: Stack(
            fit: StackFit.expand,
            children: [
              MobileScanner(
                controller: _scannerCtrl,
                onDetect: (capture) {
                  final raw = capture.barcodes.firstOrNull?.rawValue;
                  if (raw != null) {
                    _onCodeFound(raw);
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
                  children: [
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
                            : const Icon(Icons.photo_library_outlined, color: Colors.white),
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
              Positioned(
                bottom: 14,
                left: 16,
                right: 16,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      hasResult
                          ? 'Code detected'
                          : 'Align QR or barcode inside the square frame',
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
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
              children: [
                Row(
                  children: [
                    const Text(
                      'Result',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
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
                          .withOpacity(0.5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        _scannedValue ??
                            'Point camera at a code or pick a photo from Gallery',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
                ),
                if (hasResult) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _scannedValue!));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Copied to clipboard')),
                        );
                      },
                      icon: const Icon(Icons.copy, size: 18),
                      label: const Text('Copy Result'),
                    ),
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
    final trimmed = _genCtrl.text.trim();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                label: const Text('Sample URL'),
                onPressed: () {
                  _genCtrl.text = 'https://example.com';
                  setState(() {});
                },
              ),
              ActionChip(
                label: const Text('Wi-Fi Format'),
                onPressed: () {
                  _genCtrl.text = 'WIFI:T:WPA;S:MyWiFi;P:12345678;;';
                  setState(() {});
                },
              ),
              ActionChip(
                label: const Text('Plain Text'),
                onPressed: () {
                  _genCtrl.text = 'Hello from UtilityBox!';
                  setState(() {});
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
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
          const SizedBox(height: 24),
          if (trimmed.isNotEmpty)
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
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
                    Text(
                      trimmed,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: trimmed));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('QR text copied')),
                        );
                      },
                      icon: const Icon(Icons.copy, size: 18),
                      label: const Text('Copy QR Text'),
                    ),
                  ],
                ),
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: Text('Enter text or a URL above to generate a QR code.'),
            ),
        ],
      ),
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
      Paint()..color = Colors.black.withOpacity(0.55),
    );

    final Color accentColor = isDetected ? Colors.greenAccent : Colors.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(scanRect, const Radius.circular(16)),
      Paint()
        ..color = accentColor.withOpacity(0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    const double cornerLen = 28.0;
    const double strokeW = 4.0;
    final Paint cornerPaint = Paint()
      ..color = isDetected ? Colors.greenAccent : Colors.cyanAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(Offset(left, top + cornerLen), Offset(left, top), cornerPaint);
    canvas.drawLine(Offset(left, top), Offset(left + cornerLen, top), cornerPaint);

    final double right = left + boxSize;
    canvas.drawLine(Offset(right - cornerLen, top), Offset(right, top), cornerPaint);
    canvas.drawLine(Offset(right, top), Offset(right, top + cornerLen), cornerPaint);

    final double bottom = top + boxSize;
    canvas.drawLine(Offset(left, bottom - cornerLen), Offset(left, bottom), cornerPaint);
    canvas.drawLine(Offset(left, bottom), Offset(left + cornerLen, bottom), cornerPaint);

    canvas.drawLine(Offset(right - cornerLen, bottom), Offset(right, bottom), cornerPaint);
    canvas.drawLine(Offset(right, bottom), Offset(right, bottom - cornerLen), cornerPaint);

    final double lineY = top + 12 + (boxSize - 24) * scanLineProgress.value;
    final Rect lineRect = Rect.fromLTWH(left + 10, lineY - 1.5, boxSize - 20, 3);
    final Paint linePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          (isDetected ? Colors.greenAccent : Colors.redAccent).withOpacity(0.9),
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
