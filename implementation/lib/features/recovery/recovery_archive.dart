part of 'recovery_engine.dart';

/// The candidate worker uses one evaluator per operation. Explicit backend
/// selection makes test vectors independent of global crypto registrations.
const _argon2id = DartArgon2id(
  parallelism: 4,
  memory: 65536,
  iterations: 3,
  hashLength: 32,
  maxIsolates: 1,
);

/// Fixed header followed by exactly the declared ciphertext and full tag.
/// Offsets are magic [0,4), framing 4, suite 5, salt [6,22), nonce [22,34),
/// then unsigned big-endian ciphertext length [34,38).
const _headerBytes = 38;

/// Bytes in the full AES-GCM authentication tag.
const _tagBytes = 16;

/// Four ASCII bytes identifying the portable envelope.
const _magic = [0x5a, 0x4d, 0x4e, 0x42];

/// Version 0x81 identifies the evaluation framing. A frozen production format
/// requires a separate identifier and interoperability decision.
const _framing = 0x81;

/// AES-256-GCM and the fixed Argon2id parameters of this evaluation frame.
const _suite = 1;

/// Validates the exact UTF-16 input before encoding. Dart's UTF-8 encoder would
/// otherwise replace unpaired surrogates, making distinct passwords equivalent.
void _checkUnicode(String text) {
  final units = text.codeUnits;
  for (var i = 0; i < units.length; i++) {
    final unit = units[i];
    if (unit >= 0xd800 && unit <= 0xdbff) {
      if (++i == units.length || units[i] < 0xdc00 || units[i] > 0xdfff) {
        throw const _Rejected(RecoveryStatus.invalidBackup);
      }
    } else if (unit >= 0xdc00 && unit <= 0xdfff) {
      throw const _Rejected(RecoveryStatus.invalidBackup);
    }
  }
}

/// Encodes the password without transforming any valid code point.
Uint8List _passwordBytes(String password) {
  if (password.length > RecoveryLimits.passwordBytes) {
    throw const _Rejected(RecoveryStatus.limitExceeded);
  }
  _checkUnicode(password);
  final bytes = utf8.encode(password);
  if (bytes.length > RecoveryLimits.passwordBytes) {
    throw const _Rejected(RecoveryStatus.limitExceeded);
  }
  if (bytes.isEmpty) throw const _Rejected(RecoveryStatus.invalidBackup);
  return bytes;
}

/// Checks untrusted framing before invoking memory-hard key derivation.
int _checkHeader(Uint8List bytes) {
  if (bytes.length > RecoveryLimits.archiveBytes) {
    throw const _Rejected(RecoveryStatus.limitExceeded);
  }
  if (bytes.length < _headerBytes + _tagBytes ||
      !_sameBytes(Uint8List.sublistView(bytes, 0, 4), _magic)) {
    throw const _Rejected(RecoveryStatus.invalidBackup);
  }
  if (bytes[4] != _framing || bytes[5] != _suite) {
    throw const _Rejected(RecoveryStatus.incompatibleBackup);
  }
  final size = ByteData.sublistView(bytes).getUint32(34);
  if (size > RecoveryLimits.payloadBytes) {
    throw const _Rejected(RecoveryStatus.limitExceeded);
  }
  if (size == 0 || bytes.length != _headerBytes + size + _tagBytes) {
    throw const _Rejected(RecoveryStatus.invalidBackup);
  }
  return size;
}

/// Derives a per-archive key using the library's Argon2id state. The owned
/// output is wrapped with overwrite-on-destroy and the worker releases its
/// Argon2 memory. Managed runtime and library copies cannot be guaranteed erased.
Future<SecretKey> _derive(String password, Uint8List header) async {
  final bytes = _passwordBytes(password);
  final state = _argon2id.newState();
  try {
    final key = await state.deriveKeyBytes(
      password: bytes,
      nonce: Uint8List.sublistView(header, 6, 22),
    );
    return SecretKeyData(key, overwriteWhenDestroyed: true);
  } finally {
    bytes.fillRange(0, bytes.length, 0);
    state.tryReleaseMemory();
  }
}

/// Encrypts a validated payload with fresh salt/nonce and exact header AAD.
Future<Uint8List> _seal(_Dataset snapshot, String password) async {
  final body = _encodeDataset(snapshot);
  final header = Uint8List(_headerBytes);
  final random = Random.secure();
  header.setAll(0, _magic);
  header[4] = _framing;
  header[5] = _suite;
  for (var i = 6; i < 34; i++) {
    header[i] = random.nextInt(256);
  }
  ByteData.sublistView(header).setUint32(34, body.length);
  SecretKey? key;
  try {
    key = await _derive(password, header);
    final box = await DartAesGcm.with256bits().encrypt(
      body,
      secretKey: key,
      nonce: Uint8List.sublistView(header, 22, 34),
      aad: header,
    );
    final output = BytesBuilder(copy: false)
      ..add(header)
      ..add(box.cipherText)
      ..add(box.mac.bytes);
    return output.takeBytes();
  } finally {
    key?.destroy();
    body.fillRange(0, body.length, 0);
  }
}

