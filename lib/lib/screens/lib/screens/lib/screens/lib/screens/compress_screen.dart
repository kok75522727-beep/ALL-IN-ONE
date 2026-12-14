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
  File? _original;
  File? _compressed;
  double _quality = 70;

  Future<void> _pickAndCompress() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    setState(() {
      _original = File(picked.path);
      _compressed = null;
    });
    await _runCompress();
  }

  Future<void> _runCompress() async {
    if (_original == null) return;
    final dir = await getTemporaryDirectory();
    final outPath = '${dir.path}/comp_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final res = await FlutterImageCompress.compressAndGetFile(
      _original!.absolute.path,
      outPath,
      quality: _quality.round(),
    );
    if (res != null && mounted) {
      setState(() => _compressed = File(res.path));
    }
  }

  String _kb(File? f) => f == null ? '-' : '${(f.lengthSync() / 1024).toStringAsFixed(1)} KB';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Compress Image')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            ElevatedButton.icon(
              onPressed: _pickAndCompress,
              icon: const Icon(Icons.image),
              label: const Text('Pick Image'),
            ),
            const SizedBox(height: 16),
            Text('Quality: ${_quality.round()}%'),
            Slider(
              value: _quality,
              min: 10,
              max: 95,
              onChanged: (v) => setState(() => _quality = v),
              onChangeEnd: (_) => _runCompress(),
            ),
            const SizedBox(height: 16),
            if (_original != null) ...[
              Text('Original: ${_kb(_original)}'),
              Text('Compressed: ${_kb(_compressed)}'),
              const SizedBox(height: 16),
              if (_compressed != null)
                FilledButton.icon(
                  onPressed: () => Share.shareXFiles([XFile(_compressed!.path)]),
                  icon: const Icon(Icons.share),
                  label: const Text('Share Compressed Image'),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
