import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

class DocPdfScreen extends StatefulWidget {
  const DocPdfScreen({super.key});

  @override
  State<DocPdfScreen> createState() => _DocPdfScreenState();
}

class _DocPdfScreenState extends State<DocPdfScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  String? _lastPdfPath;
  bool _busy = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  String _normalizePath(String rawPathOrUri) {
    if (rawPathOrUri.startsWith('file://')) {
      return Uri.parse(rawPathOrUri).toFilePath();
    }
    return rawPathOrUri;
  }

  String _buildFileName() {
    final raw = _nameCtrl.text.trim();
    if (raw.isEmpty) {
      return 'doc_${DateTime.now().millisecondsSinceEpoch}.pdf';
    }
    final sanitized = raw.replaceAll(RegExp(r'[^\w\- ]'), '_').trim();
    final base = sanitized.isEmpty
        ? 'doc_${DateTime.now().millisecondsSinceEpoch}'
        : sanitized.replaceAll(RegExp(r'\s+'), '_');
    return base.toLowerCase().endsWith('.pdf') ? base : '$base.pdf';
  }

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
        final path = _normalizePath(result.pdf!.uri);
        setState(() => _lastPdfPath = path);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Scan failed: $e')),
        );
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
      final fileName = _buildFileName();
      final outFile = File('${dir.path}/$fileName');
      await outFile.writeAsBytes(await doc.save());

      if (mounted) {
        setState(() => _lastPdfPath = outFile.path);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved PDF: $fileName')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF creation failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sharePdf() async {
    if (_lastPdfPath == null) return;
    final file = File(_lastPdfPath!);
    if (!await file.exists()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PDF file not found on device')),
        );
      }
      return;
    }
    await Share.shareXFiles([XFile(file.path)], text: 'Created with UtilityBox');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Doc & Image PDF')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: 'Custom PDF Name (Optional)',
                hintText: 'e.g. my_document',
                border: const OutlineInputBorder(),
                suffixIcon: _nameCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _nameCtrl.clear();
                          setState(() {});
                        },
                      ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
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
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Last Generated PDF',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _lastPdfPath!,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => OpenFilex.open(_lastPdfPath!),
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: const Text('Open PDF'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _sharePdf,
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
