import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;

class DocPdfScreen extends StatefulWidget {
  const DocPdfScreen({super.key});

  @override
  State<DocPdfScreen> createState() => _DocPdfScreenState();
}

class _DocPdfScreenState extends State<DocPdfScreen> {
  String? _lastPdfPath;
  bool _busy = false;

  Future<void> _scanDocument() async {
    setState(() => _busy = true);
    try {
      final scanner = DocumentScanner(
        options: DocumentScannerOptions(
          documentFormat: DocumentFormat.pdf,
          mode: ScannerMode.filter,
          pageLimit: 10,
        ),
      );
      final result = await scanner.scanDocument();
      scanner.close();
      if (result.pdf != null && mounted) {
        setState(() => _lastPdfPath = result.pdf!.uri);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _imagesToPdf() async {
    final picker = ImagePicker();
    final picked = await picker.pickMultiImage();
    if (picked.isEmpty) return;

    setState(() => _busy = true);
    try {
      final doc = pw.Document();
      for (final xfile in picked) {
        final bytes = await File(xfile.path).readAsBytes();
        final img = pw.MemoryImage(bytes);
        doc.addPage(
          pw.Page(build: (_) => pw.Center(child: pw.Image(img))),
        );
      }
      final dir = await getApplicationDocumentsDirectory();
      final outFile = File('${dir.path}/images_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await outFile.writeAsBytes(await doc.save());
      if (mounted) setState(() => _lastPdfPath = outFile.path);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Doc & Image PDF')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton.icon(
              onPressed: _busy ? null : _scanDocument,
              icon: const Icon(Icons.document_scanner),
              label: const Text('Scan Document to PDF'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy ? null : _imagesToPdf,
              icon: const Icon(Icons.photo_library),
              label: const Text('Convert Gallery Images to PDF'),
            ),
            const SizedBox(height: 24),
            if (_busy) const Center(child: CircularProgressIndicator()),
            if (_lastPdfPath != null) ...[
              Text('Saved: $_lastPdfPath', style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => OpenFilex.open(_lastPdfPath!),
                child: const Text('Open PDF'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
