import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class CompressScreen extends StatefulWidget {
  const CompressScreen({super.key});

  @override
  State<CompressScreen> createState() => _CompressScreenState();
}

class _CompressScreenState extends State<CompressScreen> {
  final ImagePicker _picker = ImagePicker();
  Timer? _debounce;

  File? _originalFile;
  File? _compressedFile;
  int _originalBytes = 0;
  int _compressedBytes = 0;
  double _quality = 75;
  bool _compressing = false;
  bool _showOriginal = false;
  String? _savedPath;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    final file = File(picked.path);
    final bytes = await file.length();
    setState(() {
      _originalFile = file;
      _originalBytes = bytes;
      _compressedFile = null;
      _compressedBytes = 0;
      _savedPath = null;
      _showOriginal = false;
    });
    await _runCompress();
  }

  void _onQualityChanged(double value) {
    setState(() => _quality = value);
    if (_originalFile == null) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _runCompress);
  }

  Future<void> _runCompress() async {
    if (_originalFile == null) return;
    setState(() => _compressing = true);
    try {
      final tempDir = await getTemporaryDirectory();
      final outPath =
          '${tempDir.path}/comp_${DateTime.now().millisecondsSinceEpoch}.jpg';

      final result = await FlutterImageCompress.compressAndGetFile(
        _originalFile!.path,
        outPath,
        quality: _quality.round(),
        format: CompressFormat.jpeg,
      );

      if (result != null && mounted) {
        final outFile = File(result.path);
        final outBytes = await outFile.length();
        setState(() {
          _compressedFile = outFile;
          _compressedBytes = outBytes;
          _savedPath = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Compression failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _compressing = false);
    }
  }

  Future<void> _saveToDevice() async {
    if (_compressedFile == null) return;
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/UtilityBox_Images');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final dest = File(
        '${dir.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      await _compressedFile!.copy(dest.path);
      if (mounted) {
        setState(() => _savedPath = dest.path);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved to ${dest.path}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save failed: $e')),
        );
      }
    }
  }

  Future<void> _shareImage() async {
    final target = _savedPath != null ? File(_savedPath!) : _compressedFile;
    if (target == null || !await target.exists()) return;
    await Share.shareXFiles([XFile(target.path)], text: 'Compressed with UtilityBox');
  }

  @override
  Widget build(BuildContext context) {
    final int savedPercent = (_originalBytes > 0 && _compressedBytes > 0)
        ? (((_originalBytes - _compressedBytes) / _originalBytes) * 100)
            .clamp(-999, 99)
            .round()
        : 0;

    final File? previewFile =
        _showOriginal ? _originalFile : (_compressedFile ?? _originalFile);

    return Scaffold(
      appBar: AppBar(title: const Text('Compress Image')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: _pickImage,
              icon: const Icon(Icons.photo_library),
              label: Text(_originalFile == null ? 'Pick Image' : 'Change Image'),
            ),
            if (_originalFile != null) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    'Quality: ${_quality.round()}%',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  if (_compressing)
                    const Text(
                      'Updating...',
                      style: TextStyle(fontSize: 12, color: Colors.teal),
                    )
                  else if (_compressedBytes > 0)
                    Chip(
                      label: Text(
                        savedPercent >= 0 ? 'Saved $savedPercent%' : 'Larger',
                      ),
                    ),
                ],
              ),
              Slider(
                value: _quality,
                min: 10,
                max: 95,
                divisions: 17,
                label: '${_quality.round()}%',
                onChanged: _onQualityChanged,
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          const Text('Original', style: TextStyle(fontSize: 12)),
                          Text(
                            _formatBytes(_originalBytes),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const Icon(Icons.arrow_forward),
                      Column(
                        children: [
                          const Text('Compressed', style: TextStyle(fontSize: 12)),
                          Text(
                            _compressing
                                ? '...'
                                : _formatBytes(_compressedBytes),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.teal,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (previewFile != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Compressed Preview'),
                      selected: !_showOriginal,
                      onSelected: (_) => setState(() => _showOriginal = false),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Original'),
                      selected: _showOriginal,
                      onSelected: (_) => setState(() => _showOriginal = true),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    height: 240,
                    child: Image.file(previewFile, fit: BoxFit.contain),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (_compressedFile != null)
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _compressing ? null : _saveToDevice,
                        icon: const Icon(Icons.save_alt, size: 18),
                        label: const Text('Save'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _compressing ? null : _shareImage,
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
    );
  }
}
