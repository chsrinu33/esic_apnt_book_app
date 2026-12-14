import 'dart:convert';
import 'dart:typed_data';

/// Pure-Dart FIPS 46-3 DES-CBC + PKCS7 implementation matching
/// `ask_appointment_app`'s `EncryptUtil` (`dart_des`).
class AadhaarEncryptUtil {
  static const String defaultKey = 'Es!cA@dr';
  static const List<int> defaultIv = <int>[1, 2, 3, 4, 5, 6, 7, 8];

  static String encrypt(
    String plainText, {
    String key = defaultKey,
    List<int> iv = defaultIv,
  }) {
    final keyBytes = utf8.encode(key);
    final plainBytes = utf8.encode(plainText);
    final padded = _pkcs7Pad(plainBytes, 8);
    final subkeys = _generateSubkeys(keyBytes);

    final out = Uint8List(padded.length);
    var prevBlock = Uint8List.fromList(iv);

    for (var offset = 0; offset < padded.length; offset += 8) {
      final block = Uint8List(8);
      for (var i = 0; i < 8; i++) {
        block[i] = padded[offset + i] ^ prevBlock[i];
      }
      final encryptedBlock = _desBlock(block, subkeys, encrypt: true);
      out.setRange(offset, offset + 8, encryptedBlock);
      prevBlock = encryptedBlock;
    }

    return base64.encode(out);
  }

  static String decrypt(
    String base64CipherText, {
    String key = defaultKey,
    List<int> iv = defaultIv,
  }) {
    final keyBytes = utf8.encode(key);
    final cipherBytes = base64.decode(base64CipherText.trim());
    if (cipherBytes.isEmpty || cipherBytes.length % 8 != 0) {
      throw const FormatException('Invalid DES ciphertext length');
    }

    final subkeys = _generateSubkeys(keyBytes);
    final out = Uint8List(cipherBytes.length);
    var prevBlock = Uint8List.fromList(iv);

    for (var offset = 0; offset < cipherBytes.length; offset += 8) {
      final cipherBlock = Uint8List.sublistView(cipherBytes, offset, offset + 8);
      final decryptedBlock = _desBlock(cipherBlock, subkeys, encrypt: false);
      for (var i = 0; i < 8; i++) {
        out[offset + i] = decryptedBlock[i] ^ prevBlock[i];
      }
      prevBlock = cipherBlock;
    }

    final unpadded = _pkcs7Unpad(out, 8);
    return utf8.decode(unpadded);
  }

  static Uint8List _pkcs7Pad(List<int> data, int blockSize) {
    final padLen = blockSize - (data.length % blockSize);
    final result = Uint8List(data.length + padLen);
    result.setRange(0, data.length, data);
    for (var i = data.length; i < result.length; i++) {
      result[i] = padLen;
    }
    return result;
  }

  static Uint8List _pkcs7Unpad(Uint8List data, int blockSize) {
    if (data.isEmpty) {
      throw const FormatException('Empty decrypted data');
    }
    final padLen = data.last;
    if (padLen < 1 || padLen > blockSize || padLen > data.length) {
      throw const FormatException('Invalid PKCS7 padding');
    }
    for (var i = data.length - padLen; i < data.length; i++) {
      if (data[i] != padLen) {
        throw const FormatException('Corrupted PKCS7 padding');
      }
    }
    return Uint8List.sublistView(data, 0, data.length - padLen);
  }

  static List<int> _bytesToBits(List<int> bytes) {
    final bits = List<int>.filled(bytes.length * 8, 0);
    for (var i = 0; i < bytes.length; i++) {
      final b = bytes[i];
      for (var bit = 0; bit < 8; bit++) {
        bits[i * 8 + bit] = (b >> (7 - bit)) & 1;
      }
    }
    return bits;
  }

  static Uint8List _bitsToBytes(List<int> bits) {
    final bytes = Uint8List(bits.length ~/ 8);
    for (var i = 0; i < bytes.length; i++) {
      var val = 0;
      for (var bit = 0; bit < 8; bit++) {
        val = (val << 1) | bits[i * 8 + bit];
      }
      bytes[i] = val;
    }
    return bytes;
  }

  static List<int> _permute(List<int> input, List<int> table) {
    final out = List<int>.filled(table.length, 0);
    for (var i = 0; i < table.length; i++) {
      out[i] = input[table[i] - 1];
    }
    return out;
  }

  static List<int> _leftRotate(List<int> bits, int shifts) {
    final n = bits.length;
    final out = List<int>.filled(n, 0);
    for (var i = 0; i < n; i++) {
      out[i] = bits[(i + shifts) % n];
    }
    return out;
  }

