import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

class PdfMergeScreen extends StatefulWidget {
  const PdfMergeScreen({super.key});

  @override
  State<PdfMergeScreen> createState() => _PdfMergeScreenState();
}

class _PdfMergeScreenState extends State<PdfMergeScreen> {
  List<File> _selectedPdfs = [];
  String? _mergedPath;

  Future<void> _pickPdfs() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      allowMultiple: true,
    );
    if (res != null) {
      setState(() {
        _selectedPdfs = res.paths.whereType<String>().map((p) => File(p)).toList();
        _mergedPath = null;
      });
    }
  }

  Future<void> _merge() async {
    if (_selectedPdfs.length < 2) return;
    final outDoc = PdfDocument();
    for (final f in _selectedPdfs) {
      final inDoc = PdfDocument(inputBytes: f.readAsBytesSync());
      for (int i = 0; i < inDoc.pages.count; i++) {
        final template = inDoc.pages[i].createTemplate();
        final page = outDoc.pages.add();
        page.graphics.drawPdfTemplate(template, const Offset(0, 0));
      }
      inDoc.dispose();
    }
    final dir = await getApplicationDocumentsDirectory();
    final outFile = File('${dir.path}/merged_${DateTime.now().millisecondsSinceEpoch}.pdf');
    await outFile.writeAsBytes(await outDoc.save());
    outDoc.dispose();
    if (mounted) setState(() => _mergedPath = outFile.path);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Merge PDF')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton.icon(
              onPressed: _pickPdfs,
              icon: const Icon(Icons.upload_file),
              label: const Text('Select PDF Files (2+)'),
            ),
            const SizedBox(height: 12),
            Text('Selected files: ${_selectedPdfs.length}'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _selectedPdfs.length >= 2 ? _merge : null,
              child: const Text('Merge PDFs'),
            ),
            if (_mergedPath != null) ...[
              const SizedBox(height: 16),
              Text('Output: $_mergedPath', style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => OpenFilex.open(_mergedPath!),
                child: const Text('Open Merged PDF'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
