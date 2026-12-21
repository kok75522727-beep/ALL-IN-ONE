import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/services/totp_service.dart';

class AuthenticatorScreen extends StatefulWidget {
  const AuthenticatorScreen({super.key});

  @override
  State<AuthenticatorScreen> createState() => _AuthenticatorScreenState();
}

class _AuthenticatorScreenState extends State<AuthenticatorScreen> {
  static const MethodChannel _securityChannel =
      MethodChannel('utilitybox/security');
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _storageKey = 'totp_accounts_v1';

  final List> _accounts = >[];
  Timer? _timer;
  int _remaining = 30;

  @override
  void initState() {
    super.initState();
    _setSecure(true);
    _loadAccounts();
    _remaining = TotpService.secondsRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _remaining = TotpService.secondsRemaining());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _setSecure(false);
    super.dispose();
  }

  Future<void> _setSecure(bool enabled) async {
    try {
      await _securityChannel.invokeMethod('setSecureFlag', <String, dynamic>{
        'enabled': enabled,
      });
    } catch (_) {}
  }

  Future<void> _loadAccounts() async {
    final String? raw = await _storage.read(key: _storageKey);
    if (raw == null || raw.isEmpty || !mounted) return;
    final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
    setState(() {
      _accounts
        ..clear()
        ..addAll(
          decoded.map((dynamic e) => Map<String, String>.from(e as Map)),
        );
    });
  }

  Future<void> _saveAccounts() async {
    await _storage.write(key: _storageKey, value: jsonEncode(_accounts));
  }

  Future<void> _addAccountDialog() async {
    final TextEditingController labelCtrl = TextEditingController();
    final TextEditingController secretCtrl = TextEditingController();

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          title: const Text('Add 2FA Account'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: labelCtrl,
                decoration:
                    const InputDecoration(labelText: 'Label (e.g. GitHub)'),
              ),
              TextField(
                controller: secretCtrl,
                decoration:
                    const InputDecoration(labelText: 'Base32 Secret Key'),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (saved == true && secretCtrl.text.trim().isNotEmpty) {
      setState(() {
        _accounts.add(<String, String>{
          'label': labelCtrl.text.trim().isEmpty
              ? 'Account'
              : labelCtrl.text.trim(),
          'secret': secretCtrl.text.trim(),
        });
      });
      await _saveAccounts();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Authenticator (2FA)'),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: Text('${_remaining}s')),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addAccountDialog,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: <Widget>[
          LinearProgressIndicator(value: _remaining / 30.0),
          Expanded(
            child: _accounts.isEmpty
                ? const Center(child: Text('No 2FA accounts yet. Tap + to add.'))
                : ListView.builder(
                    itemCount: _accounts.length,
                    itemBuilder: (BuildContext context, int i) {
                      final Map<String, String> acc = _accounts[i];
                      final String code =
                          TotpService.generateCode(acc['secret'] ?? '');
                      return ListTile(
                        title: Text(acc['label'] ?? 'Account'),
                        subtitle: Text(
                          code,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 4,
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.copy),
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: code));
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('2FA code copied')),
                            );
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