  static List<List<int>> _generateSubkeys(List<int> keyBytes) {
    final normalizedKey = List<int>.filled(8, 0);
    for (var i = 0; i < 8 && i < keyBytes.length; i++) {
      normalizedKey[i] = keyBytes[i];
    }
    final keyBits = _bytesToBits(normalizedKey);
    final pc1Bits = _permute(keyBits, _pc1);
    var c = pc1Bits.sublist(0, 28);
    var d = pc1Bits.sublist(28, 56);

    final subkeys = <List<int>>[];
    for (var round = 0; round < 16; round++) {
      c = _leftRotate(c, _shifts[round]);
      d = _leftRotate(d, _shifts[round]);
      final cd = <int>[...c, ...d];
      subkeys.add(_permute(cd, _pc2));
    }
    return subkeys;
  }

  static Uint8List _desBlock(
    Uint8List block,
    List<List<int>> subkeys, {
    required bool encrypt,
  }) {
    final bits = _permute(_bytesToBits(block), _ip);
    var left = bits.sublist(0, 32);
    var right = bits.sublist(32, 64);

    for (var i = 0; i < 16; i++) {
      final subkey = encrypt ? subkeys[i] : subkeys[15 - i];
      final fOut = _feistel(right, subkey);
      final nextRight = List<int>.filled(32, 0);
      for (var j = 0; j < 32; j++) {
        nextRight[j] = left[j] ^ fOut[j];
      }
      left = right;
      right = nextRight;
    }

    final combined = <int>[...right, ...left];
    final finalBits = _permute(combined, _ipInv);
    return _bitsToBytes(finalBits);
  }

  static List<int> _feistel(List<int> right, List<int> subkey) {
    final expanded = _permute(right, _e);
    final xored = List<int>.filled(48, 0);
    for (var i = 0; i < 48; i++) {
      xored[i] = expanded[i] ^ subkey[i];
    }

    final sOut = List<int>.filled(32, 0);
    for (var box = 0; box < 8; box++) {
      final base = box * 6;
      final row = (xored[base] << 1) | xored[base + 5];
      final col =
          (xored[base + 1] << 3) |
          (xored[base + 2] << 2) |
          (xored[base + 3] << 1) |
          xored[base + 4];
      final val = _sBoxes[box][row * 16 + col];
      final outBase = box * 4;
      sOut[outBase] = (val >> 3) & 1;
      sOut[outBase + 1] = (val >> 2) & 1;
      sOut[outBase + 2] = (val >> 1) & 1;
      sOut[outBase + 3] = val & 1;
    }

    return _permute(sOut, _p);
  }

  static const List<int> _ip = [
    58, 50, 42, 34, 26, 18, 10, 2,
    60, 52, 44, 36, 28, 20, 12, 4,
    62, 54, 46, 38, 30, 22, 14, 6,
    64, 56, 48, 40, 32, 24, 16, 8,
    57, 49, 41, 33, 25, 17, 9, 1,
    59, 51, 43, 35, 27, 19, 11, 3,
    61, 53, 45, 37, 29, 21, 13, 5,
    63, 55, 47, 39, 31, 23, 15, 7,
  ];

  static const List<int> _ipInv = [
    40, 8, 48, 16, 56, 24, 64, 32,
    39, 7, 47, 15, 55, 23, 63, 31,
    38, 6, 46, 14, 54, 22, 62, 30,
    37, 5, 45, 13, 53, 21, 61, 29,
    36, 4, 44, 12, 52, 20, 60, 28,
    35, 3, 43, 11, 51, 19, 59, 27,
    34, 2, 42, 10, 50, 18, 58, 26,
    33, 1, 41, 9, 49, 17, 57, 25,
  ];

  static const List<int> _e = [
    32, 1, 2, 3, 4, 5,
    4, 5, 6, 7, 8, 9,
    8, 9, 10, 11, 12, 13,
    12, 13, 14, 15, 16, 17,
    16, 17, 18, 19, 20, 21,
    20, 21, 22, 23, 24, 25,
    24, 25, 26, 27, 28, 29,
    28, 29, 30, 31, 32, 1,
  ];

  static const List<int> _p = [
    16, 7, 20, 21, 29, 12, 28, 17,
    1, 15, 23, 26, 5, 18, 31, 10,
    2, 8, 24, 14, 32, 27, 3, 9,
    19, 13, 30, 6, 22, 11, 4, 25,
  ];

  static const List<int> _pc1 = [
    57, 49, 41, 33, 25, 17, 9,
    1, 58, 50, 42, 34, 26, 18,
    10, 2, 59, 51, 43, 35, 27,
    19, 11, 3, 60, 52, 44, 36,
    63, 55, 47, 39, 31, 23, 15,
    7, 62, 54, 46, 38, 30, 22,
    14, 6, 61, 53, 45, 37, 29,
    21, 13, 5, 28, 20, 12, 4,
  ];

