import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:path_provider/path_provider.dart';
import 'native_pin_kdf.dart';

class Settings {
  bool startup = false,
      autoLock = false,
      nativeLock = true,
      matrix = true,
      pin = false,
      clock24 = true;
  String clockPosition = 'top';
  bool doubleLNative = false;
  int idleMinutes = 5;
  bool doubleL = false;
  int doubleLWindow = 350;
  double rainSpeed = 1, rainDensity = .8;
  String hiddenText = '';
  String salt = '', verifier = '';
  bool get configured => salt.isNotEmpty && verifier.isNotEmpty;
  int pinDigits = 0;
  bool get needsPinUpgrade => configured && pinDigits != 4;
  static final _kdf =
      Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: 600000, bits: 256);
  static Future<File> _file() async {
    final root = await getApplicationSupportDirectory();
    await root.create(recursive: true);
    return File('${root.path}${Platform.pathSeparator}settings.json');
  }

  static Future<Settings> load() async {
    final s = Settings();
    final f = await _file();
    if (!await f.exists()) return s;
    final j = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
    s.startup = j['startup'] == true;
    s.autoLock = j['autoLock'] == true;
    s.nativeLock = j['nativeLock'] != false;
    s.matrix = j['matrix'] != false;
    s.pin = true;
    s.pinDigits = j['pinDigits'] == 4 ? 4 : 0;
    s.clock24 = j['clock24'] != false;
    s.idleMinutes = ((j['idleMinutes'] as int?) ?? 5).clamp(1, 120).toInt();
    s.doubleL = j['doubleL'] == true;
    s.doubleLNative = j['doubleLNative'] == true;
    final position = j['clockPosition'];
    if (position == 'top' || position == 'center' || position == 'hidden') {
      s.clockPosition = position as String;
    }
    s.doubleLWindow =
        ((j['doubleLWindow'] as int?) ?? 350).clamp(150, 600).toInt();
    s.rainSpeed = ((j['rainSpeed'] as num?) ?? 1).clamp(.3, 3).toDouble();
    s.rainDensity = ((j['rainDensity'] as num?) ?? .8).clamp(.1, 1).toDouble();
    s.hiddenText = j['hiddenText'] as String? ?? '';
    s.salt = j['salt'] as String? ?? '';
    s.verifier = j['verifier'] as String? ?? '';
    return s;
  }

  Future<void> save() async {
    final f = await _file();
    await f.writeAsString(
        const JsonEncoder.withIndent('  ').convert({
          'startup': startup,
          'autoLock': autoLock,
          'nativeLock': nativeLock,
          'matrix': matrix,
          'pin': true,
          'pinDigits': pinDigits,
          'clock24': clock24,
          'idleMinutes': idleMinutes,
          'salt': salt,
          'verifier': verifier,
          'clockPosition': clockPosition,
          'doubleLNative': doubleLNative,
          'doubleL': doubleL,
          'doubleLWindow': doubleLWindow,
          'rainSpeed': rainSpeed,
          'rainDensity': rainDensity,
          'hiddenText': hiddenText,
        }),
        flush: true);
  }

  Future<List<int>> _derive(String secret, List<int> nonce) async {
    return Isolate.run(() async {
      if (Platform.isWindows) {
        try {
          return NativePinKdf.derive(utf8.encode(secret), nonce);
        } catch (_) {/* Fall back to the compatible Dart implementation. */}
      }
      final key = await _kdf.deriveKey(
          secretKey: SecretKey(utf8.encode(secret)), nonce: nonce);
      return key.extractBytes();
    });
  }

  Future<void> setSecret(String secret) async {
    if (!RegExp(r"^[0-9]{4}$").hasMatch(secret)) {
      throw ArgumentError("Use exactly four digits.");
    }
    final r = Random.secure();
    final nonce = List<int>.generate(24, (_) => r.nextInt(256));
    final hash = await _derive(secret, nonce);
    salt = base64Encode(nonce);
    verifier = base64Encode(hash);
    pinDigits = 4;
    pin = true;
  }

  Future<bool> verify(String secret) async {
    if (!configured) return false;
    final a = await _derive(secret, base64Decode(salt));
    final b = base64Decode(verifier);
    if (a.length != b.length) return false;
    var difference = 0;
    for (var i = 0; i < a.length; i++) {
      difference |= a[i] ^ b[i];
    }
    return difference == 0;
  }
}