/// Authenticates before parsing. Wrong passwords and modified authenticated
/// bytes share the same outcome. Only the worker sees decrypted serialized data.
Future<_Dataset> _unlock(Uint8List bytes, String password) async {
  final size = _checkHeader(bytes);
  final header = Uint8List.sublistView(bytes, 0, _headerBytes);
  final key = await _derive(password, header);
  final end = _headerBytes + size;
  List<int>? clear;
  try {
    clear = await DartAesGcm.with256bits().decrypt(
      SecretBox(
        Uint8List.sublistView(bytes, _headerBytes, end),
        nonce: Uint8List.sublistView(header, 22, 34),
        mac: Mac(Uint8List.sublistView(bytes, end)),
      ),
      secretKey: key,
      aad: header,
    );
    return _decodeDataset(clear);
  } on SecretBoxAuthenticationError {
    throw const _Rejected(RecoveryStatus.authenticationFailed);
  } finally {
    key.destroy();
    clear?.fillRange(0, clear.length, 0);
  }
}

/// Compares public/encrypted byte sequences for framing and exact readback.
bool _sameBytes(List<int> first, List<int> second) {
  if (first.length != second.length) return false;
  for (var i = 0; i < first.length; i++) {
    if (first[i] != second[i]) return false;
  }
  return true;
}

/// Positional v2 schema appends the deadline section. Lists eliminate duplicate
/// object keys. Legacy encoding is used only to verify authenticated v1/v2
/// payload bytes. v5 adds subtask archives and v6 adds effort revisions.
Uint8List _encodeDataset(_Dataset data, {int? version}) {
  // Keep the older representation available when its fields cover the data.
  if (version == null) {
    final last = data.rows.lastIndexWhere((rows) => rows.isNotEmpty);
    version = last >= _archiveSectionCount
        ? 6
        : last >= _workSectionCount
        ? 5
        : last >= _clockSectionCount
        ? 4
        : 3;
  }
  final count = _sectionCount(version);
  final bytes = utf8.encode(
    jsonEncode([
      version,
      data.capturedAt,
      data.selection,
      [
        for (var i = 0; i < count; i++)
          [_sections[i].name, data.rows[i].length, data.rows[i]],
      ],
    ]),
  );
  if (bytes.length > RecoveryLimits.payloadBytes) {
    throw const _Rejected(RecoveryStatus.limitExceeded);
  }
  return bytes;
}

/// Rejects object fields, excessive nesting and excessive token counts before
/// the JSON decoder allocates a graph. Strings may contain escaped delimiters.
void _boundJson(List<int> bytes) {
  var inString = false;
  var escaped = false;
  var depth = 0;
  var tokens = 0;
  for (final byte in bytes) {
    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (byte == 92) {
        escaped = true;
      } else if (byte == 34) {
        inString = false;
      }
    } else if (byte == 34) {
      inString = true;
    } else if (byte == 91) {
      if (++depth > 5) throw const _Rejected(RecoveryStatus.invalidBackup);
    } else if (byte == 93) {
      if (--depth < 0) throw const _Rejected(RecoveryStatus.invalidBackup);
    } else if (byte == 123 || byte == 125) {
      throw const _Rejected(RecoveryStatus.invalidBackup);
    } else if (byte == 44 && ++tokens > RecoveryLimits.rows * 23 + 100) {
      throw const _Rejected(RecoveryStatus.limitExceeded);
    }
  }
  if (depth != 0 || inString) {
    throw const _Rejected(RecoveryStatus.invalidBackup);
  }
}

/// Version 3 ends after the timer-clock evidence section.
const _clockSectionCount = 24;

/// Version 4 ends after historical time attribution.
const _workSectionCount = 27;

/// Version 5 ends after subtask archives.
const _archiveSectionCount = 28;

/// Returns the exact positional section count of an authenticated logical version.
int _sectionCount(int version) => switch (version) {
  1 => _legacySectionCount,
  2 => _deadlineSectionCount,
  3 => _clockSectionCount,
  4 => _workSectionCount,
  5 => _archiveSectionCount,
  6 => _sections.length,
  _ => throw const _Rejected(RecoveryStatus.incompatibleBackup),
};

/// Decodes the authenticated payload, requires canonical byte-for-byte encoding,
/// and copies all validated scalar values into privately owned immutable rows.
_Dataset _decodeDataset(List<int> bytes) {
  _boundJson(bytes);
  try {
    final body = jsonDecode(utf8.decode(bytes)) as List<Object?>;
    if (body.length != 4 || body[0] is! int) {
      throw const _Rejected(RecoveryStatus.invalidBackup);
    }
    final version = body[0] as int;
    final count = _sectionCount(version);
    final stamp = body[1] as int;
    final selection = body[2] as String?;
    final rawSections = body[3] as List<Object?>;
    if (!_validTimestamp(stamp) || rawSections.length != count) {
      throw const _Rejected(RecoveryStatus.invalidBackup);
    }
    final budget = _CaptureBudget();
    final rows = <List<_Row>>[];
    for (var i = 0; i < count; i++) {
      final section = rawSections[i] as List<Object?>;
      final fields = section[2] as List<Object?>;
      if (section.length != 3 ||
          section[0] != _sections[i].name ||
          section[1] is! int ||
          section[1] != fields.length) {
        throw const _Rejected(RecoveryStatus.invalidBackup);
      }
      rows.add(
        List.unmodifiable([
          for (final row in fields)
            _sections[i].check(row as List<Object?>, budget),
        ]),
      );
    }
    while (rows.length < _sections.length) {
      rows.add(const <_Row>[]);
    }
    final data = _Dataset(stamp, selection, List.unmodifiable(rows));
    final canonical = _encodeDataset(data, version: version);
    try {
      if (!_sameBytes(canonical, bytes)) {
        throw const _Rejected(RecoveryStatus.invalidBackup);
      }
    } finally {
      canonical.fillRange(0, canonical.length, 0);
    }
    return data;
  } on _Rejected {
    rethrow;
  } catch (_) {
    throw const _Rejected(RecoveryStatus.invalidBackup);
  }
}