  static const List<int> _pc2 = [
    14, 17, 11, 24, 1, 5,
    3, 28, 15, 6, 21, 10,
    23, 19, 12, 4, 26, 8,
    16, 7, 27, 20, 13, 2,
    41, 52, 31, 37, 47, 55,
    30, 40, 51, 45, 33, 48,
    44, 49, 39, 56, 34, 53,
    46, 42, 50, 36, 29, 32,
  ];

  static const List<int> _shifts = [
    1, 1, 2, 2, 2, 2, 2, 2,
    1, 2, 2, 2, 2, 2, 2, 1,
  ];

  static const List<List<int>> _sBoxes = [
    [
      14, 4, 13, 1, 2, 15, 11, 8, 3, 10, 6, 12, 5, 9, 0, 7,
      0, 15, 7, 4, 14, 2, 13, 1, 10, 6, 12, 11, 9, 5, 3, 8,
      4, 1, 14, 8, 13, 6, 2, 11, 15, 12, 9, 7, 3, 10, 5, 0,
      15, 12, 8, 2, 4, 9, 1, 7, 5, 11, 3, 14, 10, 0, 6, 13,
    ],
    [
      15, 1, 8, 14, 6, 11, 3, 4, 9, 7, 2, 13, 12, 0, 5, 10,
      3, 13, 4, 7, 15, 2, 8, 14, 12, 0, 1, 10, 6, 9, 11, 5,
      0, 14, 7, 11, 10, 4, 13, 1, 5, 8, 12, 6, 9, 3, 2, 15,
      13, 8, 10, 1, 3, 15, 4, 2, 11, 6, 7, 12, 0, 5, 14, 9,
    ],
    [
      10, 0, 9, 14, 6, 3, 15, 5, 1, 13, 12, 7, 11, 4, 2, 8,
      13, 7, 0, 9, 3, 4, 6, 10, 2, 8, 5, 14, 12, 11, 15, 1,
      13, 6, 4, 9, 8, 15, 3, 0, 11, 1, 2, 12, 5, 10, 14, 7,
      1, 10, 13, 0, 6, 9, 8, 7, 4, 15, 14, 3, 11, 5, 2, 12,
    ],
    [
      7, 13, 14, 3, 0, 6, 9, 10, 1, 2, 8, 5, 11, 12, 4, 15,
      13, 8, 11, 5, 6, 15, 0, 3, 4, 7, 2, 12, 1, 10, 14, 9,
      10, 6, 9, 0, 12, 11, 7, 13, 15, 1, 3, 14, 5, 2, 8, 4,
      3, 15, 0, 6, 10, 1, 13, 8, 9, 4, 5, 11, 12, 7, 2, 14,
    ],
    [
      2, 12, 4, 1, 7, 10, 11, 6, 8, 5, 3, 15, 13, 0, 14, 9,
      14, 11, 2, 12, 4, 7, 13, 1, 5, 0, 15, 10, 3, 9, 8, 6,
      4, 2, 1, 11, 10, 13, 7, 8, 15, 9, 12, 5, 6, 3, 0, 14,
      11, 8, 12, 7, 1, 14, 2, 13, 6, 15, 0, 9, 10, 4, 5, 3,
    ],
    [
      12, 1, 10, 15, 9, 2, 6, 8, 0, 13, 3, 4, 14, 7, 5, 11,
      10, 15, 4, 2, 7, 12, 9, 5, 6, 1, 13, 14, 0, 11, 3, 8,
      9, 14, 15, 5, 2, 8, 12, 3, 7, 0, 4, 10, 1, 13, 11, 6,
      4, 3, 2, 12, 9, 5, 15, 10, 11, 14, 1, 7, 6, 0, 8, 13,
    ],
    [
      4, 11, 2, 14, 15, 0, 8, 13, 3, 12, 9, 7, 5, 10, 6, 1,
      13, 0, 11, 7, 4, 9, 1, 10, 14, 3, 5, 12, 2, 15, 8, 6,
      1, 4, 11, 13, 12, 3, 7, 14, 10, 15, 6, 8, 0, 5, 9, 2,
      6, 11, 13, 8, 1, 4, 10, 7, 9, 5, 0, 15, 14, 2, 3, 12,
    ],
    [
      13, 2, 8, 4, 6, 15, 11, 1, 10, 9, 3, 14, 5, 0, 12, 7,
      1, 15, 13, 8, 10, 3, 7, 4, 12, 5, 6, 11, 0, 14, 9, 2,
      7, 11, 4, 1, 9, 12, 14, 2, 0, 6, 10, 13, 15, 3, 5, 8,
      2, 1, 14, 7, 4, 10, 8, 13, 15, 12, 9, 0, 3, 5, 6, 11,
    ],
  ];
}
