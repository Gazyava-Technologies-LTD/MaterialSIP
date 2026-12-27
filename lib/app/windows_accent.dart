import 'dart:ffi';
import 'dart:io';
import 'dart:ui';

import 'package:ffi/ffi.dart';

const int _hkeyCurrentUser = 0x80000001;
const int _rrfRtRegDword = 0x00000010;
const int _errorSuccess = 0;

typedef _RegGetValueWNative = Int32 Function(
  IntPtr hkey,
  Pointer<Utf16> lpSubKey,
  Pointer<Utf16> lpValue,
  Uint32 dwFlags,
  Pointer<Uint32> pdwType,
  Pointer<Void> pvData,
  Pointer<Uint32> pcbData,
);

typedef _RegGetValueWDart = int Function(
  int hkey,
  Pointer<Utf16> lpSubKey,
  Pointer<Utf16> lpValue,
  int dwFlags,
  Pointer<Uint32> pdwType,
  Pointer<Void> pvData,
  Pointer<Uint32> pcbData,
);

/// Reads the current Windows DWM accent color for Material You dynamic theming.
class WindowsAccentColor {
  static const Color fallbackSeed = Color(0xFF1A73E8);

  /// Converts Windows DWM `AccentColor` DWORD (`0xAABBGGRR`) into an opaque [Color].
  static Color fromAbgrDword(int dword) {
    final r = dword & 0xFF;
    final g = (dword >> 8) & 0xFF;
    final b = (dword >> 16) & 0xFF;
    return Color.fromARGB(0xFF, r, g, b);
  }

  /// Converts Windows DWM `ColorizationColor` DWORD (`0xAARRGGBB`) into an opaque [Color].
  static Color fromArgbDword(int dword) {
    final r = (dword >> 16) & 0xFF;
    final g = (dword >> 8) & 0xFF;
    final b = dword & 0xFF;
    return Color.fromARGB(0xFF, r, g, b);
  }

  /// Reads the active Windows accent color from `HKCU\Software\Microsoft\Windows\DWM`.
  /// Returns `null` if unavailable or on non-Windows platforms.
  static Color? readSystemAccent() {
    if (!Platform.isWindows) {
      return null;
    }

    try {
      final advapi32 = DynamicLibrary.open('advapi32.dll');
      final regGetValueW = advapi32.lookupFunction<_RegGetValueWNative, _RegGetValueWDart>(
        'RegGetValueW',
      );

      final accentDword = _readDword(
        regGetValueW,
        r'Software\Microsoft\Windows\DWM',
        'AccentColor',
      );
      if (accentDword != null) {
        return fromAbgrDword(accentDword);
      }

      final colorizationDword = _readDword(
        regGetValueW,
        r'Software\Microsoft\Windows\DWM',
        'ColorizationColor',
      );
      if (colorizationDword != null) {
        return fromArgbDword(colorizationDword);
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  static int? _readDword(
    _RegGetValueWDart regGetValueW,
    String subKey,
    String valueName,
  ) {
    final subKeyPtr = subKey.toNativeUtf16();
    final valuePtr = valueName.toNativeUtf16();
    final dataPtr = calloc<Uint32>();
    final sizePtr = calloc<Uint32>()..value = sizeOf<Uint32>();

    try {
      final status = regGetValueW(
        _hkeyCurrentUser,
        subKeyPtr,
        valuePtr,
        _rrfRtRegDword,
        nullptr,
        dataPtr.cast<Void>(),
        sizePtr,
      );
      if (status == _errorSuccess) {
        return dataPtr.value;
      }
      return null;
    } finally {
      calloc.free(subKeyPtr);
      calloc.free(valuePtr);
      calloc.free(dataPtr);
      calloc.free(sizePtr);
    }
  }
}
