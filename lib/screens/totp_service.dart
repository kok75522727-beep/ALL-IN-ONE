import 'dart:typed_data';
import 'package:crypto/crypto.dart';

class TotpService {
  static const String _alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

  static Uint8List decodeBase32(String input) {
    final String clean = input.replaceAll(RegExp(r'[\s=-]'), '').toUpperCase();
    final List<int> bytes = <int>[];
    int buffer = 0;
    int bitsLeft = 0;

    for (final int codeUnit in clean.codeUnits) {
      final int val = _alphabet.indexOf(String.fromCharCode(codeUnit));
      if (val < 0) continue;
      buffer = (buffer << 5) | val;
      bitsLeft += 5;
      if (bitsLeft >= 8) {
        bitsLeft -= 8;
        bytes.add((buffer >> bitsLeft) & 0xFF);
      }
    }
    return Uint8List.fromList(bytes);
  }

  static String generateCode(
    String base32Secret, {
    int periodSeconds = 30,
    int digits = 6,
    DateTime? now,
  }) {
    final Uint8List key = decodeBase32(base32Secret);
    final int unixSeconds =
        (now ?? DateTime.now().toUtc()).millisecondsSinceEpoch ~/ 1000;
    final int counter = unixSeconds ~/ periodSeconds;

    final ByteData counterBytes = ByteData(8)..setUint64(0, counter, Endian.big);
    final Digest digest =
        Hmac(sha1, key).convert(counterBytes.buffer.asUint8List());
    final List<int> hash = digest.bytes;

    final int offset = hash.last & 0x0F;
    final int binary = ((hash[offset] & 0x7F) << 24) |
        ((hash[offset + 1] & 0xFF) << 16) |
        ((hash[offset + 2] & 0xFF) << 8) |
        (hash[offset + 3] & 0xFF);

    int mod = 1;
    for (int i = 0; i < digits; i++) {
      mod *= 10;
    }
    return (binary % mod).toString().padLeft(digits, '0');
  }

  static int secondsRemaining({int periodSeconds = 30, DateTime? now}) {
    final int unixSeconds =
        (now ?? DateTime.now().toUtc()).millisecondsSinceEpoch ~/ 1000;
    return periodSeconds - (unixSeconds % periodSeconds);
  }
}
