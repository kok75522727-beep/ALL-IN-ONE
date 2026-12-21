import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PdfReaderScreen extends StatefulWidget {
  const PdfReaderScreen({super.key});

  @override
  State<PdfReaderScreen> createState() => _PdfReaderScreenState();
}

class _PdfReaderScreenState extends State<PdfReaderScreen> {
  static const MethodChannel _channel = MethodChannel('utilitybox/pdf_renderer');
  static const String _recentKey = 'recent_pdfs_v1';

  List<String> _recentPaths = <String>[];
  String? _currentPath;
  int _pageCount = 0;
  int _currentPage = 0;
  Uint8List? _pageBytes;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadRecent();
  }

  @override
  void dispose() {
    _channel.invokeMethod('closePdf');
    super.dispose();
  }

  Future<void> _loadRecent() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _recentPaths = prefs.getStringList(_recentKey) ?? <String>[];
    });
  }

  Future<void> _saveRecent(String path) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> updated = <String>[
      path,
      ..._recentPaths.where((String p) => p != path),
    ].take(15).toList();
    await prefs.setStringList(_recentKey, updated);
    if (!mounted) return;
    setState(() => _recentPaths = updated);
  }

  Future<void> _pickPdf() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['pdf'],
    );
    final String? path = result?.files.single.path;
    if (path != null) {
      await _openPdf(path);
    }
  }

  Future<void> _openPdf(String path) async {
    setState(() {
      _loading = true;
      _currentPath = path;
      _currentPage = 0;
      _pageBytes = null;
    });

    try {
      final int count = await _channel.invokeMethod<int>(
            'openPdf',
            <String, dynamic>{'path': path},
          ) ??
          0;
      await _saveRecent(path);
      if (!mounted) return;
      setState(() => _pageCount = count);
      if (count > 0) {
        await _renderPage(0);
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF error: ${e.message ?? e.code}')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _renderPage(int index) async {
    if (index < 0 || index >= _pageCount) return;
    setState(() => _loading = true);
    try {
      final Uint8List? bytes = await _channel.invokeMethod<Uint8List>(
        'renderPage',
        <String, dynamic>{'index': index},
      );
      if (!mounted) return;
      setState(() {
        _currentPage = index;
        _pageBytes = bytes;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF Reader'),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.folder_open),
            tooltip: 'Open PDF',
            onPressed: _pickPdf,
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          if (_recentPaths.isNotEmpty)
            SizedBox(
              height: 48,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _recentPaths.length,
                itemBuilder: (BuildContext context, int i) {
                  final String p = _recentPaths[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: ChoiceChip(
                      label: Text(p.split('/').last),
                      selected: _currentPath == p,
                      onSelected: (_) => _openPdf(p),
                    ),
                  );
                },
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _pageBytes == null
                    ? Center(
                        child: FilledButton.icon(
                          onPressed: _pickPdf,
                          icon: const Icon(Icons.picture_as_pdf),
                          label: const Text('Select PDF File'),
                        ),
                      )
                    : InteractiveViewer(
                        minScale: 1.0,
                        maxScale: 4.0,
                        child: Center(child: Image.memory(_pageBytes!)),
                      ),
          ),
          if (_pageCount > 0)
            SafeArea(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: <Widget>[
                  IconButton(
                    onPressed:
                        _currentPage > 0 ? () => _renderPage(_currentPage - 1) : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text('Page ${_currentPage + 1} / $_pageCount'),
                  IconButton(
                    onPressed: _currentPage + 1 < _pageCount
                        ? () => _renderPage(_currentPage + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
