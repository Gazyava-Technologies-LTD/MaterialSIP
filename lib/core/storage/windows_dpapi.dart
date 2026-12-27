import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

final class _DataBlob extends Struct {
  @Uint32()
  external int cbData;

  external Pointer<Uint8> pbData;
}

typedef _CryptProtectDataNative = Int32 Function(
  Pointer<_DataBlob> pDataIn,
  Pointer<Utf16> szDataDescr,
  Pointer<_DataBlob> pOptionalEntropy,
  Pointer<Void> pvReserved,
  Pointer<Void> pPromptStruct,
  Uint32 dwFlags,
  Pointer<_DataBlob> pDataOut,
);

typedef _CryptProtectDataDart = int Function(
  Pointer<_DataBlob> pDataIn,
  Pointer<Utf16> szDataDescr,
  Pointer<_DataBlob> pOptionalEntropy,
  Pointer<Void> pvReserved,
  Pointer<Void> pPromptStruct,
  int dwFlags,
  Pointer<_DataBlob> pDataOut,
);

typedef _CryptUnprotectDataNative = Int32 Function(
  Pointer<_DataBlob> pDataIn,
  Pointer<Pointer<Utf16>> ppszDataDescr,
  Pointer<_DataBlob> pOptionalEntropy,
  Pointer<Void> pvReserved,
  Pointer<Void> pPromptStruct,
  Uint32 dwFlags,
  Pointer<_DataBlob> pDataOut,
);

typedef _CryptUnprotectDataDart = int Function(
  Pointer<_DataBlob> pDataIn,
  Pointer<Pointer<Utf16>> ppszDataDescr,
  Pointer<_DataBlob> pOptionalEntropy,
  Pointer<Void> pvReserved,
  Pointer<Void> pPromptStruct,
  int dwFlags,
  Pointer<_DataBlob> pDataOut,
);

typedef _LocalFreeNative = Pointer<Void> Function(Pointer<Void> hMem);
typedef _LocalFreeDart = Pointer<Void> Function(Pointer<Void> hMem);

const int _cryptProtectUiForbidden = 0x1;

/// Encrypts and decrypts local SIP account passwords with Windows DPAPI,
/// scoped to the current Windows user profile.
class WindowsDpapiCipher {
  static const String _prefix = 'dpapi:';

  static _CryptProtectDataDart? _protect;
  static _CryptUnprotectDataDart? _unprotect;
  static _LocalFreeDart? _localFree;
  static bool _initialized = false;

  static bool _ensureLoaded() {
    if (!Platform.isWindows) {
      return false;
    }
    if (_initialized) {
      return _protect != null && _unprotect != null && _localFree != null;
    }
    _initialized = true;
    try {
      final crypt32 = DynamicLibrary.open('crypt32.dll');
      final kernel32 = DynamicLibrary.open('kernel32.dll');
      _protect = crypt32.lookupFunction<_CryptProtectDataNative, _CryptProtectDataDart>(
        'CryptProtectData',
      );
      _unprotect = crypt32.lookupFunction<_CryptUnprotectDataNative, _CryptUnprotectDataDart>(
        'CryptUnprotectData',
      );
      _localFree = kernel32.lookupFunction<_LocalFreeNative, _LocalFreeDart>(
        'LocalFree',
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Encrypts [plaintext] using Windows DPAPI. Returns empty string for empty input.
  static String protect(String plaintext) {
    if (plaintext.isEmpty) {
      return '';
    }
    if (!_ensureLoaded()) {
      return plaintext;
    }

    final inputBytes = Uint8List.fromList(utf8.encode(plaintext));
    final inputBuf = calloc<Uint8>(inputBytes.length);
    inputBuf.asTypedList(inputBytes.length).setAll(0, inputBytes);

    final inBlob = calloc<_DataBlob>();
    inBlob.ref
      ..cbData = inputBytes.length
      ..pbData = inputBuf;

    final outBlob = calloc<_DataBlob>();
    final descr = 'MaterialSIP'.toNativeUtf16();

    try {
      final ok = _protect!(
        inBlob,
        descr,
        nullptr,
        nullptr,
        nullptr,
        _cryptProtectUiForbidden,
        outBlob,
      );
      if (ok == 0 || outBlob.ref.pbData == nullptr) {
        return plaintext;
      }
      final encrypted = Uint8List.fromList(
        outBlob.ref.pbData.asTypedList(outBlob.ref.cbData),
      );
      _localFree!(outBlob.ref.pbData.cast<Void>());
      return '$_prefix${base64Encode(encrypted)}';
    } finally {
      calloc.free(inputBuf);
      calloc.free(inBlob);
      calloc.free(outBlob);
      calloc.free(descr);
    }
  }

  /// Decrypts a DPAPI-protected string. Passes through legacy/unprefixed text safely.
  static String unprotect(String stored) {
    if (stored.isEmpty || !stored.startsWith(_prefix)) {
      return stored;
    }
    if (!_ensureLoaded()) {
      return '';
    }

    Uint8List cipherBytes;
    try {
      cipherBytes = base64Decode(stored.substring(_prefix.length));
    } catch (_) {
      return '';
    }

    final inputBuf = calloc<Uint8>(cipherBytes.length);
    inputBuf.asTypedList(cipherBytes.length).setAll(0, cipherBytes);

    final inBlob = calloc<_DataBlob>();
    inBlob.ref
      ..cbData = cipherBytes.length
      ..pbData = inputBuf;

    final outBlob = calloc<_DataBlob>();
    final descrOut = calloc<Pointer<Utf16>>();

    try {
      final ok = _unprotect!(
        inBlob,
        descrOut,
        nullptr,
        nullptr,
        nullptr,
        _cryptProtectUiForbidden,
        outBlob,
      );
      if (descrOut.value != nullptr) {
        _localFree!(descrOut.value.cast<Void>());
      }
      if (ok == 0 || outBlob.ref.pbData == nullptr) {
        return '';
      }
      final plainBytes = Uint8List.fromList(
        outBlob.ref.pbData.asTypedList(outBlob.ref.cbData),
      );
      _localFree!(outBlob.ref.pbData.cast<Void>());
      return utf8.decode(plainBytes);
    } finally {
      calloc.free(inputBuf);
      calloc.free(inBlob);
      calloc.free(outBlob);
      calloc.free(descrOut);
    }
  }
}
