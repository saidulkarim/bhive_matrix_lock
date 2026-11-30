import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';

final class LastInputInfo extends Struct {
  @Uint32()
  external int cbSize;
  @Uint32()
  external int dwTime;
}

class WindowsService {
  static final _user = DynamicLibrary.open('user32.dll');
  static final _kernel = DynamicLibrary.open('kernel32.dll');
  static final _lock =
      _user.lookupFunction<Int32 Function(), int Function()>('LockWorkStation');
  static final _input = _user.lookupFunction<
      Int32 Function(Pointer<LastInputInfo>),
      int Function(Pointer<LastInputInfo>)>('GetLastInputInfo');
  static final _ticks =
      _kernel.lookupFunction<Uint32 Function(), int Function()>('GetTickCount');
  static final _key =
      _user.lookupFunction<Int16 Function(Int32), int Function(int)>(
          'GetAsyncKeyState');
  static final _createMutex = _kernel.lookupFunction<
      IntPtr Function(Pointer<Void>, Int32, Pointer<Utf16>),
      int Function(Pointer<Void>, int, Pointer<Utf16>)>('CreateMutexW');
  static final _lastError =
      _kernel.lookupFunction<Uint32 Function(), int Function()>('GetLastError');
  static final _closeHandle = _kernel
      .lookupFunction<Int32 Function(IntPtr), int Function(int)>('CloseHandle');
  // Windows releases this handle automatically when the process exits.
  static int _instanceHandle = 0;
  static bool acquireInstance() {
    if (_instanceHandle != 0) return true;
    final name = r'Local\com.bhive.matrix_lock'.toNativeUtf16();
    try {
      final handle = _createMutex(nullptr, 0, name);
      final error = _lastError();
      if (handle == 0) throw StateError('Cannot create instance mutex: $error');
      if (error == 183) {
        _closeHandle(handle);
        return false;
      }
      _instanceHandle = handle;
      return true;
    } finally {
      calloc.free(name);
    }
  }

  static bool lDown() => (_key(0x4C) & 0x8000) != 0;
  static bool lock() => _lock() != 0;
  static Duration? idle() {
    final p = calloc<LastInputInfo>();
    try {
      p.ref.cbSize = sizeOf<LastInputInfo>();
      if (_input(p) == 0) return null;
      return Duration(milliseconds: (_ticks() - p.ref.dwTime) & 0xffffffff);
    } finally {
      calloc.free(p);
    }
  }

  static Future<void> startup(bool enabled) async {
    const key = r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run';
    const name = 'BHiveMatrixLock';
    final args = enabled
        ? [
            'add',
            key,
            '/v',
            name,
            '/t',
            'REG_SZ',
            '/d',
            '"${Platform.resolvedExecutable}" --background',
            '/f'
          ]
        : ['delete', key, '/v', name, '/f'];
    final result = await Process.run('reg.exe', args);
    if (result.exitCode != 0) {
      if (!enabled) {
        final check = await Process.run('reg.exe', ['query', key, '/v', name]);
        if (check.exitCode != 0) return;
      }
      throw StateError('Startup configuration failed: ${result.stderr}');
    }
  }
}
