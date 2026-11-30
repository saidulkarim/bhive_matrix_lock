import 'dart:ffi';
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

// Uses the Windows CNG implementation of PBKDF2-HMAC-SHA256.
// The verifier format and iteration count remain compatible with v0.2.
class NativePinKdf {
  static final _bcrypt = DynamicLibrary.open('bcrypt.dll');
  static final _open = _bcrypt.lookupFunction<
      Int32 Function(
          Pointer<Pointer<Void>>, Pointer<Utf16>, Pointer<Utf16>, Uint32),
      int Function(Pointer<Pointer<Void>>, Pointer<Utf16>, Pointer<Utf16>,
          int)>('BCryptOpenAlgorithmProvider');
  static final _derive = _bcrypt.lookupFunction<
      Int32 Function(Pointer<Void>, Pointer<Uint8>, Uint32, Pointer<Uint8>,
          Uint32, Uint64, Pointer<Uint8>, Uint32, Uint32),
      int Function(Pointer<Void>, Pointer<Uint8>, int, Pointer<Uint8>, int, int,
          Pointer<Uint8>, int, int)>('BCryptDeriveKeyPBKDF2');
  static final _close = _bcrypt.lookupFunction<
      Int32 Function(Pointer<Void>, Uint32),
      int Function(Pointer<Void>, int)>('BCryptCloseAlgorithmProvider');

  static List<int> derive(List<int> password, List<int> salt) {
    final handle = calloc<Pointer<Void>>();
    final algorithm = 'SHA256'.toNativeUtf16();
    final secret = calloc<Uint8>(password.length);
    final nonce = calloc<Uint8>(salt.length);
    final output = calloc<Uint8>(32);
    try {
      secret.asTypedList(password.length).setAll(0, password);
      nonce.asTypedList(salt.length).setAll(0, salt);
      final opened =
          _open(handle, algorithm, nullptr, 8); // BCRYPT_ALG_HANDLE_HMAC_FLAG
      if (opened != 0) throw StateError('CNG provider error: $opened');
      final result = _derive(handle.value, secret, password.length, nonce,
          salt.length, 600000, output, 32, 0);
      if (result != 0) throw StateError('CNG PBKDF2 error: $result');
      return Uint8List.fromList(output.asTypedList(32));
    } finally {
      if (handle.value != nullptr) _close(handle.value, 0);
      secret.asTypedList(password.length).fillRange(0, password.length, 0);
      output.asTypedList(32).fillRange(0, 32, 0);
      calloc.free(output);
      calloc.free(nonce);
      calloc.free(secret);
      calloc.free(algorithm);
      calloc.free(handle);
    }
  }
}
