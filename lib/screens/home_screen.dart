import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../core/services/ad_service.dart';
import '../core/services/app_state.dart';
import 'qr_screen.dart';
import 'doc_pdf_screen.dart';
import 'compress_screen.dart';
import 'pdf_merge_screen.dart';
import 'converter_screen.dart';
import 'notes_screen.dart';

class _ToolItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Widget screen;

  _ToolItem(this.title, this.subtitle, this.icon, this.color, this.screen);
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _openVipSheet(BuildContext context, UtilityAppState state) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.crown, size: 48, color: Colors.amber),
            const SizedBox(height: 12),
            const Text(
              'UtilityBox VIP',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ad-free experience across all 6 offline tools.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: () async {
                  await state.setVip(true);
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('VIP Activated! Ads removed.')),
                    );
                  }
                },
                child: const Text('Unlock VIP - \$2.99'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<UtilityAppState>();
    final isDark = state.isDarkMode;

    final tools = [
      _ToolItem('QR Code', 'Scan & Generate', LucideIcons.qrCode, Colors.blue, const QrScreen()),
      _ToolItem('Image to PDF', 'Scan or Pick Photos', LucideIcons.fileText, Colors.indigo, const DocPdfScreen()),
      _ToolItem('Compress Image', 'Reduce File Size', LucideIcons.minimize2, Colors.teal, const CompressScreen()),
      _ToolItem('Merge PDF', 'Combine PDF Files', LucideIcons.files, Colors.deepOrange, const PdfMergeScreen()),
      _ToolItem('Unit Converter', 'Metric & Imperial', LucideIcons.arrowLeftRight, Colors.green, const ConverterScreen()),
      _ToolItem('Quick Notes', 'Offline SQLite', LucideIcons.stickyNote, Colors.amber.shade700, const NotesScreen()),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('UtilityBox', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          if (!state.isVip)
            TextButton.icon(
              onPressed: () => _openVipSheet(context, state),
              icon: const Icon(LucideIcons.crown, color: Colors.amber, size: 18),
              label: const Text('No Ads', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          IconButton(
            icon: Icon(isDark ? LucideIcons.sun : LucideIcons.moon),
            onPressed: state.toggleTheme,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 1.1,
              ),
              itemCount: tools.length,
              itemBuilder: (context, index) {
                final item = tools[index];
                return InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () {
                    AdService.showInterstitial(isVip: state.isVip);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => item.screen));
                  },
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: item.color.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(item.icon, color: item.color, size: 28),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.grey[400] : Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: AdBannerBox(isVip: state.isVip),
            ),
          ),
        ],
      ),
    );
  }
}
