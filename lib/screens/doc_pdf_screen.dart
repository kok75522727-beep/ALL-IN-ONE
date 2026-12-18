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
  final ImagePicker _picker = ImagePicker();

  String? _lastPdfPath;
  bool _busy = false;
  String _statusText = '';
  List<File> _savedPdfs = [];

  @override
  void initState() {
    super.initState();
    _loadSavedPdfs();
  }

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

  String _sanitizeBaseName(String raw) {
    final cleaned = raw
        .replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '')
        .replaceAll(RegExp(r'[^\w\- ]'), '_')
        .trim()
        .replaceAll(RegExp(r'\s+'), '_');
    return cleaned.isEmpty
        ? 'doc_${DateTime.now().millisecondsSinceEpoch}'
        : cleaned;
  }

  String _buildFileName() {
    final custom = _nameCtrl.text.trim();
    if (custom.isEmpty) {
      return 'doc_${DateTime.now().millisecondsSinceEpoch}.pdf';
    }
    return '${_sanitizeBaseName(custom)}.pdf';
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Future<Directory> _pdfDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/UtilityBox_PDFs');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<void> _loadSavedPdfs() async {
    try {
      final dir = await _pdfDir();
      final files = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.toLowerCase().endsWith('.pdf'))
          .toList()
        ..sort(
          (a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()),
        );
      if (mounted) {
        setState(() {
          _savedPdfs = files;
          _lastPdfPath ??= files.isNotEmpty ? files.first.path : null;
        });
      }
    } catch (_) {}
  }

  Future<void> _scanDocument() async {
    setState(() {
      _busy = true;
      _statusText = 'Opening document scanner...';
    });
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
        setState(() => _statusText = 'Saving scanned PDF...');
        final srcPath = _normalizePath(result.pdf!.uri);
        final srcFile = File(srcPath);
        final dir = await _pdfDir();
        final fileName = _buildFileName();
        final destFile = File('${dir.path}/$fileName');

        if (await srcFile.exists()) {
          await srcFile.copy(destFile.path);
        } else {
          throw Exception('Scanned PDF file not found');
        }

        await _loadSavedPdfs();
        if (mounted) {
          setState(() => _lastPdfPath = destFile.path);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Saved: $fileName')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Scan failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _statusText = '';
        });
      }
    }
  }

  Future<void> _imagesToPdf() async {
    final picked = await _picker.pickMultiImage();
    if (picked.isEmpty) return;

    setState(() {
      _busy = true;
      _statusText = 'Building PDF from ${picked.length} image(s)...';
    });
    try {
      final doc = pw.Document();
      for (final xfile in picked) {
        final bytes = await File(xfile.path).readAsBytes();
        final img = pw.MemoryImage(bytes);
        doc.addPage(
          pw.Page(
            build: (_) => pw.Center(
              child: pw.Image(img, fit: pw.BoxFit.contain),
            ),
          ),
        );
      }
      final dir = await _pdfDir();
      final fileName = _buildFileName();
      final outFile = File('${dir.path}/$fileName');
      await outFile.writeAsBytes(await doc.save());

      await _loadSavedPdfs();
      if (mounted) {
        setState(() => _lastPdfPath = outFile.path);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved: $fileName')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF creation failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _statusText = '';
        });
      }
    }
  }

  Future<void> _shareFile(String path) async {
    final file = File(path);
    if (!await file.exists()) return;
    await Share.shareXFiles([XFile(file.path)], text: 'Shared from UtilityBox');
  }

  Future<void> _renameFile(File file) async {
    final currentName = file.uri.pathSegments.last.replaceAll(
      RegExp(r'\.pdf$', caseSensitive: false),
      '',
    );
    final ctrl = TextEditingController(text: currentName);
    final newBase = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename PDF'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'New file name',
            suffixText: '.pdf',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (newBase == null || newBase.isEmpty) return;
    final targetPath = '${file.parent.path}/${_sanitizeBaseName(newBase)}.pdf';
    if (targetPath == file.path) return;

    final renamed = await file.rename(targetPath);
    if (_lastPdfPath == file.path) {
      _lastPdfPath = renamed.path;
    }
    await _loadSavedPdfs();
  }

  Future<void> _deleteFile(File file) async {
    if (await file.exists()) {
      await file.delete();
    }
    if (_lastPdfPath == file.path) {
      _lastPdfPath = null;
    }
    await _loadSavedPdfs();
  }

  @override
  Widget build(BuildContext context) {
    final File? activeFile =
        _lastPdfPath != null && File(_lastPdfPath!).existsSync()
            ? File(_lastPdfPath!)
            : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Doc & Image PDF')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(
              labelText: 'Custom PDF Name (Optional)',
              hintText: 'e.g. invoice_dec',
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
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : _scanDocument,
                  icon: const Icon(Icons.document_scanner),
                  label: const Text('Scan PDF'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _imagesToPdf,
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Images to PDF'),
                ),
              ),
            ],
          ),
          if (_busy) ...[
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                const SizedBox(width: 12),
                Text(_statusText.isEmpty ? 'Processing...' : _statusText),
              ],
            ),
          ],
          if (activeFile != null) ...[
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Latest PDF',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      activeFile.uri.pathSegments.last,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Size: ${_formatBytes(activeFile.lengthSync())}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => OpenFilex.open(activeFile.path),
                            icon: const Icon(Icons.open_in_new, size: 18),
                            label: const Text('Open'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _shareFile(activeFile.path),
                            icon: const Icon(Icons.share, size: 18),
                            label: const Text('Share'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 22),
          Text(
            'Saved PDFs (${_savedPdfs.length})',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          if (_savedPdfs.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text('No saved PDFs yet. Scan or convert images above.'),
            )
          else
            ..._savedPdfs.map((file) {
              final name = file.uri.pathSegments.last;
              final size = _formatBytes(file.lengthSync());
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.picture_as_pdf, color: Colors.indigo),
                  title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(size),
                  onTap: () => OpenFilex.open(file.path),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'open') OpenFilex.open(file.path);
                      if (value == 'share') _shareFile(file.path);
                      if (value == 'rename') _renameFile(file);
                      if (value == 'delete') _deleteFile(file);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'open', child: Text('Open')),
                      PopupMenuItem(value: 'share', child: Text('Share')),
                      PopupMenuItem(value: 'rename', child: Text('Rename')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
