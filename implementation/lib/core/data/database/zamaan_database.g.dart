// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'zamaan_database.dart';

// ignore_for_file: type=lint
class LocalProfiles extends Table with TableInfo<LocalProfiles, LocalProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalProfiles(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY CHECK (length(id) > 0)',
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(trim(display_name)) > 0)',
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _avatarPathMeta = const VerificationMeta(
    'avatarPath',
  );
  late final GeneratedColumn<String> avatarPath = GeneratedColumn<String>(
    'avatar_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    displayName,
    email,
    avatarPath,
    createdAtMs,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalProfile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    }
    if (data.containsKey('avatar_path')) {
      context.handle(
        _avatarPathMeta,
        avatarPath.isAcceptableOrUnknown(data['avatar_path']!, _avatarPathMeta),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalProfile(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      ),
      avatarPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}avatar_path'],
      ),
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      ),
    );
  }

  @override
  LocalProfiles createAlias(String alias) {
    return LocalProfiles(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class LocalProfile extends DataClass implements Insertable<LocalProfile> {
  final String id;
  final String displayName;
  final String? email;
  final String? avatarPath;
  final int createdAtMs;
  final int? updatedAtMs;
  const LocalProfile({
    required this.id,
    required this.displayName,
    this.email,
    this.avatarPath,
    required this.createdAtMs,
    this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['display_name'] = Variable<String>(displayName);
    if (!nullToAbsent || email != null) {
      map['email'] = Variable<String>(email);
    }
    if (!nullToAbsent || avatarPath != null) {
      map['avatar_path'] = Variable<String>(avatarPath);
    }
    map['created_at_ms'] = Variable<int>(createdAtMs);
    if (!nullToAbsent || updatedAtMs != null) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs);
    }
    return map;
  }

  LocalProfilesCompanion toCompanion(bool nullToAbsent) {
    return LocalProfilesCompanion(
      id: Value(id),
      displayName: Value(displayName),
      email: email == null && nullToAbsent
          ? const Value.absent()
          : Value(email),
      avatarPath: avatarPath == null && nullToAbsent
          ? const Value.absent()
          : Value(avatarPath),
      createdAtMs: Value(createdAtMs),
      updatedAtMs: updatedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAtMs),
    );
  }

  factory LocalProfile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalProfile(
      id: serializer.fromJson<String>(json['id']),
      displayName: serializer.fromJson<String>(json['display_name']),
      email: serializer.fromJson<String?>(json['email']),
      avatarPath: serializer.fromJson<String?>(json['avatar_path']),
      createdAtMs: serializer.fromJson<int>(json['created_at_ms']),
      updatedAtMs: serializer.fromJson<int?>(json['updated_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'display_name': serializer.toJson<String>(displayName),
      'email': serializer.toJson<String?>(email),
      'avatar_path': serializer.toJson<String?>(avatarPath),
      'created_at_ms': serializer.toJson<int>(createdAtMs),
      'updated_at_ms': serializer.toJson<int?>(updatedAtMs),
    };
  }

  LocalProfile copyWith({
    String? id,
    String? displayName,
    Value<String?> email = const Value.absent(),
    Value<String?> avatarPath = const Value.absent(),
    int? createdAtMs,
    Value<int?> updatedAtMs = const Value.absent(),
  }) => LocalProfile(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    email: email.present ? email.value : this.email,
    avatarPath: avatarPath.present ? avatarPath.value : this.avatarPath,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    updatedAtMs: updatedAtMs.present ? updatedAtMs.value : this.updatedAtMs,
  );
  LocalProfile copyWithCompanion(LocalProfilesCompanion data) {
    return LocalProfile(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      email: data.email.present ? data.email.value : this.email,
      avatarPath: data.avatarPath.present
          ? data.avatarPath.value
          : this.avatarPath,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalProfile(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('email: $email, ')
          ..write('avatarPath: $avatarPath, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, displayName, email, avatarPath, createdAtMs, updatedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalProfile &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.email == this.email &&
          other.avatarPath == this.avatarPath &&
          other.createdAtMs == this.createdAtMs &&
          other.updatedAtMs == this.updatedAtMs);
}

class LocalProfilesCompanion extends UpdateCompanion<LocalProfile> {
  final Value<String> id;
  final Value<String> displayName;
  final Value<String?> email;
  final Value<String?> avatarPath;
  final Value<int> createdAtMs;
  final Value<int?> updatedAtMs;
  final Value<int> rowid;
  const LocalProfilesCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.email = const Value.absent(),
    this.avatarPath = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalProfilesCompanion.insert({
    required String id,
    required String displayName,
    this.email = const Value.absent(),
    this.avatarPath = const Value.absent(),
    required int createdAtMs,
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       displayName = Value(displayName),
       createdAtMs = Value(createdAtMs);
  static Insertable<LocalProfile> custom({
    Expression<String>? id,
    Expression<String>? displayName,
    Expression<String>? email,
    Expression<String>? avatarPath,
    Expression<int>? createdAtMs,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (email != null) 'email': email,
      if (avatarPath != null) 'avatar_path': avatarPath,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalProfilesCompanion copyWith({
    Value<String>? id,
    Value<String>? displayName,
    Value<String?>? email,
    Value<String?>? avatarPath,
    Value<int>? createdAtMs,
    Value<int?>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return LocalProfilesCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      avatarPath: avatarPath ?? this.avatarPath,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (avatarPath.present) {
      map['avatar_path'] = Variable<String>(avatarPath.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalProfilesCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('email: $email, ')
          ..write('avatarPath: $avatarPath, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalProfileSelection extends Table
    with TableInfo<LocalProfileSelection, LocalProfileSelectionData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalProfileSelection(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _singletonIdMeta = const VerificationMeta(
    'singletonId',
  );
  late final GeneratedColumn<int> singletonId = GeneratedColumn<int>(
    'singleton_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints:
        'NOT NULL PRIMARY KEY DEFAULT 1 CHECK (singleton_id = 1)',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _profileIdMeta = const VerificationMeta(
    'profileId',
  );
  late final GeneratedColumn<String> profileId = GeneratedColumn<String>(
    'profile_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_profiles(id)ON DELETE RESTRICT',
  );
  @override
  List<GeneratedColumn> get $columns => [singletonId, profileId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_profile_selection';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalProfileSelectionData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('singleton_id')) {
      context.handle(
        _singletonIdMeta,
        singletonId.isAcceptableOrUnknown(
          data['singleton_id']!,
          _singletonIdMeta,
        ),
      );
    }
    if (data.containsKey('profile_id')) {
      context.handle(
        _profileIdMeta,
        profileId.isAcceptableOrUnknown(data['profile_id']!, _profileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_profileIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {singletonId};
  @override
  LocalProfileSelectionData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalProfileSelectionData(
      singletonId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}singleton_id'],
      )!,
      profileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}profile_id'],
      )!,
    );
  }

  @override
  LocalProfileSelection createAlias(String alias) {
    return LocalProfileSelection(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class LocalProfileSelectionData extends DataClass
    implements Insertable<LocalProfileSelectionData> {
  final int singletonId;
  final String profileId;
  const LocalProfileSelectionData({
    required this.singletonId,
    required this.profileId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['singleton_id'] = Variable<int>(singletonId);
    map['profile_id'] = Variable<String>(profileId);
    return map;
  }

  LocalProfileSelectionCompanion toCompanion(bool nullToAbsent) {
    return LocalProfileSelectionCompanion(
      singletonId: Value(singletonId),
      profileId: Value(profileId),
    );
  }

  factory LocalProfileSelectionData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalProfileSelectionData(
      singletonId: serializer.fromJson<int>(json['singleton_id']),
      profileId: serializer.fromJson<String>(json['profile_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'singleton_id': serializer.toJson<int>(singletonId),
      'profile_id': serializer.toJson<String>(profileId),
    };
  }

  LocalProfileSelectionData copyWith({int? singletonId, String? profileId}) =>
      LocalProfileSelectionData(
        singletonId: singletonId ?? this.singletonId,
        profileId: profileId ?? this.profileId,
      );
  LocalProfileSelectionData copyWithCompanion(
    LocalProfileSelectionCompanion data,
  ) {
    return LocalProfileSelectionData(
      singletonId: data.singletonId.present
          ? data.singletonId.value
          : this.singletonId,
      profileId: data.profileId.present ? data.profileId.value : this.profileId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalProfileSelectionData(')
          ..write('singletonId: $singletonId, ')
          ..write('profileId: $profileId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(singletonId, profileId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalProfileSelectionData &&
          other.singletonId == this.singletonId &&
          other.profileId == this.profileId);
}

class LocalProfileSelectionCompanion
    extends UpdateCompanion<LocalProfileSelectionData> {
  final Value<int> singletonId;
  final Value<String> profileId;
  const LocalProfileSelectionCompanion({
    this.singletonId = const Value.absent(),
    this.profileId = const Value.absent(),
  });
  LocalProfileSelectionCompanion.insert({
    this.singletonId = const Value.absent(),
    required String profileId,
  }) : profileId = Value(profileId);
  static Insertable<LocalProfileSelectionData> custom({
    Expression<int>? singletonId,
    Expression<String>? profileId,
  }) {
    return RawValuesInsertable({
      if (singletonId != null) 'singleton_id': singletonId,
      if (profileId != null) 'profile_id': profileId,
    });
  }

  LocalProfileSelectionCompanion copyWith({
    Value<int>? singletonId,
    Value<String>? profileId,
  }) {
    return LocalProfileSelectionCompanion(
      singletonId: singletonId ?? this.singletonId,
      profileId: profileId ?? this.profileId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (singletonId.present) {
      map['singleton_id'] = Variable<int>(singletonId.value);
    }
    if (profileId.present) {
      map['profile_id'] = Variable<String>(profileId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalProfileSelectionCompanion(')
          ..write('singletonId: $singletonId, ')
          ..write('profileId: $profileId')
          ..write(')'))
        .toString();
  }
}

class Projects extends Table with TableInfo<Projects, Project> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Projects(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY CHECK (length(id) > 0)',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_profiles(id)ON DELETE RESTRICT',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(trim(title)) > 0)',
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _colorCodeMeta = const VerificationMeta(
    'colorCode',
  );
  late final GeneratedColumn<int> colorCode = GeneratedColumn<int>(
    'color_code',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _iconCodeMeta = const VerificationMeta(
    'iconCode',
  );
  late final GeneratedColumn<int> iconCode = GeneratedColumn<int>(
    'icon_code',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  late final GeneratedColumn<int> archived = GeneratedColumn<int>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (archived IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    title,
    description,
    colorCode,
    iconCode,
    archived,
    sortOrder,
    createdAtMs,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'projects';
  @override
  VerificationContext validateIntegrity(
    Insertable<Project> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('color_code')) {
      context.handle(
        _colorCodeMeta,
        colorCode.isAcceptableOrUnknown(data['color_code']!, _colorCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_colorCodeMeta);
    }
    if (data.containsKey('icon_code')) {
      context.handle(
        _iconCodeMeta,
        iconCode.isAcceptableOrUnknown(data['icon_code']!, _iconCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_iconCodeMeta);
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {id, ownerId},
  ];
  @override
  Project map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Project(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      colorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color_code'],
      )!,
      iconCode: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}icon_code'],
      )!,
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}archived'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      ),
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      ),
    );
  }

  @override
  Projects createAlias(String alias) {
    return Projects(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const ['UNIQUE(id, owner_id)'];
  @override
  bool get dontWriteConstraints => true;
}

class Project extends DataClass implements Insertable<Project> {
  final String id;
  final String ownerId;
  final String title;
  final String? description;
  final int colorCode;
  final int iconCode;
  final int archived;
  final int? sortOrder;
  final int createdAtMs;
  final int? updatedAtMs;
  const Project({
    required this.id,
    required this.ownerId,
    required this.title,
    this.description,
    required this.colorCode,
    required this.iconCode,
    required this.archived,
    this.sortOrder,
    required this.createdAtMs,
    this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['color_code'] = Variable<int>(colorCode);
    map['icon_code'] = Variable<int>(iconCode);
    map['archived'] = Variable<int>(archived);
    if (!nullToAbsent || sortOrder != null) {
      map['sort_order'] = Variable<int>(sortOrder);
    }
    map['created_at_ms'] = Variable<int>(createdAtMs);
    if (!nullToAbsent || updatedAtMs != null) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs);
    }
    return map;
  }

  ProjectsCompanion toCompanion(bool nullToAbsent) {
    return ProjectsCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      title: Value(title),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      colorCode: Value(colorCode),
      iconCode: Value(iconCode),
      archived: Value(archived),
      sortOrder: sortOrder == null && nullToAbsent
          ? const Value.absent()
          : Value(sortOrder),
      createdAtMs: Value(createdAtMs),
      updatedAtMs: updatedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAtMs),
    );
  }

  factory Project.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Project(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      colorCode: serializer.fromJson<int>(json['color_code']),
      iconCode: serializer.fromJson<int>(json['icon_code']),
      archived: serializer.fromJson<int>(json['archived']),
      sortOrder: serializer.fromJson<int?>(json['sort_order']),
      createdAtMs: serializer.fromJson<int>(json['created_at_ms']),
      updatedAtMs: serializer.fromJson<int?>(json['updated_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String?>(description),
      'color_code': serializer.toJson<int>(colorCode),
      'icon_code': serializer.toJson<int>(iconCode),
      'archived': serializer.toJson<int>(archived),
      'sort_order': serializer.toJson<int?>(sortOrder),
      'created_at_ms': serializer.toJson<int>(createdAtMs),
      'updated_at_ms': serializer.toJson<int?>(updatedAtMs),
    };
  }

  Project copyWith({
    String? id,
    String? ownerId,
    String? title,
    Value<String?> description = const Value.absent(),
    int? colorCode,
    int? iconCode,
    int? archived,
    Value<int?> sortOrder = const Value.absent(),
    int? createdAtMs,
    Value<int?> updatedAtMs = const Value.absent(),
  }) => Project(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    title: title ?? this.title,
    description: description.present ? description.value : this.description,
    colorCode: colorCode ?? this.colorCode,
    iconCode: iconCode ?? this.iconCode,
    archived: archived ?? this.archived,
    sortOrder: sortOrder.present ? sortOrder.value : this.sortOrder,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    updatedAtMs: updatedAtMs.present ? updatedAtMs.value : this.updatedAtMs,
  );
  Project copyWithCompanion(ProjectsCompanion data) {
    return Project(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      colorCode: data.colorCode.present ? data.colorCode.value : this.colorCode,
      iconCode: data.iconCode.present ? data.iconCode.value : this.iconCode,
      archived: data.archived.present ? data.archived.value : this.archived,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Project(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('colorCode: $colorCode, ')
          ..write('iconCode: $iconCode, ')
          ..write('archived: $archived, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    title,
    description,
    colorCode,
    iconCode,
    archived,
    sortOrder,
    createdAtMs,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Project &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.title == this.title &&
          other.description == this.description &&
          other.colorCode == this.colorCode &&
          other.iconCode == this.iconCode &&
          other.archived == this.archived &&
          other.sortOrder == this.sortOrder &&
          other.createdAtMs == this.createdAtMs &&
          other.updatedAtMs == this.updatedAtMs);
}

class ProjectsCompanion extends UpdateCompanion<Project> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> title;
  final Value<String?> description;
  final Value<int> colorCode;
  final Value<int> iconCode;
  final Value<int> archived;
  final Value<int?> sortOrder;
  final Value<int> createdAtMs;
  final Value<int?> updatedAtMs;
  final Value<int> rowid;
  const ProjectsCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.colorCode = const Value.absent(),
    this.iconCode = const Value.absent(),
    this.archived = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProjectsCompanion.insert({
    required String id,
    required String ownerId,
    required String title,
    this.description = const Value.absent(),
    required int colorCode,
    required int iconCode,
    this.archived = const Value.absent(),
    this.sortOrder = const Value.absent(),
    required int createdAtMs,
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       title = Value(title),
       colorCode = Value(colorCode),
       iconCode = Value(iconCode),
       createdAtMs = Value(createdAtMs);
  static Insertable<Project> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? title,
    Expression<String>? description,
    Expression<int>? colorCode,
    Expression<int>? iconCode,
    Expression<int>? archived,
    Expression<int>? sortOrder,
    Expression<int>? createdAtMs,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (colorCode != null) 'color_code': colorCode,
      if (iconCode != null) 'icon_code': iconCode,
      if (archived != null) 'archived': archived,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProjectsCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? title,
    Value<String?>? description,
    Value<int>? colorCode,
    Value<int>? iconCode,
    Value<int>? archived,
    Value<int?>? sortOrder,
    Value<int>? createdAtMs,
    Value<int?>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return ProjectsCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      title: title ?? this.title,
      description: description ?? this.description,
      colorCode: colorCode ?? this.colorCode,
      iconCode: iconCode ?? this.iconCode,
      archived: archived ?? this.archived,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (colorCode.present) {
      map['color_code'] = Variable<int>(colorCode.value);
    }
    if (iconCode.present) {
      map['icon_code'] = Variable<int>(iconCode.value);
    }
    if (archived.present) {
      map['archived'] = Variable<int>(archived.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProjectsCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('colorCode: $colorCode, ')
          ..write('iconCode: $iconCode, ')
          ..write('archived: $archived, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Categories extends Table with TableInfo<Categories, Category> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Categories(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY CHECK (length(id) > 0)',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_profiles(id)ON DELETE RESTRICT',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(trim(title)) > 0)',
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _colorCodeMeta = const VerificationMeta(
    'colorCode',
  );
  late final GeneratedColumn<int> colorCode = GeneratedColumn<int>(
    'color_code',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _iconCodeMeta = const VerificationMeta(
    'iconCode',
  );
  late final GeneratedColumn<int> iconCode = GeneratedColumn<int>(
    'icon_code',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    title,
    description,
    colorCode,
    iconCode,
    sortOrder,
    createdAtMs,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<Category> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('color_code')) {
      context.handle(
        _colorCodeMeta,
        colorCode.isAcceptableOrUnknown(data['color_code']!, _colorCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_colorCodeMeta);
    }
    if (data.containsKey('icon_code')) {
      context.handle(
        _iconCodeMeta,
        iconCode.isAcceptableOrUnknown(data['icon_code']!, _iconCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_iconCodeMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {id, ownerId},
  ];
  @override
  Category map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Category(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      colorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color_code'],
      )!,
      iconCode: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}icon_code'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      ),
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      ),
    );
  }

  @override
  Categories createAlias(String alias) {
    return Categories(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const ['UNIQUE(id, owner_id)'];
  @override
  bool get dontWriteConstraints => true;
}

class Category extends DataClass implements Insertable<Category> {
  final String id;
  final String ownerId;
  final String title;
  final String? description;
  final int colorCode;
  final int iconCode;
  final int? sortOrder;
  final int createdAtMs;
  final int? updatedAtMs;
  const Category({
    required this.id,
    required this.ownerId,
    required this.title,
    this.description,
    required this.colorCode,
    required this.iconCode,
    this.sortOrder,
    required this.createdAtMs,
    this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['color_code'] = Variable<int>(colorCode);
    map['icon_code'] = Variable<int>(iconCode);
    if (!nullToAbsent || sortOrder != null) {
      map['sort_order'] = Variable<int>(sortOrder);
    }
    map['created_at_ms'] = Variable<int>(createdAtMs);
    if (!nullToAbsent || updatedAtMs != null) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs);
    }
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      title: Value(title),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      colorCode: Value(colorCode),
      iconCode: Value(iconCode),
      sortOrder: sortOrder == null && nullToAbsent
          ? const Value.absent()
          : Value(sortOrder),
      createdAtMs: Value(createdAtMs),
      updatedAtMs: updatedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAtMs),
    );
  }

  factory Category.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Category(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      colorCode: serializer.fromJson<int>(json['color_code']),
      iconCode: serializer.fromJson<int>(json['icon_code']),
      sortOrder: serializer.fromJson<int?>(json['sort_order']),
      createdAtMs: serializer.fromJson<int>(json['created_at_ms']),
      updatedAtMs: serializer.fromJson<int?>(json['updated_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String?>(description),
      'color_code': serializer.toJson<int>(colorCode),
      'icon_code': serializer.toJson<int>(iconCode),
      'sort_order': serializer.toJson<int?>(sortOrder),
      'created_at_ms': serializer.toJson<int>(createdAtMs),
      'updated_at_ms': serializer.toJson<int?>(updatedAtMs),
    };
  }

  Category copyWith({
    String? id,
    String? ownerId,
    String? title,
    Value<String?> description = const Value.absent(),
    int? colorCode,
    int? iconCode,
    Value<int?> sortOrder = const Value.absent(),
    int? createdAtMs,
    Value<int?> updatedAtMs = const Value.absent(),
  }) => Category(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    title: title ?? this.title,
    description: description.present ? description.value : this.description,
    colorCode: colorCode ?? this.colorCode,
    iconCode: iconCode ?? this.iconCode,
    sortOrder: sortOrder.present ? sortOrder.value : this.sortOrder,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    updatedAtMs: updatedAtMs.present ? updatedAtMs.value : this.updatedAtMs,
  );
  Category copyWithCompanion(CategoriesCompanion data) {
    return Category(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      colorCode: data.colorCode.present ? data.colorCode.value : this.colorCode,
      iconCode: data.iconCode.present ? data.iconCode.value : this.iconCode,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Category(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('colorCode: $colorCode, ')
          ..write('iconCode: $iconCode, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    title,
    description,
    colorCode,
    iconCode,
    sortOrder,
    createdAtMs,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Category &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.title == this.title &&
          other.description == this.description &&
          other.colorCode == this.colorCode &&
          other.iconCode == this.iconCode &&
          other.sortOrder == this.sortOrder &&
          other.createdAtMs == this.createdAtMs &&
          other.updatedAtMs == this.updatedAtMs);
}

class CategoriesCompanion extends UpdateCompanion<Category> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> title;
  final Value<String?> description;
  final Value<int> colorCode;
  final Value<int> iconCode;
  final Value<int?> sortOrder;
  final Value<int> createdAtMs;
  final Value<int?> updatedAtMs;
  final Value<int> rowid;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.colorCode = const Value.absent(),
    this.iconCode = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesCompanion.insert({
    required String id,
    required String ownerId,
    required String title,
    this.description = const Value.absent(),
    required int colorCode,
    required int iconCode,
    this.sortOrder = const Value.absent(),
    required int createdAtMs,
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       title = Value(title),
       colorCode = Value(colorCode),
       iconCode = Value(iconCode),
       createdAtMs = Value(createdAtMs);
  static Insertable<Category> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? title,
    Expression<String>? description,
    Expression<int>? colorCode,
    Expression<int>? iconCode,
    Expression<int>? sortOrder,
    Expression<int>? createdAtMs,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (colorCode != null) 'color_code': colorCode,
      if (iconCode != null) 'icon_code': iconCode,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? title,
    Value<String?>? description,
    Value<int>? colorCode,
    Value<int>? iconCode,
    Value<int?>? sortOrder,
    Value<int>? createdAtMs,
    Value<int?>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      title: title ?? this.title,
      description: description ?? this.description,
      colorCode: colorCode ?? this.colorCode,
      iconCode: iconCode ?? this.iconCode,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (colorCode.present) {
      map['color_code'] = Variable<int>(colorCode.value);
    }
    if (iconCode.present) {
      map['icon_code'] = Variable<int>(iconCode.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('colorCode: $colorCode, ')
          ..write('iconCode: $iconCode, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Tags extends Table with TableInfo<Tags, Tag> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Tags(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY CHECK (length(id) > 0)',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_profiles(id)ON DELETE RESTRICT',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(trim(title)) > 0)',
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _colorCodeMeta = const VerificationMeta(
    'colorCode',
  );
  late final GeneratedColumn<int> colorCode = GeneratedColumn<int>(
    'color_code',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _iconCodeMeta = const VerificationMeta(
    'iconCode',
  );
  late final GeneratedColumn<int> iconCode = GeneratedColumn<int>(
    'icon_code',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    title,
    description,
    colorCode,
    iconCode,
    sortOrder,
    createdAtMs,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<Tag> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('color_code')) {
      context.handle(
        _colorCodeMeta,
        colorCode.isAcceptableOrUnknown(data['color_code']!, _colorCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_colorCodeMeta);
    }
    if (data.containsKey('icon_code')) {
      context.handle(
        _iconCodeMeta,
        iconCode.isAcceptableOrUnknown(data['icon_code']!, _iconCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_iconCodeMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {id, ownerId},
  ];
  @override
  Tag map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Tag(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      colorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color_code'],
      )!,
      iconCode: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}icon_code'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      ),
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      ),
    );
  }

  @override
  Tags createAlias(String alias) {
    return Tags(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const ['UNIQUE(id, owner_id)'];
  @override
  bool get dontWriteConstraints => true;
}

class Tag extends DataClass implements Insertable<Tag> {
  final String id;
  final String ownerId;
  final String title;
  final String? description;
  final int colorCode;
  final int iconCode;
  final int? sortOrder;
  final int createdAtMs;
  final int? updatedAtMs;
  const Tag({
    required this.id,
    required this.ownerId,
    required this.title,
    this.description,
    required this.colorCode,
    required this.iconCode,
    this.sortOrder,
    required this.createdAtMs,
    this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['color_code'] = Variable<int>(colorCode);
    map['icon_code'] = Variable<int>(iconCode);
    if (!nullToAbsent || sortOrder != null) {
      map['sort_order'] = Variable<int>(sortOrder);
    }
    map['created_at_ms'] = Variable<int>(createdAtMs);
    if (!nullToAbsent || updatedAtMs != null) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs);
    }
    return map;
  }

  TagsCompanion toCompanion(bool nullToAbsent) {
    return TagsCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      title: Value(title),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      colorCode: Value(colorCode),
      iconCode: Value(iconCode),
      sortOrder: sortOrder == null && nullToAbsent
          ? const Value.absent()
          : Value(sortOrder),
      createdAtMs: Value(createdAtMs),
      updatedAtMs: updatedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAtMs),
    );
  }

  factory Tag.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Tag(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      colorCode: serializer.fromJson<int>(json['color_code']),
      iconCode: serializer.fromJson<int>(json['icon_code']),
      sortOrder: serializer.fromJson<int?>(json['sort_order']),
      createdAtMs: serializer.fromJson<int>(json['created_at_ms']),
      updatedAtMs: serializer.fromJson<int?>(json['updated_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String?>(description),
      'color_code': serializer.toJson<int>(colorCode),
      'icon_code': serializer.toJson<int>(iconCode),
      'sort_order': serializer.toJson<int?>(sortOrder),
      'created_at_ms': serializer.toJson<int>(createdAtMs),
      'updated_at_ms': serializer.toJson<int?>(updatedAtMs),
    };
  }

  Tag copyWith({
    String? id,
    String? ownerId,
    String? title,
    Value<String?> description = const Value.absent(),
    int? colorCode,
    int? iconCode,
    Value<int?> sortOrder = const Value.absent(),
    int? createdAtMs,
    Value<int?> updatedAtMs = const Value.absent(),
  }) => Tag(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    title: title ?? this.title,
    description: description.present ? description.value : this.description,
    colorCode: colorCode ?? this.colorCode,
    iconCode: iconCode ?? this.iconCode,
    sortOrder: sortOrder.present ? sortOrder.value : this.sortOrder,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    updatedAtMs: updatedAtMs.present ? updatedAtMs.value : this.updatedAtMs,
  );
  Tag copyWithCompanion(TagsCompanion data) {
    return Tag(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      colorCode: data.colorCode.present ? data.colorCode.value : this.colorCode,
      iconCode: data.iconCode.present ? data.iconCode.value : this.iconCode,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Tag(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('colorCode: $colorCode, ')
          ..write('iconCode: $iconCode, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    title,
    description,
    colorCode,
    iconCode,
    sortOrder,
    createdAtMs,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Tag &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.title == this.title &&
          other.description == this.description &&
          other.colorCode == this.colorCode &&
          other.iconCode == this.iconCode &&
          other.sortOrder == this.sortOrder &&
          other.createdAtMs == this.createdAtMs &&
          other.updatedAtMs == this.updatedAtMs);
}

class TagsCompanion extends UpdateCompanion<Tag> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> title;
  final Value<String?> description;
  final Value<int> colorCode;
  final Value<int> iconCode;
  final Value<int?> sortOrder;
  final Value<int> createdAtMs;
  final Value<int?> updatedAtMs;
  final Value<int> rowid;
  const TagsCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.colorCode = const Value.absent(),
    this.iconCode = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TagsCompanion.insert({
    required String id,
    required String ownerId,
    required String title,
    this.description = const Value.absent(),
    required int colorCode,
    required int iconCode,
    this.sortOrder = const Value.absent(),
    required int createdAtMs,
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       title = Value(title),
       colorCode = Value(colorCode),
       iconCode = Value(iconCode),
       createdAtMs = Value(createdAtMs);
  static Insertable<Tag> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? title,
    Expression<String>? description,
    Expression<int>? colorCode,
    Expression<int>? iconCode,
    Expression<int>? sortOrder,
    Expression<int>? createdAtMs,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (colorCode != null) 'color_code': colorCode,
      if (iconCode != null) 'icon_code': iconCode,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TagsCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? title,
    Value<String?>? description,
    Value<int>? colorCode,
    Value<int>? iconCode,
    Value<int?>? sortOrder,
    Value<int>? createdAtMs,
    Value<int?>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return TagsCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      title: title ?? this.title,
      description: description ?? this.description,
      colorCode: colorCode ?? this.colorCode,
      iconCode: iconCode ?? this.iconCode,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (colorCode.present) {
      map['color_code'] = Variable<int>(colorCode.value);
    }
    if (iconCode.present) {
      map['icon_code'] = Variable<int>(iconCode.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TagsCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('colorCode: $colorCode, ')
          ..write('iconCode: $iconCode, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Tasks extends Table with TableInfo<Tasks, Task> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Tasks(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY CHECK (length(id) > 0)',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_profiles(id)ON DELETE RESTRICT',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(trim(title)) > 0)',
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _colorCodeMeta = const VerificationMeta(
    'colorCode',
  );
  late final GeneratedColumn<int> colorCode = GeneratedColumn<int>(
    'color_code',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _iconCodeMeta = const VerificationMeta(
    'iconCode',
  );
  late final GeneratedColumn<int> iconCode = GeneratedColumn<int>(
    'icon_code',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _priorityCodeMeta = const VerificationMeta(
    'priorityCode',
  );
  late final GeneratedColumn<String> priorityCode = GeneratedColumn<String>(
    'priority_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (priority_code IN (\'optional\', \'low\', \'medium\', \'high\', \'critical\'))',
  );
  static const VerificationMeta _statusCodeMeta = const VerificationMeta(
    'statusCode',
  );
  late final GeneratedColumn<String> statusCode = GeneratedColumn<String>(
    'status_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (status_code IN (\'in_progress\', \'paused\', \'done\', \'overdue\', \'done_late\', \'failed\', \'cancelled\', \'scheduled\', \'pending\'))',
  );
  static const VerificationMeta _projectIdMeta = const VerificationMeta(
    'projectId',
  );
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
    'project_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  late final GeneratedColumn<int> archived = GeneratedColumn<int>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (archived IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    title,
    description,
    colorCode,
    iconCode,
    priorityCode,
    statusCode,
    projectId,
    categoryId,
    archived,
    sortOrder,
    createdAtMs,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tasks';
  @override
  VerificationContext validateIntegrity(
    Insertable<Task> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('color_code')) {
      context.handle(
        _colorCodeMeta,
        colorCode.isAcceptableOrUnknown(data['color_code']!, _colorCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_colorCodeMeta);
    }
    if (data.containsKey('icon_code')) {
      context.handle(
        _iconCodeMeta,
        iconCode.isAcceptableOrUnknown(data['icon_code']!, _iconCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_iconCodeMeta);
    }
    if (data.containsKey('priority_code')) {
      context.handle(
        _priorityCodeMeta,
        priorityCode.isAcceptableOrUnknown(
          data['priority_code']!,
          _priorityCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_priorityCodeMeta);
    }
    if (data.containsKey('status_code')) {
      context.handle(
        _statusCodeMeta,
        statusCode.isAcceptableOrUnknown(data['status_code']!, _statusCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_statusCodeMeta);
    }
    if (data.containsKey('project_id')) {
      context.handle(
        _projectIdMeta,
        projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {id, ownerId},
  ];
  @override
  Task map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Task(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      colorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color_code'],
      )!,
      iconCode: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}icon_code'],
      )!,
      priorityCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}priority_code'],
      )!,
      statusCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status_code'],
      )!,
      projectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project_id'],
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}archived'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      ),
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      ),
    );
  }

  @override
  Tasks createAlias(String alias) {
    return Tasks(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'UNIQUE(id, owner_id)',
    'FOREIGN KEY(project_id, owner_id)REFERENCES projects(id, owner_id)ON DELETE RESTRICT',
    'FOREIGN KEY(category_id, owner_id)REFERENCES categories(id, owner_id)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class Task extends DataClass implements Insertable<Task> {
  final String id;
  final String ownerId;
  final String title;
  final String? description;
  final int colorCode;
  final int iconCode;
  final String priorityCode;
  final String statusCode;
  final String? projectId;
  final String? categoryId;
  final int archived;
  final int? sortOrder;
  final int createdAtMs;
  final int? updatedAtMs;
  const Task({
    required this.id,
    required this.ownerId,
    required this.title,
    this.description,
    required this.colorCode,
    required this.iconCode,
    required this.priorityCode,
    required this.statusCode,
    this.projectId,
    this.categoryId,
    required this.archived,
    this.sortOrder,
    required this.createdAtMs,
    this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['color_code'] = Variable<int>(colorCode);
    map['icon_code'] = Variable<int>(iconCode);
    map['priority_code'] = Variable<String>(priorityCode);
    map['status_code'] = Variable<String>(statusCode);
    if (!nullToAbsent || projectId != null) {
      map['project_id'] = Variable<String>(projectId);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['archived'] = Variable<int>(archived);
    if (!nullToAbsent || sortOrder != null) {
      map['sort_order'] = Variable<int>(sortOrder);
    }
    map['created_at_ms'] = Variable<int>(createdAtMs);
    if (!nullToAbsent || updatedAtMs != null) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs);
    }
    return map;
  }

  TasksCompanion toCompanion(bool nullToAbsent) {
    return TasksCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      title: Value(title),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      colorCode: Value(colorCode),
      iconCode: Value(iconCode),
      priorityCode: Value(priorityCode),
      statusCode: Value(statusCode),
      projectId: projectId == null && nullToAbsent
          ? const Value.absent()
          : Value(projectId),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      archived: Value(archived),
      sortOrder: sortOrder == null && nullToAbsent
          ? const Value.absent()
          : Value(sortOrder),
      createdAtMs: Value(createdAtMs),
      updatedAtMs: updatedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAtMs),
    );
  }

  factory Task.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Task(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      colorCode: serializer.fromJson<int>(json['color_code']),
      iconCode: serializer.fromJson<int>(json['icon_code']),
      priorityCode: serializer.fromJson<String>(json['priority_code']),
      statusCode: serializer.fromJson<String>(json['status_code']),
      projectId: serializer.fromJson<String?>(json['project_id']),
      categoryId: serializer.fromJson<String?>(json['category_id']),
      archived: serializer.fromJson<int>(json['archived']),
      sortOrder: serializer.fromJson<int?>(json['sort_order']),
      createdAtMs: serializer.fromJson<int>(json['created_at_ms']),
      updatedAtMs: serializer.fromJson<int?>(json['updated_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String?>(description),
      'color_code': serializer.toJson<int>(colorCode),
      'icon_code': serializer.toJson<int>(iconCode),
      'priority_code': serializer.toJson<String>(priorityCode),
      'status_code': serializer.toJson<String>(statusCode),
      'project_id': serializer.toJson<String?>(projectId),
      'category_id': serializer.toJson<String?>(categoryId),
      'archived': serializer.toJson<int>(archived),
      'sort_order': serializer.toJson<int?>(sortOrder),
      'created_at_ms': serializer.toJson<int>(createdAtMs),
      'updated_at_ms': serializer.toJson<int?>(updatedAtMs),
    };
  }

  Task copyWith({
    String? id,
    String? ownerId,
    String? title,
    Value<String?> description = const Value.absent(),
    int? colorCode,
    int? iconCode,
    String? priorityCode,
    String? statusCode,
    Value<String?> projectId = const Value.absent(),
    Value<String?> categoryId = const Value.absent(),
    int? archived,
    Value<int?> sortOrder = const Value.absent(),
    int? createdAtMs,
    Value<int?> updatedAtMs = const Value.absent(),
  }) => Task(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    title: title ?? this.title,
    description: description.present ? description.value : this.description,
    colorCode: colorCode ?? this.colorCode,
    iconCode: iconCode ?? this.iconCode,
    priorityCode: priorityCode ?? this.priorityCode,
    statusCode: statusCode ?? this.statusCode,
    projectId: projectId.present ? projectId.value : this.projectId,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    archived: archived ?? this.archived,
    sortOrder: sortOrder.present ? sortOrder.value : this.sortOrder,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    updatedAtMs: updatedAtMs.present ? updatedAtMs.value : this.updatedAtMs,
  );
  Task copyWithCompanion(TasksCompanion data) {
    return Task(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      colorCode: data.colorCode.present ? data.colorCode.value : this.colorCode,
      iconCode: data.iconCode.present ? data.iconCode.value : this.iconCode,
      priorityCode: data.priorityCode.present
          ? data.priorityCode.value
          : this.priorityCode,
      statusCode: data.statusCode.present
          ? data.statusCode.value
          : this.statusCode,
      projectId: data.projectId.present ? data.projectId.value : this.projectId,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      archived: data.archived.present ? data.archived.value : this.archived,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Task(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('colorCode: $colorCode, ')
          ..write('iconCode: $iconCode, ')
          ..write('priorityCode: $priorityCode, ')
          ..write('statusCode: $statusCode, ')
          ..write('projectId: $projectId, ')
          ..write('categoryId: $categoryId, ')
          ..write('archived: $archived, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    title,
    description,
    colorCode,
    iconCode,
    priorityCode,
    statusCode,
    projectId,
    categoryId,
    archived,
    sortOrder,
    createdAtMs,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Task &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.title == this.title &&
          other.description == this.description &&
          other.colorCode == this.colorCode &&
          other.iconCode == this.iconCode &&
          other.priorityCode == this.priorityCode &&
          other.statusCode == this.statusCode &&
          other.projectId == this.projectId &&
          other.categoryId == this.categoryId &&
          other.archived == this.archived &&
          other.sortOrder == this.sortOrder &&
          other.createdAtMs == this.createdAtMs &&
          other.updatedAtMs == this.updatedAtMs);
}

class TasksCompanion extends UpdateCompanion<Task> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> title;
  final Value<String?> description;
  final Value<int> colorCode;
  final Value<int> iconCode;
  final Value<String> priorityCode;
  final Value<String> statusCode;
  final Value<String?> projectId;
  final Value<String?> categoryId;
  final Value<int> archived;
  final Value<int?> sortOrder;
  final Value<int> createdAtMs;
  final Value<int?> updatedAtMs;
  final Value<int> rowid;
  const TasksCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.colorCode = const Value.absent(),
    this.iconCode = const Value.absent(),
    this.priorityCode = const Value.absent(),
    this.statusCode = const Value.absent(),
    this.projectId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.archived = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TasksCompanion.insert({
    required String id,
    required String ownerId,
    required String title,
    this.description = const Value.absent(),
    required int colorCode,
    required int iconCode,
    required String priorityCode,
    required String statusCode,
    this.projectId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.archived = const Value.absent(),
    this.sortOrder = const Value.absent(),
    required int createdAtMs,
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       title = Value(title),
       colorCode = Value(colorCode),
       iconCode = Value(iconCode),
       priorityCode = Value(priorityCode),
       statusCode = Value(statusCode),
       createdAtMs = Value(createdAtMs);
  static Insertable<Task> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? title,
    Expression<String>? description,
    Expression<int>? colorCode,
    Expression<int>? iconCode,
    Expression<String>? priorityCode,
    Expression<String>? statusCode,
    Expression<String>? projectId,
    Expression<String>? categoryId,
    Expression<int>? archived,
    Expression<int>? sortOrder,
    Expression<int>? createdAtMs,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (colorCode != null) 'color_code': colorCode,
      if (iconCode != null) 'icon_code': iconCode,
      if (priorityCode != null) 'priority_code': priorityCode,
      if (statusCode != null) 'status_code': statusCode,
      if (projectId != null) 'project_id': projectId,
      if (categoryId != null) 'category_id': categoryId,
      if (archived != null) 'archived': archived,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TasksCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? title,
    Value<String?>? description,
    Value<int>? colorCode,
    Value<int>? iconCode,
    Value<String>? priorityCode,
    Value<String>? statusCode,
    Value<String?>? projectId,
    Value<String?>? categoryId,
    Value<int>? archived,
    Value<int?>? sortOrder,
    Value<int>? createdAtMs,
    Value<int?>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return TasksCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      title: title ?? this.title,
      description: description ?? this.description,
      colorCode: colorCode ?? this.colorCode,
      iconCode: iconCode ?? this.iconCode,
      priorityCode: priorityCode ?? this.priorityCode,
      statusCode: statusCode ?? this.statusCode,
      projectId: projectId ?? this.projectId,
      categoryId: categoryId ?? this.categoryId,
      archived: archived ?? this.archived,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (colorCode.present) {
      map['color_code'] = Variable<int>(colorCode.value);
    }
    if (iconCode.present) {
      map['icon_code'] = Variable<int>(iconCode.value);
    }
    if (priorityCode.present) {
      map['priority_code'] = Variable<String>(priorityCode.value);
    }
    if (statusCode.present) {
      map['status_code'] = Variable<String>(statusCode.value);
    }
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (archived.present) {
      map['archived'] = Variable<int>(archived.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TasksCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('colorCode: $colorCode, ')
          ..write('iconCode: $iconCode, ')
          ..write('priorityCode: $priorityCode, ')
          ..write('statusCode: $statusCode, ')
          ..write('projectId: $projectId, ')
          ..write('categoryId: $categoryId, ')
          ..write('archived: $archived, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Subtasks extends Table with TableInfo<Subtasks, Subtask> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Subtasks(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY CHECK (length(id) > 0)',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_profiles(id)ON DELETE RESTRICT',
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(trim(title)) > 0)',
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _priorityCodeMeta = const VerificationMeta(
    'priorityCode',
  );
  late final GeneratedColumn<String> priorityCode = GeneratedColumn<String>(
    'priority_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (priority_code IN (\'optional\', \'low\', \'medium\', \'high\', \'critical\'))',
  );
  static const VerificationMeta _statusCodeMeta = const VerificationMeta(
    'statusCode',
  );
  late final GeneratedColumn<String> statusCode = GeneratedColumn<String>(
    'status_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (status_code IN (\'in_progress\', \'paused\', \'done\', \'overdue\', \'done_late\', \'failed\', \'cancelled\', \'scheduled\', \'pending\'))',
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    taskId,
    title,
    description,
    priorityCode,
    statusCode,
    sortOrder,
    createdAtMs,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'subtasks';
  @override
  VerificationContext validateIntegrity(
    Insertable<Subtask> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('priority_code')) {
      context.handle(
        _priorityCodeMeta,
        priorityCode.isAcceptableOrUnknown(
          data['priority_code']!,
          _priorityCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_priorityCodeMeta);
    }
    if (data.containsKey('status_code')) {
      context.handle(
        _statusCodeMeta,
        statusCode.isAcceptableOrUnknown(data['status_code']!, _statusCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_statusCodeMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {id, ownerId},
  ];
  @override
  Subtask map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Subtask(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      priorityCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}priority_code'],
      )!,
      statusCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status_code'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      ),
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      ),
    );
  }

  @override
  Subtasks createAlias(String alias) {
    return Subtasks(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'UNIQUE(id, owner_id)',
    'FOREIGN KEY(task_id, owner_id)REFERENCES tasks(id, owner_id)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class Subtask extends DataClass implements Insertable<Subtask> {
  final String id;
  final String ownerId;
  final String taskId;
  final String title;
  final String? description;
  final String priorityCode;
  final String statusCode;
  final int? sortOrder;
  final int createdAtMs;
  final int? updatedAtMs;
  const Subtask({
    required this.id,
    required this.ownerId,
    required this.taskId,
    required this.title,
    this.description,
    required this.priorityCode,
    required this.statusCode,
    this.sortOrder,
    required this.createdAtMs,
    this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['task_id'] = Variable<String>(taskId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['priority_code'] = Variable<String>(priorityCode);
    map['status_code'] = Variable<String>(statusCode);
    if (!nullToAbsent || sortOrder != null) {
      map['sort_order'] = Variable<int>(sortOrder);
    }
    map['created_at_ms'] = Variable<int>(createdAtMs);
    if (!nullToAbsent || updatedAtMs != null) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs);
    }
    return map;
  }

  SubtasksCompanion toCompanion(bool nullToAbsent) {
    return SubtasksCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      taskId: Value(taskId),
      title: Value(title),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      priorityCode: Value(priorityCode),
      statusCode: Value(statusCode),
      sortOrder: sortOrder == null && nullToAbsent
          ? const Value.absent()
          : Value(sortOrder),
      createdAtMs: Value(createdAtMs),
      updatedAtMs: updatedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAtMs),
    );
  }

  factory Subtask.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Subtask(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      taskId: serializer.fromJson<String>(json['task_id']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      priorityCode: serializer.fromJson<String>(json['priority_code']),
      statusCode: serializer.fromJson<String>(json['status_code']),
      sortOrder: serializer.fromJson<int?>(json['sort_order']),
      createdAtMs: serializer.fromJson<int>(json['created_at_ms']),
      updatedAtMs: serializer.fromJson<int?>(json['updated_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'task_id': serializer.toJson<String>(taskId),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String?>(description),
      'priority_code': serializer.toJson<String>(priorityCode),
      'status_code': serializer.toJson<String>(statusCode),
      'sort_order': serializer.toJson<int?>(sortOrder),
      'created_at_ms': serializer.toJson<int>(createdAtMs),
      'updated_at_ms': serializer.toJson<int?>(updatedAtMs),
    };
  }

  Subtask copyWith({
    String? id,
    String? ownerId,
    String? taskId,
    String? title,
    Value<String?> description = const Value.absent(),
    String? priorityCode,
    String? statusCode,
    Value<int?> sortOrder = const Value.absent(),
    int? createdAtMs,
    Value<int?> updatedAtMs = const Value.absent(),
  }) => Subtask(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    taskId: taskId ?? this.taskId,
    title: title ?? this.title,
    description: description.present ? description.value : this.description,
    priorityCode: priorityCode ?? this.priorityCode,
    statusCode: statusCode ?? this.statusCode,
    sortOrder: sortOrder.present ? sortOrder.value : this.sortOrder,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    updatedAtMs: updatedAtMs.present ? updatedAtMs.value : this.updatedAtMs,
  );
  Subtask copyWithCompanion(SubtasksCompanion data) {
    return Subtask(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      priorityCode: data.priorityCode.present
          ? data.priorityCode.value
          : this.priorityCode,
      statusCode: data.statusCode.present
          ? data.statusCode.value
          : this.statusCode,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Subtask(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('taskId: $taskId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('priorityCode: $priorityCode, ')
          ..write('statusCode: $statusCode, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    taskId,
    title,
    description,
    priorityCode,
    statusCode,
    sortOrder,
    createdAtMs,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Subtask &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.taskId == this.taskId &&
          other.title == this.title &&
          other.description == this.description &&
          other.priorityCode == this.priorityCode &&
          other.statusCode == this.statusCode &&
          other.sortOrder == this.sortOrder &&
          other.createdAtMs == this.createdAtMs &&
          other.updatedAtMs == this.updatedAtMs);
}

class SubtasksCompanion extends UpdateCompanion<Subtask> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> taskId;
  final Value<String> title;
  final Value<String?> description;
  final Value<String> priorityCode;
  final Value<String> statusCode;
  final Value<int?> sortOrder;
  final Value<int> createdAtMs;
  final Value<int?> updatedAtMs;
  final Value<int> rowid;
  const SubtasksCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.taskId = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.priorityCode = const Value.absent(),
    this.statusCode = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SubtasksCompanion.insert({
    required String id,
    required String ownerId,
    required String taskId,
    required String title,
    this.description = const Value.absent(),
    required String priorityCode,
    required String statusCode,
    this.sortOrder = const Value.absent(),
    required int createdAtMs,
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       taskId = Value(taskId),
       title = Value(title),
       priorityCode = Value(priorityCode),
       statusCode = Value(statusCode),
       createdAtMs = Value(createdAtMs);
  static Insertable<Subtask> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? taskId,
    Expression<String>? title,
    Expression<String>? description,
    Expression<String>? priorityCode,
    Expression<String>? statusCode,
    Expression<int>? sortOrder,
    Expression<int>? createdAtMs,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (taskId != null) 'task_id': taskId,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (priorityCode != null) 'priority_code': priorityCode,
      if (statusCode != null) 'status_code': statusCode,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SubtasksCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? taskId,
    Value<String>? title,
    Value<String?>? description,
    Value<String>? priorityCode,
    Value<String>? statusCode,
    Value<int?>? sortOrder,
    Value<int>? createdAtMs,
    Value<int?>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return SubtasksCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      taskId: taskId ?? this.taskId,
      title: title ?? this.title,
      description: description ?? this.description,
      priorityCode: priorityCode ?? this.priorityCode,
      statusCode: statusCode ?? this.statusCode,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (priorityCode.present) {
      map['priority_code'] = Variable<String>(priorityCode.value);
    }
    if (statusCode.present) {
      map['status_code'] = Variable<String>(statusCode.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SubtasksCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('taskId: $taskId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('priorityCode: $priorityCode, ')
          ..write('statusCode: $statusCode, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class SubtaskArchives extends Table
    with TableInfo<SubtaskArchives, SubtaskArchive> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  SubtaskArchives(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _subtaskIdMeta = const VerificationMeta(
    'subtaskId',
  );
  late final GeneratedColumn<String> subtaskId = GeneratedColumn<String>(
    'subtask_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [subtaskId, ownerId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'subtask_archives';
  @override
  VerificationContext validateIntegrity(
    Insertable<SubtaskArchive> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('subtask_id')) {
      context.handle(
        _subtaskIdMeta,
        subtaskId.isAcceptableOrUnknown(data['subtask_id']!, _subtaskIdMeta),
      );
    } else if (isInserting) {
      context.missing(_subtaskIdMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {subtaskId};
  @override
  SubtaskArchive map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SubtaskArchive(
      subtaskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtask_id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
    );
  }

  @override
  SubtaskArchives createAlias(String alias) {
    return SubtaskArchives(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(subtask_id, owner_id)REFERENCES subtasks(id, owner_id)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class SubtaskArchive extends DataClass implements Insertable<SubtaskArchive> {
  final String subtaskId;
  final String ownerId;
  const SubtaskArchive({required this.subtaskId, required this.ownerId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['subtask_id'] = Variable<String>(subtaskId);
    map['owner_id'] = Variable<String>(ownerId);
    return map;
  }

  SubtaskArchivesCompanion toCompanion(bool nullToAbsent) {
    return SubtaskArchivesCompanion(
      subtaskId: Value(subtaskId),
      ownerId: Value(ownerId),
    );
  }

  factory SubtaskArchive.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SubtaskArchive(
      subtaskId: serializer.fromJson<String>(json['subtask_id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'subtask_id': serializer.toJson<String>(subtaskId),
      'owner_id': serializer.toJson<String>(ownerId),
    };
  }

  SubtaskArchive copyWith({String? subtaskId, String? ownerId}) =>
      SubtaskArchive(
        subtaskId: subtaskId ?? this.subtaskId,
        ownerId: ownerId ?? this.ownerId,
      );
  SubtaskArchive copyWithCompanion(SubtaskArchivesCompanion data) {
    return SubtaskArchive(
      subtaskId: data.subtaskId.present ? data.subtaskId.value : this.subtaskId,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SubtaskArchive(')
          ..write('subtaskId: $subtaskId, ')
          ..write('ownerId: $ownerId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(subtaskId, ownerId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SubtaskArchive &&
          other.subtaskId == this.subtaskId &&
          other.ownerId == this.ownerId);
}

class SubtaskArchivesCompanion extends UpdateCompanion<SubtaskArchive> {
  final Value<String> subtaskId;
  final Value<String> ownerId;
  final Value<int> rowid;
  const SubtaskArchivesCompanion({
    this.subtaskId = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SubtaskArchivesCompanion.insert({
    required String subtaskId,
    required String ownerId,
    this.rowid = const Value.absent(),
  }) : subtaskId = Value(subtaskId),
       ownerId = Value(ownerId);
  static Insertable<SubtaskArchive> custom({
    Expression<String>? subtaskId,
    Expression<String>? ownerId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (subtaskId != null) 'subtask_id': subtaskId,
      if (ownerId != null) 'owner_id': ownerId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SubtaskArchivesCompanion copyWith({
    Value<String>? subtaskId,
    Value<String>? ownerId,
    Value<int>? rowid,
  }) {
    return SubtaskArchivesCompanion(
      subtaskId: subtaskId ?? this.subtaskId,
      ownerId: ownerId ?? this.ownerId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (subtaskId.present) {
      map['subtask_id'] = Variable<String>(subtaskId.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SubtaskArchivesCompanion(')
          ..write('subtaskId: $subtaskId, ')
          ..write('ownerId: $ownerId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class TaskTags extends Table with TableInfo<TaskTags, TaskTag> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  TaskTags(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _tagIdMeta = const VerificationMeta('tagId');
  late final GeneratedColumn<String> tagId = GeneratedColumn<String>(
    'tag_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [taskId, tagId, ownerId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'task_tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<TaskTag> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('tag_id')) {
      context.handle(
        _tagIdMeta,
        tagId.isAcceptableOrUnknown(data['tag_id']!, _tagIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tagIdMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {taskId, tagId};
  @override
  TaskTag map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TaskTag(
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      )!,
      tagId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag_id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
    );
  }

  @override
  TaskTags createAlias(String alias) {
    return TaskTags(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY(task_id, tag_id)',
    'FOREIGN KEY(task_id, owner_id)REFERENCES tasks(id, owner_id)ON DELETE RESTRICT',
    'FOREIGN KEY(tag_id, owner_id)REFERENCES tags(id, owner_id)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class TaskTag extends DataClass implements Insertable<TaskTag> {
  final String taskId;
  final String tagId;
  final String ownerId;
  const TaskTag({
    required this.taskId,
    required this.tagId,
    required this.ownerId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['task_id'] = Variable<String>(taskId);
    map['tag_id'] = Variable<String>(tagId);
    map['owner_id'] = Variable<String>(ownerId);
    return map;
  }

  TaskTagsCompanion toCompanion(bool nullToAbsent) {
    return TaskTagsCompanion(
      taskId: Value(taskId),
      tagId: Value(tagId),
      ownerId: Value(ownerId),
    );
  }

  factory TaskTag.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TaskTag(
      taskId: serializer.fromJson<String>(json['task_id']),
      tagId: serializer.fromJson<String>(json['tag_id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'task_id': serializer.toJson<String>(taskId),
      'tag_id': serializer.toJson<String>(tagId),
      'owner_id': serializer.toJson<String>(ownerId),
    };
  }

  TaskTag copyWith({String? taskId, String? tagId, String? ownerId}) => TaskTag(
    taskId: taskId ?? this.taskId,
    tagId: tagId ?? this.tagId,
    ownerId: ownerId ?? this.ownerId,
  );
  TaskTag copyWithCompanion(TaskTagsCompanion data) {
    return TaskTag(
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      tagId: data.tagId.present ? data.tagId.value : this.tagId,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TaskTag(')
          ..write('taskId: $taskId, ')
          ..write('tagId: $tagId, ')
          ..write('ownerId: $ownerId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(taskId, tagId, ownerId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TaskTag &&
          other.taskId == this.taskId &&
          other.tagId == this.tagId &&
          other.ownerId == this.ownerId);
}

class TaskTagsCompanion extends UpdateCompanion<TaskTag> {
  final Value<String> taskId;
  final Value<String> tagId;
  final Value<String> ownerId;
  final Value<int> rowid;
  const TaskTagsCompanion({
    this.taskId = const Value.absent(),
    this.tagId = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TaskTagsCompanion.insert({
    required String taskId,
    required String tagId,
    required String ownerId,
    this.rowid = const Value.absent(),
  }) : taskId = Value(taskId),
       tagId = Value(tagId),
       ownerId = Value(ownerId);
  static Insertable<TaskTag> custom({
    Expression<String>? taskId,
    Expression<String>? tagId,
    Expression<String>? ownerId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (taskId != null) 'task_id': taskId,
      if (tagId != null) 'tag_id': tagId,
      if (ownerId != null) 'owner_id': ownerId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TaskTagsCompanion copyWith({
    Value<String>? taskId,
    Value<String>? tagId,
    Value<String>? ownerId,
    Value<int>? rowid,
  }) {
    return TaskTagsCompanion(
      taskId: taskId ?? this.taskId,
      tagId: tagId ?? this.tagId,
      ownerId: ownerId ?? this.ownerId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (tagId.present) {
      map['tag_id'] = Variable<String>(tagId.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TaskTagsCompanion(')
          ..write('taskId: $taskId, ')
          ..write('tagId: $tagId, ')
          ..write('ownerId: $ownerId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class QuantityUnits extends Table with TableInfo<QuantityUnits, QuantityUnit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  QuantityUnits(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_profiles(id)ON DELETE RESTRICT',
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(trim(label)) > 0)',
  );
  static const VerificationMeta _decimalPlacesMeta = const VerificationMeta(
    'decimalPlaces',
  );
  late final GeneratedColumn<int> decimalPlaces = GeneratedColumn<int>(
    'decimal_places',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (decimal_places BETWEEN 0 AND 6)',
  );
  @override
  List<GeneratedColumn> get $columns => [id, ownerId, label, decimalPlaces];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'quantity_units';
  @override
  VerificationContext validateIntegrity(
    Insertable<QuantityUnit> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('decimal_places')) {
      context.handle(
        _decimalPlacesMeta,
        decimalPlaces.isAcceptableOrUnknown(
          data['decimal_places']!,
          _decimalPlacesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_decimalPlacesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {id, ownerId},
  ];
  @override
  QuantityUnit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QuantityUnit(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      decimalPlaces: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}decimal_places'],
      )!,
    );
  }

  @override
  QuantityUnits createAlias(String alias) {
    return QuantityUnits(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const ['UNIQUE(id, owner_id)'];
  @override
  bool get dontWriteConstraints => true;
}

class QuantityUnit extends DataClass implements Insertable<QuantityUnit> {
  final String id;
  final String ownerId;
  final String label;
  final int decimalPlaces;
  const QuantityUnit({
    required this.id,
    required this.ownerId,
    required this.label,
    required this.decimalPlaces,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['label'] = Variable<String>(label);
    map['decimal_places'] = Variable<int>(decimalPlaces);
    return map;
  }

  QuantityUnitsCompanion toCompanion(bool nullToAbsent) {
    return QuantityUnitsCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      label: Value(label),
      decimalPlaces: Value(decimalPlaces),
    );
  }

  factory QuantityUnit.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QuantityUnit(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      label: serializer.fromJson<String>(json['label']),
      decimalPlaces: serializer.fromJson<int>(json['decimal_places']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'label': serializer.toJson<String>(label),
      'decimal_places': serializer.toJson<int>(decimalPlaces),
    };
  }

  QuantityUnit copyWith({
    String? id,
    String? ownerId,
    String? label,
    int? decimalPlaces,
  }) => QuantityUnit(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    label: label ?? this.label,
    decimalPlaces: decimalPlaces ?? this.decimalPlaces,
  );
  QuantityUnit copyWithCompanion(QuantityUnitsCompanion data) {
    return QuantityUnit(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      label: data.label.present ? data.label.value : this.label,
      decimalPlaces: data.decimalPlaces.present
          ? data.decimalPlaces.value
          : this.decimalPlaces,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QuantityUnit(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('label: $label, ')
          ..write('decimalPlaces: $decimalPlaces')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, ownerId, label, decimalPlaces);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QuantityUnit &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.label == this.label &&
          other.decimalPlaces == this.decimalPlaces);
}

class QuantityUnitsCompanion extends UpdateCompanion<QuantityUnit> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> label;
  final Value<int> decimalPlaces;
  final Value<int> rowid;
  const QuantityUnitsCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.label = const Value.absent(),
    this.decimalPlaces = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  QuantityUnitsCompanion.insert({
    required String id,
    required String ownerId,
    required String label,
    required int decimalPlaces,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       label = Value(label),
       decimalPlaces = Value(decimalPlaces);
  static Insertable<QuantityUnit> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? label,
    Expression<int>? decimalPlaces,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (label != null) 'label': label,
      if (decimalPlaces != null) 'decimal_places': decimalPlaces,
      if (rowid != null) 'rowid': rowid,
    });
  }

  QuantityUnitsCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? label,
    Value<int>? decimalPlaces,
    Value<int>? rowid,
  }) {
    return QuantityUnitsCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      label: label ?? this.label,
      decimalPlaces: decimalPlaces ?? this.decimalPlaces,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (decimalPlaces.present) {
      map['decimal_places'] = Variable<int>(decimalPlaces.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('QuantityUnitsCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('label: $label, ')
          ..write('decimalPlaces: $decimalPlaces, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class TaskGoals extends Table with TableInfo<TaskGoals, TaskGoal> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  TaskGoals(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_profiles(id)ON DELETE RESTRICT',
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _subtaskIdMeta = const VerificationMeta(
    'subtaskId',
  );
  late final GeneratedColumn<String> subtaskId = GeneratedColumn<String>(
    'subtask_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (kind IN (\'duration\', \'quantity\'))',
  );
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL CHECK (scope IN (\'cumulative\', \'occurrence\'))',
  );
  static const VerificationMeta _currentRevisionMeta = const VerificationMeta(
    'currentRevision',
  );
  late final GeneratedColumn<int> currentRevision = GeneratedColumn<int>(
    'current_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (current_revision > 0)',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    taskId,
    subtaskId,
    kind,
    scope,
    currentRevision,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'task_goals';
  @override
  VerificationContext validateIntegrity(
    Insertable<TaskGoal> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    }
    if (data.containsKey('subtask_id')) {
      context.handle(
        _subtaskIdMeta,
        subtaskId.isAcceptableOrUnknown(data['subtask_id']!, _subtaskIdMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('current_revision')) {
      context.handle(
        _currentRevisionMeta,
        currentRevision.isAcceptableOrUnknown(
          data['current_revision']!,
          _currentRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currentRevisionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {id, ownerId},
  ];
  @override
  TaskGoal map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TaskGoal(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      ),
      subtaskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtask_id'],
      ),
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      currentRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_revision'],
      )!,
    );
  }

  @override
  TaskGoals createAlias(String alias) {
    return TaskGoals(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'CHECK((task_id IS NOT NULL AND subtask_id IS NULL)OR(task_id IS NULL AND subtask_id IS NOT NULL))',
    'UNIQUE(id, owner_id)',
    'FOREIGN KEY(task_id, owner_id)REFERENCES tasks(id, owner_id)ON DELETE RESTRICT',
    'FOREIGN KEY(subtask_id, owner_id)REFERENCES subtasks(id, owner_id)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class TaskGoal extends DataClass implements Insertable<TaskGoal> {
  final String id;
  final String ownerId;
  final String? taskId;
  final String? subtaskId;
  final String kind;
  final String scope;
  final int currentRevision;
  const TaskGoal({
    required this.id,
    required this.ownerId,
    this.taskId,
    this.subtaskId,
    required this.kind,
    required this.scope,
    required this.currentRevision,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    if (!nullToAbsent || taskId != null) {
      map['task_id'] = Variable<String>(taskId);
    }
    if (!nullToAbsent || subtaskId != null) {
      map['subtask_id'] = Variable<String>(subtaskId);
    }
    map['kind'] = Variable<String>(kind);
    map['scope'] = Variable<String>(scope);
    map['current_revision'] = Variable<int>(currentRevision);
    return map;
  }

  TaskGoalsCompanion toCompanion(bool nullToAbsent) {
    return TaskGoalsCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      taskId: taskId == null && nullToAbsent
          ? const Value.absent()
          : Value(taskId),
      subtaskId: subtaskId == null && nullToAbsent
          ? const Value.absent()
          : Value(subtaskId),
      kind: Value(kind),
      scope: Value(scope),
      currentRevision: Value(currentRevision),
    );
  }

  factory TaskGoal.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TaskGoal(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      taskId: serializer.fromJson<String?>(json['task_id']),
      subtaskId: serializer.fromJson<String?>(json['subtask_id']),
      kind: serializer.fromJson<String>(json['kind']),
      scope: serializer.fromJson<String>(json['scope']),
      currentRevision: serializer.fromJson<int>(json['current_revision']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'task_id': serializer.toJson<String?>(taskId),
      'subtask_id': serializer.toJson<String?>(subtaskId),
      'kind': serializer.toJson<String>(kind),
      'scope': serializer.toJson<String>(scope),
      'current_revision': serializer.toJson<int>(currentRevision),
    };
  }

  TaskGoal copyWith({
    String? id,
    String? ownerId,
    Value<String?> taskId = const Value.absent(),
    Value<String?> subtaskId = const Value.absent(),
    String? kind,
    String? scope,
    int? currentRevision,
  }) => TaskGoal(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    taskId: taskId.present ? taskId.value : this.taskId,
    subtaskId: subtaskId.present ? subtaskId.value : this.subtaskId,
    kind: kind ?? this.kind,
    scope: scope ?? this.scope,
    currentRevision: currentRevision ?? this.currentRevision,
  );
  TaskGoal copyWithCompanion(TaskGoalsCompanion data) {
    return TaskGoal(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      subtaskId: data.subtaskId.present ? data.subtaskId.value : this.subtaskId,
      kind: data.kind.present ? data.kind.value : this.kind,
      scope: data.scope.present ? data.scope.value : this.scope,
      currentRevision: data.currentRevision.present
          ? data.currentRevision.value
          : this.currentRevision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TaskGoal(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('taskId: $taskId, ')
          ..write('subtaskId: $subtaskId, ')
          ..write('kind: $kind, ')
          ..write('scope: $scope, ')
          ..write('currentRevision: $currentRevision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, ownerId, taskId, subtaskId, kind, scope, currentRevision);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TaskGoal &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.taskId == this.taskId &&
          other.subtaskId == this.subtaskId &&
          other.kind == this.kind &&
          other.scope == this.scope &&
          other.currentRevision == this.currentRevision);
}

class TaskGoalsCompanion extends UpdateCompanion<TaskGoal> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String?> taskId;
  final Value<String?> subtaskId;
  final Value<String> kind;
  final Value<String> scope;
  final Value<int> currentRevision;
  final Value<int> rowid;
  const TaskGoalsCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.taskId = const Value.absent(),
    this.subtaskId = const Value.absent(),
    this.kind = const Value.absent(),
    this.scope = const Value.absent(),
    this.currentRevision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TaskGoalsCompanion.insert({
    required String id,
    required String ownerId,
    this.taskId = const Value.absent(),
    this.subtaskId = const Value.absent(),
    required String kind,
    required String scope,
    required int currentRevision,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       kind = Value(kind),
       scope = Value(scope),
       currentRevision = Value(currentRevision);
  static Insertable<TaskGoal> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? taskId,
    Expression<String>? subtaskId,
    Expression<String>? kind,
    Expression<String>? scope,
    Expression<int>? currentRevision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (taskId != null) 'task_id': taskId,
      if (subtaskId != null) 'subtask_id': subtaskId,
      if (kind != null) 'kind': kind,
      if (scope != null) 'scope': scope,
      if (currentRevision != null) 'current_revision': currentRevision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TaskGoalsCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String?>? taskId,
    Value<String?>? subtaskId,
    Value<String>? kind,
    Value<String>? scope,
    Value<int>? currentRevision,
    Value<int>? rowid,
  }) {
    return TaskGoalsCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      taskId: taskId ?? this.taskId,
      subtaskId: subtaskId ?? this.subtaskId,
      kind: kind ?? this.kind,
      scope: scope ?? this.scope,
      currentRevision: currentRevision ?? this.currentRevision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (subtaskId.present) {
      map['subtask_id'] = Variable<String>(subtaskId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (currentRevision.present) {
      map['current_revision'] = Variable<int>(currentRevision.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TaskGoalsCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('taskId: $taskId, ')
          ..write('subtaskId: $subtaskId, ')
          ..write('kind: $kind, ')
          ..write('scope: $scope, ')
          ..write('currentRevision: $currentRevision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class GoalRevisions extends Table with TableInfo<GoalRevisions, GoalRevision> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  GoalRevisions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _goalIdMeta = const VerificationMeta('goalId');
  late final GeneratedColumn<String> goalId = GeneratedColumn<String>(
    'goal_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (revision > 0)',
  );
  static const VerificationMeta _targetValueMeta = const VerificationMeta(
    'targetValue',
  );
  late final GeneratedColumn<int> targetValue = GeneratedColumn<int>(
    'target_value',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (target_value > 0)',
  );
  static const VerificationMeta _unitIdMeta = const VerificationMeta('unitId');
  late final GeneratedColumn<String> unitId = GeneratedColumn<String>(
    'unit_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    goalId,
    ownerId,
    revision,
    targetValue,
    unitId,
    createdAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'goal_revisions';
  @override
  VerificationContext validateIntegrity(
    Insertable<GoalRevision> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('goal_id')) {
      context.handle(
        _goalIdMeta,
        goalId.isAcceptableOrUnknown(data['goal_id']!, _goalIdMeta),
      );
    } else if (isInserting) {
      context.missing(_goalIdMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('target_value')) {
      context.handle(
        _targetValueMeta,
        targetValue.isAcceptableOrUnknown(
          data['target_value']!,
          _targetValueMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetValueMeta);
    }
    if (data.containsKey('unit_id')) {
      context.handle(
        _unitIdMeta,
        unitId.isAcceptableOrUnknown(data['unit_id']!, _unitIdMeta),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {goalId, revision};
  @override
  GoalRevision map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GoalRevision(
      goalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}goal_id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      targetValue: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_value'],
      )!,
      unitId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit_id'],
      ),
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
    );
  }

  @override
  GoalRevisions createAlias(String alias) {
    return GoalRevisions(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY(goal_id, revision)',
    'FOREIGN KEY(goal_id, owner_id)REFERENCES task_goals(id, owner_id)ON DELETE RESTRICT',
    'FOREIGN KEY(unit_id, owner_id)REFERENCES quantity_units(id, owner_id)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class GoalRevision extends DataClass implements Insertable<GoalRevision> {
  final String goalId;
  final String ownerId;
  final int revision;
  final int targetValue;
  final String? unitId;
  final int createdAtMs;
  const GoalRevision({
    required this.goalId,
    required this.ownerId,
    required this.revision,
    required this.targetValue,
    this.unitId,
    required this.createdAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['goal_id'] = Variable<String>(goalId);
    map['owner_id'] = Variable<String>(ownerId);
    map['revision'] = Variable<int>(revision);
    map['target_value'] = Variable<int>(targetValue);
    if (!nullToAbsent || unitId != null) {
      map['unit_id'] = Variable<String>(unitId);
    }
    map['created_at_ms'] = Variable<int>(createdAtMs);
    return map;
  }

  GoalRevisionsCompanion toCompanion(bool nullToAbsent) {
    return GoalRevisionsCompanion(
      goalId: Value(goalId),
      ownerId: Value(ownerId),
      revision: Value(revision),
      targetValue: Value(targetValue),
      unitId: unitId == null && nullToAbsent
          ? const Value.absent()
          : Value(unitId),
      createdAtMs: Value(createdAtMs),
    );
  }

  factory GoalRevision.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GoalRevision(
      goalId: serializer.fromJson<String>(json['goal_id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      revision: serializer.fromJson<int>(json['revision']),
      targetValue: serializer.fromJson<int>(json['target_value']),
      unitId: serializer.fromJson<String?>(json['unit_id']),
      createdAtMs: serializer.fromJson<int>(json['created_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'goal_id': serializer.toJson<String>(goalId),
      'owner_id': serializer.toJson<String>(ownerId),
      'revision': serializer.toJson<int>(revision),
      'target_value': serializer.toJson<int>(targetValue),
      'unit_id': serializer.toJson<String?>(unitId),
      'created_at_ms': serializer.toJson<int>(createdAtMs),
    };
  }

  GoalRevision copyWith({
    String? goalId,
    String? ownerId,
    int? revision,
    int? targetValue,
    Value<String?> unitId = const Value.absent(),
    int? createdAtMs,
  }) => GoalRevision(
    goalId: goalId ?? this.goalId,
    ownerId: ownerId ?? this.ownerId,
    revision: revision ?? this.revision,
    targetValue: targetValue ?? this.targetValue,
    unitId: unitId.present ? unitId.value : this.unitId,
    createdAtMs: createdAtMs ?? this.createdAtMs,
  );
  GoalRevision copyWithCompanion(GoalRevisionsCompanion data) {
    return GoalRevision(
      goalId: data.goalId.present ? data.goalId.value : this.goalId,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      revision: data.revision.present ? data.revision.value : this.revision,
      targetValue: data.targetValue.present
          ? data.targetValue.value
          : this.targetValue,
      unitId: data.unitId.present ? data.unitId.value : this.unitId,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GoalRevision(')
          ..write('goalId: $goalId, ')
          ..write('ownerId: $ownerId, ')
          ..write('revision: $revision, ')
          ..write('targetValue: $targetValue, ')
          ..write('unitId: $unitId, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(goalId, ownerId, revision, targetValue, unitId, createdAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GoalRevision &&
          other.goalId == this.goalId &&
          other.ownerId == this.ownerId &&
          other.revision == this.revision &&
          other.targetValue == this.targetValue &&
          other.unitId == this.unitId &&
          other.createdAtMs == this.createdAtMs);
}

class GoalRevisionsCompanion extends UpdateCompanion<GoalRevision> {
  final Value<String> goalId;
  final Value<String> ownerId;
  final Value<int> revision;
  final Value<int> targetValue;
  final Value<String?> unitId;
  final Value<int> createdAtMs;
  final Value<int> rowid;
  const GoalRevisionsCompanion({
    this.goalId = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.revision = const Value.absent(),
    this.targetValue = const Value.absent(),
    this.unitId = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GoalRevisionsCompanion.insert({
    required String goalId,
    required String ownerId,
    required int revision,
    required int targetValue,
    this.unitId = const Value.absent(),
    required int createdAtMs,
    this.rowid = const Value.absent(),
  }) : goalId = Value(goalId),
       ownerId = Value(ownerId),
       revision = Value(revision),
       targetValue = Value(targetValue),
       createdAtMs = Value(createdAtMs);
  static Insertable<GoalRevision> custom({
    Expression<String>? goalId,
    Expression<String>? ownerId,
    Expression<int>? revision,
    Expression<int>? targetValue,
    Expression<String>? unitId,
    Expression<int>? createdAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (goalId != null) 'goal_id': goalId,
      if (ownerId != null) 'owner_id': ownerId,
      if (revision != null) 'revision': revision,
      if (targetValue != null) 'target_value': targetValue,
      if (unitId != null) 'unit_id': unitId,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GoalRevisionsCompanion copyWith({
    Value<String>? goalId,
    Value<String>? ownerId,
    Value<int>? revision,
    Value<int>? targetValue,
    Value<String?>? unitId,
    Value<int>? createdAtMs,
    Value<int>? rowid,
  }) {
    return GoalRevisionsCompanion(
      goalId: goalId ?? this.goalId,
      ownerId: ownerId ?? this.ownerId,
      revision: revision ?? this.revision,
      targetValue: targetValue ?? this.targetValue,
      unitId: unitId ?? this.unitId,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (goalId.present) {
      map['goal_id'] = Variable<String>(goalId.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (targetValue.present) {
      map['target_value'] = Variable<int>(targetValue.value);
    }
    if (unitId.present) {
      map['unit_id'] = Variable<String>(unitId.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GoalRevisionsCompanion(')
          ..write('goalId: $goalId, ')
          ..write('ownerId: $ownerId, ')
          ..write('revision: $revision, ')
          ..write('targetValue: $targetValue, ')
          ..write('unitId: $unitId, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Schedules extends Table with TableInfo<Schedules, Schedule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Schedules(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_profiles(id)ON DELETE RESTRICT',
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _subtaskIdMeta = const VerificationMeta(
    'subtaskId',
  );
  late final GeneratedColumn<String> subtaskId = GeneratedColumn<String>(
    'subtask_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _currentRevisionMeta = const VerificationMeta(
    'currentRevision',
  );
  late final GeneratedColumn<int> currentRevision = GeneratedColumn<int>(
    'current_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (current_revision > 0)',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    taskId,
    subtaskId,
    currentRevision,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'schedules';
  @override
  VerificationContext validateIntegrity(
    Insertable<Schedule> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    }
    if (data.containsKey('subtask_id')) {
      context.handle(
        _subtaskIdMeta,
        subtaskId.isAcceptableOrUnknown(data['subtask_id']!, _subtaskIdMeta),
      );
    }
    if (data.containsKey('current_revision')) {
      context.handle(
        _currentRevisionMeta,
        currentRevision.isAcceptableOrUnknown(
          data['current_revision']!,
          _currentRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currentRevisionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {id, ownerId},
  ];
  @override
  Schedule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Schedule(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      ),
      subtaskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtask_id'],
      ),
      currentRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_revision'],
      )!,
    );
  }

  @override
  Schedules createAlias(String alias) {
    return Schedules(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'CHECK((task_id IS NOT NULL AND subtask_id IS NULL)OR(task_id IS NULL AND subtask_id IS NOT NULL))',
    'UNIQUE(id, owner_id)',
    'FOREIGN KEY(task_id, owner_id)REFERENCES tasks(id, owner_id)ON DELETE RESTRICT',
    'FOREIGN KEY(subtask_id, owner_id)REFERENCES subtasks(id, owner_id)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class Schedule extends DataClass implements Insertable<Schedule> {
  final String id;
  final String ownerId;
  final String? taskId;
  final String? subtaskId;
  final int currentRevision;
  const Schedule({
    required this.id,
    required this.ownerId,
    this.taskId,
    this.subtaskId,
    required this.currentRevision,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    if (!nullToAbsent || taskId != null) {
      map['task_id'] = Variable<String>(taskId);
    }
    if (!nullToAbsent || subtaskId != null) {
      map['subtask_id'] = Variable<String>(subtaskId);
    }
    map['current_revision'] = Variable<int>(currentRevision);
    return map;
  }

  SchedulesCompanion toCompanion(bool nullToAbsent) {
    return SchedulesCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      taskId: taskId == null && nullToAbsent
          ? const Value.absent()
          : Value(taskId),
      subtaskId: subtaskId == null && nullToAbsent
          ? const Value.absent()
          : Value(subtaskId),
      currentRevision: Value(currentRevision),
    );
  }

  factory Schedule.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Schedule(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      taskId: serializer.fromJson<String?>(json['task_id']),
      subtaskId: serializer.fromJson<String?>(json['subtask_id']),
      currentRevision: serializer.fromJson<int>(json['current_revision']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'task_id': serializer.toJson<String?>(taskId),
      'subtask_id': serializer.toJson<String?>(subtaskId),
      'current_revision': serializer.toJson<int>(currentRevision),
    };
  }

  Schedule copyWith({
    String? id,
    String? ownerId,
    Value<String?> taskId = const Value.absent(),
    Value<String?> subtaskId = const Value.absent(),
    int? currentRevision,
  }) => Schedule(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    taskId: taskId.present ? taskId.value : this.taskId,
    subtaskId: subtaskId.present ? subtaskId.value : this.subtaskId,
    currentRevision: currentRevision ?? this.currentRevision,
  );
  Schedule copyWithCompanion(SchedulesCompanion data) {
    return Schedule(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      subtaskId: data.subtaskId.present ? data.subtaskId.value : this.subtaskId,
      currentRevision: data.currentRevision.present
          ? data.currentRevision.value
          : this.currentRevision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Schedule(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('taskId: $taskId, ')
          ..write('subtaskId: $subtaskId, ')
          ..write('currentRevision: $currentRevision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, ownerId, taskId, subtaskId, currentRevision);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Schedule &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.taskId == this.taskId &&
          other.subtaskId == this.subtaskId &&
          other.currentRevision == this.currentRevision);
}

class SchedulesCompanion extends UpdateCompanion<Schedule> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String?> taskId;
  final Value<String?> subtaskId;
  final Value<int> currentRevision;
  final Value<int> rowid;
  const SchedulesCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.taskId = const Value.absent(),
    this.subtaskId = const Value.absent(),
    this.currentRevision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SchedulesCompanion.insert({
    required String id,
    required String ownerId,
    this.taskId = const Value.absent(),
    this.subtaskId = const Value.absent(),
    required int currentRevision,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       currentRevision = Value(currentRevision);
  static Insertable<Schedule> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? taskId,
    Expression<String>? subtaskId,
    Expression<int>? currentRevision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (taskId != null) 'task_id': taskId,
      if (subtaskId != null) 'subtask_id': subtaskId,
      if (currentRevision != null) 'current_revision': currentRevision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SchedulesCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String?>? taskId,
    Value<String?>? subtaskId,
    Value<int>? currentRevision,
    Value<int>? rowid,
  }) {
    return SchedulesCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      taskId: taskId ?? this.taskId,
      subtaskId: subtaskId ?? this.subtaskId,
      currentRevision: currentRevision ?? this.currentRevision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (subtaskId.present) {
      map['subtask_id'] = Variable<String>(subtaskId.value);
    }
    if (currentRevision.present) {
      map['current_revision'] = Variable<int>(currentRevision.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SchedulesCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('taskId: $taskId, ')
          ..write('subtaskId: $subtaskId, ')
          ..write('currentRevision: $currentRevision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ScheduleRevisions extends Table
    with TableInfo<ScheduleRevisions, ScheduleRevision> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ScheduleRevisions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scheduleIdMeta = const VerificationMeta(
    'scheduleId',
  );
  late final GeneratedColumn<String> scheduleId = GeneratedColumn<String>(
    'schedule_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (revision > 0)',
  );
  static const VerificationMeta _calendarCodeMeta = const VerificationMeta(
    'calendarCode',
  );
  late final GeneratedColumn<String> calendarCode = GeneratedColumn<String>(
    'calendar_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL CHECK (calendar_code IN (\'gregorian\', \'jalali\'))',
  );
  static const VerificationMeta _frequencyCodeMeta = const VerificationMeta(
    'frequencyCode',
  );
  late final GeneratedColumn<String> frequencyCode = GeneratedColumn<String>(
    'frequency_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (frequency_code IN (\'daily\', \'weekly\', \'monthly\', \'yearly\', \'interval\'))',
  );
  static const VerificationMeta _intervalCountMeta = const VerificationMeta(
    'intervalCount',
  );
  late final GeneratedColumn<int> intervalCount = GeneratedColumn<int>(
    'interval_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (interval_count > 0)',
  );
  static const VerificationMeta _intervalUnitMeta = const VerificationMeta(
    'intervalUnit',
  );
  late final GeneratedColumn<String> intervalUnit = GeneratedColumn<String>(
    'interval_unit',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (interval_unit IN (\'minutes\', \'hours\', \'days\', \'weeks\', \'months\', \'years\'))',
  );
  static const VerificationMeta _anchorDateMeta = const VerificationMeta(
    'anchorDate',
  );
  late final GeneratedColumn<String> anchorDate = GeneratedColumn<String>(
    'anchor_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _shapeMeta = const VerificationMeta('shape');
  late final GeneratedColumn<String> shape = GeneratedColumn<String>(
    'shape',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'legacy\' CHECK (shape IN (\'legacy\', \'date\', \'point\', \'range\'))',
    defaultValue: const CustomExpression('\'legacy\''),
  );
  static const VerificationMeta _minuteOfDayMeta = const VerificationMeta(
    'minuteOfDay',
  );
  late final GeneratedColumn<int> minuteOfDay = GeneratedColumn<int>(
    'minute_of_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (minute_of_day BETWEEN 0 AND 1439)',
  );
  static const VerificationMeta _endMinuteMeta = const VerificationMeta(
    'endMinute',
  );
  late final GeneratedColumn<int> endMinute = GeneratedColumn<int>(
    'end_minute',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (end_minute BETWEEN 0 AND 1439)',
  );
  static const VerificationMeta _endDayOffsetMeta = const VerificationMeta(
    'endDayOffset',
  );
  late final GeneratedColumn<int> endDayOffset = GeneratedColumn<int>(
    'end_day_offset',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (end_day_offset IN (0, 1))',
  );
  static const VerificationMeta _weekdaysMaskMeta = const VerificationMeta(
    'weekdaysMask',
  );
  late final GeneratedColumn<int> weekdaysMask = GeneratedColumn<int>(
    'weekdays_mask',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (weekdays_mask BETWEEN 0 AND 127)',
  );
  static const VerificationMeta _timezoneModeMeta = const VerificationMeta(
    'timezoneMode',
  );
  late final GeneratedColumn<String> timezoneMode = GeneratedColumn<String>(
    'timezone_mode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (timezone_mode IN (\'fixed\', \'device\'))',
  );
  static const VerificationMeta _timezoneIdMeta = const VerificationMeta(
    'timezoneId',
  );
  late final GeneratedColumn<String> timezoneId = GeneratedColumn<String>(
    'timezone_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _invalidDatePolicyMeta = const VerificationMeta(
    'invalidDatePolicy',
  );
  late final GeneratedColumn<String> invalidDatePolicy =
      GeneratedColumn<String>(
        'invalid_date_policy',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints:
            'CHECK (invalid_date_policy IN (\'skip\', \'clamp\'))',
      );
  static const VerificationMeta _occurrenceLimitMeta = const VerificationMeta(
    'occurrenceLimit',
  );
  late final GeneratedColumn<int> occurrenceLimit = GeneratedColumn<int>(
    'occurrence_limit',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (occurrence_limit > 0)',
  );
  static const VerificationMeta _inclusiveEndDateMeta = const VerificationMeta(
    'inclusiveEndDate',
  );
  late final GeneratedColumn<String> inclusiveEndDate = GeneratedColumn<String>(
    'inclusive_end_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    scheduleId,
    ownerId,
    revision,
    calendarCode,
    frequencyCode,
    intervalCount,
    intervalUnit,
    anchorDate,
    shape,
    minuteOfDay,
    endMinute,
    endDayOffset,
    weekdaysMask,
    timezoneMode,
    timezoneId,
    invalidDatePolicy,
    occurrenceLimit,
    inclusiveEndDate,
    createdAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'schedule_revisions';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduleRevision> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('schedule_id')) {
      context.handle(
        _scheduleIdMeta,
        scheduleId.isAcceptableOrUnknown(data['schedule_id']!, _scheduleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_scheduleIdMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('calendar_code')) {
      context.handle(
        _calendarCodeMeta,
        calendarCode.isAcceptableOrUnknown(
          data['calendar_code']!,
          _calendarCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_calendarCodeMeta);
    }
    if (data.containsKey('frequency_code')) {
      context.handle(
        _frequencyCodeMeta,
        frequencyCode.isAcceptableOrUnknown(
          data['frequency_code']!,
          _frequencyCodeMeta,
        ),
      );
    }
    if (data.containsKey('interval_count')) {
      context.handle(
        _intervalCountMeta,
        intervalCount.isAcceptableOrUnknown(
          data['interval_count']!,
          _intervalCountMeta,
        ),
      );
    }
    if (data.containsKey('interval_unit')) {
      context.handle(
        _intervalUnitMeta,
        intervalUnit.isAcceptableOrUnknown(
          data['interval_unit']!,
          _intervalUnitMeta,
        ),
      );
    }
    if (data.containsKey('anchor_date')) {
      context.handle(
        _anchorDateMeta,
        anchorDate.isAcceptableOrUnknown(data['anchor_date']!, _anchorDateMeta),
      );
    } else if (isInserting) {
      context.missing(_anchorDateMeta);
    }
    if (data.containsKey('shape')) {
      context.handle(
        _shapeMeta,
        shape.isAcceptableOrUnknown(data['shape']!, _shapeMeta),
      );
    }
    if (data.containsKey('minute_of_day')) {
      context.handle(
        _minuteOfDayMeta,
        minuteOfDay.isAcceptableOrUnknown(
          data['minute_of_day']!,
          _minuteOfDayMeta,
        ),
      );
    }
    if (data.containsKey('end_minute')) {
      context.handle(
        _endMinuteMeta,
        endMinute.isAcceptableOrUnknown(data['end_minute']!, _endMinuteMeta),
      );
    }
    if (data.containsKey('end_day_offset')) {
      context.handle(
        _endDayOffsetMeta,
        endDayOffset.isAcceptableOrUnknown(
          data['end_day_offset']!,
          _endDayOffsetMeta,
        ),
      );
    }
    if (data.containsKey('weekdays_mask')) {
      context.handle(
        _weekdaysMaskMeta,
        weekdaysMask.isAcceptableOrUnknown(
          data['weekdays_mask']!,
          _weekdaysMaskMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_weekdaysMaskMeta);
    }
    if (data.containsKey('timezone_mode')) {
      context.handle(
        _timezoneModeMeta,
        timezoneMode.isAcceptableOrUnknown(
          data['timezone_mode']!,
          _timezoneModeMeta,
        ),
      );
    }
    if (data.containsKey('timezone_id')) {
      context.handle(
        _timezoneIdMeta,
        timezoneId.isAcceptableOrUnknown(data['timezone_id']!, _timezoneIdMeta),
      );
    }
    if (data.containsKey('invalid_date_policy')) {
      context.handle(
        _invalidDatePolicyMeta,
        invalidDatePolicy.isAcceptableOrUnknown(
          data['invalid_date_policy']!,
          _invalidDatePolicyMeta,
        ),
      );
    }
    if (data.containsKey('occurrence_limit')) {
      context.handle(
        _occurrenceLimitMeta,
        occurrenceLimit.isAcceptableOrUnknown(
          data['occurrence_limit']!,
          _occurrenceLimitMeta,
        ),
      );
    }
    if (data.containsKey('inclusive_end_date')) {
      context.handle(
        _inclusiveEndDateMeta,
        inclusiveEndDate.isAcceptableOrUnknown(
          data['inclusive_end_date']!,
          _inclusiveEndDateMeta,
        ),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scheduleId, revision};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {scheduleId, revision, ownerId},
  ];
  @override
  ScheduleRevision map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduleRevision(
      scheduleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}schedule_id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      calendarCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}calendar_code'],
      )!,
      frequencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}frequency_code'],
      ),
      intervalCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interval_count'],
      ),
      intervalUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}interval_unit'],
      ),
      anchorDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}anchor_date'],
      )!,
      shape: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shape'],
      )!,
      minuteOfDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minute_of_day'],
      ),
      endMinute: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_minute'],
      ),
      endDayOffset: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_day_offset'],
      ),
      weekdaysMask: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}weekdays_mask'],
      )!,
      timezoneMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}timezone_mode'],
      ),
      timezoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}timezone_id'],
      ),
      invalidDatePolicy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}invalid_date_policy'],
      ),
      occurrenceLimit: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}occurrence_limit'],
      ),
      inclusiveEndDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}inclusive_end_date'],
      ),
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
    );
  }

  @override
  ScheduleRevisions createAlias(String alias) {
    return ScheduleRevisions(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'CHECK(CASE shape WHEN \'date\' THEN minute_of_day IS NULL AND timezone_mode IS NULL ELSE minute_of_day IS NOT NULL AND timezone_mode IS NOT NULL END)',
    'CHECK(CASE shape WHEN \'range\' THEN end_minute IS NOT NULL AND end_day_offset IS NOT NULL AND end_minute + end_day_offset * 1440 > minute_of_day ELSE end_minute IS NULL AND end_day_offset IS NULL END)',
    'CHECK(CASE WHEN timezone_mode = \'fixed\' THEN timezone_id IS NOT NULL ELSE timezone_id IS NULL END)',
    'CHECK(CASE WHEN frequency_code IS NULL THEN interval_count IS NULL AND interval_unit IS NULL AND invalid_date_policy IS NULL AND weekdays_mask = 0 AND occurrence_limit IS NULL AND inclusive_end_date IS NULL ELSE interval_count IS NOT NULL AND invalid_date_policy IS NOT NULL AND((frequency_code = \'interval\')=(interval_unit IS NOT NULL))END)',
    'CHECK(shape = \'legacy\' OR(frequency_code IS NOT \'weekly\' AND weekdays_mask = 0)OR(frequency_code = \'weekly\' AND weekdays_mask > 0))',
    'CHECK(shape != \'date\' OR interval_unit IS NULL OR interval_unit NOT IN (\'hours\', \'minutes\'))',
    'CHECK(occurrence_limit IS NULL OR inclusive_end_date IS NULL)',
    'CHECK(inclusive_end_date IS NULL OR inclusive_end_date >= anchor_date)',
    'PRIMARY KEY(schedule_id, revision)',
    'UNIQUE(schedule_id, revision, owner_id)',
    'FOREIGN KEY(schedule_id, owner_id)REFERENCES schedules(id, owner_id)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class ScheduleRevision extends DataClass
    implements Insertable<ScheduleRevision> {
  final String scheduleId;
  final String ownerId;
  final int revision;
  final String calendarCode;
  final String? frequencyCode;
  final int? intervalCount;
  final String? intervalUnit;
  final String anchorDate;
  final String shape;
  final int? minuteOfDay;
  final int? endMinute;
  final int? endDayOffset;
  final int weekdaysMask;
  final String? timezoneMode;
  final String? timezoneId;
  final String? invalidDatePolicy;
  final int? occurrenceLimit;
  final String? inclusiveEndDate;
  final int createdAtMs;
  const ScheduleRevision({
    required this.scheduleId,
    required this.ownerId,
    required this.revision,
    required this.calendarCode,
    this.frequencyCode,
    this.intervalCount,
    this.intervalUnit,
    required this.anchorDate,
    required this.shape,
    this.minuteOfDay,
    this.endMinute,
    this.endDayOffset,
    required this.weekdaysMask,
    this.timezoneMode,
    this.timezoneId,
    this.invalidDatePolicy,
    this.occurrenceLimit,
    this.inclusiveEndDate,
    required this.createdAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['schedule_id'] = Variable<String>(scheduleId);
    map['owner_id'] = Variable<String>(ownerId);
    map['revision'] = Variable<int>(revision);
    map['calendar_code'] = Variable<String>(calendarCode);
    if (!nullToAbsent || frequencyCode != null) {
      map['frequency_code'] = Variable<String>(frequencyCode);
    }
    if (!nullToAbsent || intervalCount != null) {
      map['interval_count'] = Variable<int>(intervalCount);
    }
    if (!nullToAbsent || intervalUnit != null) {
      map['interval_unit'] = Variable<String>(intervalUnit);
    }
    map['anchor_date'] = Variable<String>(anchorDate);
    map['shape'] = Variable<String>(shape);
    if (!nullToAbsent || minuteOfDay != null) {
      map['minute_of_day'] = Variable<int>(minuteOfDay);
    }
    if (!nullToAbsent || endMinute != null) {
      map['end_minute'] = Variable<int>(endMinute);
    }
    if (!nullToAbsent || endDayOffset != null) {
      map['end_day_offset'] = Variable<int>(endDayOffset);
    }
    map['weekdays_mask'] = Variable<int>(weekdaysMask);
    if (!nullToAbsent || timezoneMode != null) {
      map['timezone_mode'] = Variable<String>(timezoneMode);
    }
    if (!nullToAbsent || timezoneId != null) {
      map['timezone_id'] = Variable<String>(timezoneId);
    }
    if (!nullToAbsent || invalidDatePolicy != null) {
      map['invalid_date_policy'] = Variable<String>(invalidDatePolicy);
    }
    if (!nullToAbsent || occurrenceLimit != null) {
      map['occurrence_limit'] = Variable<int>(occurrenceLimit);
    }
    if (!nullToAbsent || inclusiveEndDate != null) {
      map['inclusive_end_date'] = Variable<String>(inclusiveEndDate);
    }
    map['created_at_ms'] = Variable<int>(createdAtMs);
    return map;
  }

  ScheduleRevisionsCompanion toCompanion(bool nullToAbsent) {
    return ScheduleRevisionsCompanion(
      scheduleId: Value(scheduleId),
      ownerId: Value(ownerId),
      revision: Value(revision),
      calendarCode: Value(calendarCode),
      frequencyCode: frequencyCode == null && nullToAbsent
          ? const Value.absent()
          : Value(frequencyCode),
      intervalCount: intervalCount == null && nullToAbsent
          ? const Value.absent()
          : Value(intervalCount),
      intervalUnit: intervalUnit == null && nullToAbsent
          ? const Value.absent()
          : Value(intervalUnit),
      anchorDate: Value(anchorDate),
      shape: Value(shape),
      minuteOfDay: minuteOfDay == null && nullToAbsent
          ? const Value.absent()
          : Value(minuteOfDay),
      endMinute: endMinute == null && nullToAbsent
          ? const Value.absent()
          : Value(endMinute),
      endDayOffset: endDayOffset == null && nullToAbsent
          ? const Value.absent()
          : Value(endDayOffset),
      weekdaysMask: Value(weekdaysMask),
      timezoneMode: timezoneMode == null && nullToAbsent
          ? const Value.absent()
          : Value(timezoneMode),
      timezoneId: timezoneId == null && nullToAbsent
          ? const Value.absent()
          : Value(timezoneId),
      invalidDatePolicy: invalidDatePolicy == null && nullToAbsent
          ? const Value.absent()
          : Value(invalidDatePolicy),
      occurrenceLimit: occurrenceLimit == null && nullToAbsent
          ? const Value.absent()
          : Value(occurrenceLimit),
      inclusiveEndDate: inclusiveEndDate == null && nullToAbsent
          ? const Value.absent()
          : Value(inclusiveEndDate),
      createdAtMs: Value(createdAtMs),
    );
  }

  factory ScheduleRevision.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduleRevision(
      scheduleId: serializer.fromJson<String>(json['schedule_id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      revision: serializer.fromJson<int>(json['revision']),
      calendarCode: serializer.fromJson<String>(json['calendar_code']),
      frequencyCode: serializer.fromJson<String?>(json['frequency_code']),
      intervalCount: serializer.fromJson<int?>(json['interval_count']),
      intervalUnit: serializer.fromJson<String?>(json['interval_unit']),
      anchorDate: serializer.fromJson<String>(json['anchor_date']),
      shape: serializer.fromJson<String>(json['shape']),
      minuteOfDay: serializer.fromJson<int?>(json['minute_of_day']),
      endMinute: serializer.fromJson<int?>(json['end_minute']),
      endDayOffset: serializer.fromJson<int?>(json['end_day_offset']),
      weekdaysMask: serializer.fromJson<int>(json['weekdays_mask']),
      timezoneMode: serializer.fromJson<String?>(json['timezone_mode']),
      timezoneId: serializer.fromJson<String?>(json['timezone_id']),
      invalidDatePolicy: serializer.fromJson<String?>(
        json['invalid_date_policy'],
      ),
      occurrenceLimit: serializer.fromJson<int?>(json['occurrence_limit']),
      inclusiveEndDate: serializer.fromJson<String?>(
        json['inclusive_end_date'],
      ),
      createdAtMs: serializer.fromJson<int>(json['created_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'schedule_id': serializer.toJson<String>(scheduleId),
      'owner_id': serializer.toJson<String>(ownerId),
      'revision': serializer.toJson<int>(revision),
      'calendar_code': serializer.toJson<String>(calendarCode),
      'frequency_code': serializer.toJson<String?>(frequencyCode),
      'interval_count': serializer.toJson<int?>(intervalCount),
      'interval_unit': serializer.toJson<String?>(intervalUnit),
      'anchor_date': serializer.toJson<String>(anchorDate),
      'shape': serializer.toJson<String>(shape),
      'minute_of_day': serializer.toJson<int?>(minuteOfDay),
      'end_minute': serializer.toJson<int?>(endMinute),
      'end_day_offset': serializer.toJson<int?>(endDayOffset),
      'weekdays_mask': serializer.toJson<int>(weekdaysMask),
      'timezone_mode': serializer.toJson<String?>(timezoneMode),
      'timezone_id': serializer.toJson<String?>(timezoneId),
      'invalid_date_policy': serializer.toJson<String?>(invalidDatePolicy),
      'occurrence_limit': serializer.toJson<int?>(occurrenceLimit),
      'inclusive_end_date': serializer.toJson<String?>(inclusiveEndDate),
      'created_at_ms': serializer.toJson<int>(createdAtMs),
    };
  }

  ScheduleRevision copyWith({
    String? scheduleId,
    String? ownerId,
    int? revision,
    String? calendarCode,
    Value<String?> frequencyCode = const Value.absent(),
    Value<int?> intervalCount = const Value.absent(),
    Value<String?> intervalUnit = const Value.absent(),
    String? anchorDate,
    String? shape,
    Value<int?> minuteOfDay = const Value.absent(),
    Value<int?> endMinute = const Value.absent(),
    Value<int?> endDayOffset = const Value.absent(),
    int? weekdaysMask,
    Value<String?> timezoneMode = const Value.absent(),
    Value<String?> timezoneId = const Value.absent(),
    Value<String?> invalidDatePolicy = const Value.absent(),
    Value<int?> occurrenceLimit = const Value.absent(),
    Value<String?> inclusiveEndDate = const Value.absent(),
    int? createdAtMs,
  }) => ScheduleRevision(
    scheduleId: scheduleId ?? this.scheduleId,
    ownerId: ownerId ?? this.ownerId,
    revision: revision ?? this.revision,
    calendarCode: calendarCode ?? this.calendarCode,
    frequencyCode: frequencyCode.present
        ? frequencyCode.value
        : this.frequencyCode,
    intervalCount: intervalCount.present
        ? intervalCount.value
        : this.intervalCount,
    intervalUnit: intervalUnit.present ? intervalUnit.value : this.intervalUnit,
    anchorDate: anchorDate ?? this.anchorDate,
    shape: shape ?? this.shape,
    minuteOfDay: minuteOfDay.present ? minuteOfDay.value : this.minuteOfDay,
    endMinute: endMinute.present ? endMinute.value : this.endMinute,
    endDayOffset: endDayOffset.present ? endDayOffset.value : this.endDayOffset,
    weekdaysMask: weekdaysMask ?? this.weekdaysMask,
    timezoneMode: timezoneMode.present ? timezoneMode.value : this.timezoneMode,
    timezoneId: timezoneId.present ? timezoneId.value : this.timezoneId,
    invalidDatePolicy: invalidDatePolicy.present
        ? invalidDatePolicy.value
        : this.invalidDatePolicy,
    occurrenceLimit: occurrenceLimit.present
        ? occurrenceLimit.value
        : this.occurrenceLimit,
    inclusiveEndDate: inclusiveEndDate.present
        ? inclusiveEndDate.value
        : this.inclusiveEndDate,
    createdAtMs: createdAtMs ?? this.createdAtMs,
  );
  ScheduleRevision copyWithCompanion(ScheduleRevisionsCompanion data) {
    return ScheduleRevision(
      scheduleId: data.scheduleId.present
          ? data.scheduleId.value
          : this.scheduleId,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      revision: data.revision.present ? data.revision.value : this.revision,
      calendarCode: data.calendarCode.present
          ? data.calendarCode.value
          : this.calendarCode,
      frequencyCode: data.frequencyCode.present
          ? data.frequencyCode.value
          : this.frequencyCode,
      intervalCount: data.intervalCount.present
          ? data.intervalCount.value
          : this.intervalCount,
      intervalUnit: data.intervalUnit.present
          ? data.intervalUnit.value
          : this.intervalUnit,
      anchorDate: data.anchorDate.present
          ? data.anchorDate.value
          : this.anchorDate,
      shape: data.shape.present ? data.shape.value : this.shape,
      minuteOfDay: data.minuteOfDay.present
          ? data.minuteOfDay.value
          : this.minuteOfDay,
      endMinute: data.endMinute.present ? data.endMinute.value : this.endMinute,
      endDayOffset: data.endDayOffset.present
          ? data.endDayOffset.value
          : this.endDayOffset,
      weekdaysMask: data.weekdaysMask.present
          ? data.weekdaysMask.value
          : this.weekdaysMask,
      timezoneMode: data.timezoneMode.present
          ? data.timezoneMode.value
          : this.timezoneMode,
      timezoneId: data.timezoneId.present
          ? data.timezoneId.value
          : this.timezoneId,
      invalidDatePolicy: data.invalidDatePolicy.present
          ? data.invalidDatePolicy.value
          : this.invalidDatePolicy,
      occurrenceLimit: data.occurrenceLimit.present
          ? data.occurrenceLimit.value
          : this.occurrenceLimit,
      inclusiveEndDate: data.inclusiveEndDate.present
          ? data.inclusiveEndDate.value
          : this.inclusiveEndDate,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleRevision(')
          ..write('scheduleId: $scheduleId, ')
          ..write('ownerId: $ownerId, ')
          ..write('revision: $revision, ')
          ..write('calendarCode: $calendarCode, ')
          ..write('frequencyCode: $frequencyCode, ')
          ..write('intervalCount: $intervalCount, ')
          ..write('intervalUnit: $intervalUnit, ')
          ..write('anchorDate: $anchorDate, ')
          ..write('shape: $shape, ')
          ..write('minuteOfDay: $minuteOfDay, ')
          ..write('endMinute: $endMinute, ')
          ..write('endDayOffset: $endDayOffset, ')
          ..write('weekdaysMask: $weekdaysMask, ')
          ..write('timezoneMode: $timezoneMode, ')
          ..write('timezoneId: $timezoneId, ')
          ..write('invalidDatePolicy: $invalidDatePolicy, ')
          ..write('occurrenceLimit: $occurrenceLimit, ')
          ..write('inclusiveEndDate: $inclusiveEndDate, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    scheduleId,
    ownerId,
    revision,
    calendarCode,
    frequencyCode,
    intervalCount,
    intervalUnit,
    anchorDate,
    shape,
    minuteOfDay,
    endMinute,
    endDayOffset,
    weekdaysMask,
    timezoneMode,
    timezoneId,
    invalidDatePolicy,
    occurrenceLimit,
    inclusiveEndDate,
    createdAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduleRevision &&
          other.scheduleId == this.scheduleId &&
          other.ownerId == this.ownerId &&
          other.revision == this.revision &&
          other.calendarCode == this.calendarCode &&
          other.frequencyCode == this.frequencyCode &&
          other.intervalCount == this.intervalCount &&
          other.intervalUnit == this.intervalUnit &&
          other.anchorDate == this.anchorDate &&
          other.shape == this.shape &&
          other.minuteOfDay == this.minuteOfDay &&
          other.endMinute == this.endMinute &&
          other.endDayOffset == this.endDayOffset &&
          other.weekdaysMask == this.weekdaysMask &&
          other.timezoneMode == this.timezoneMode &&
          other.timezoneId == this.timezoneId &&
          other.invalidDatePolicy == this.invalidDatePolicy &&
          other.occurrenceLimit == this.occurrenceLimit &&
          other.inclusiveEndDate == this.inclusiveEndDate &&
          other.createdAtMs == this.createdAtMs);
}

class ScheduleRevisionsCompanion extends UpdateCompanion<ScheduleRevision> {
  final Value<String> scheduleId;
  final Value<String> ownerId;
  final Value<int> revision;
  final Value<String> calendarCode;
  final Value<String?> frequencyCode;
  final Value<int?> intervalCount;
  final Value<String?> intervalUnit;
  final Value<String> anchorDate;
  final Value<String> shape;
  final Value<int?> minuteOfDay;
  final Value<int?> endMinute;
  final Value<int?> endDayOffset;
  final Value<int> weekdaysMask;
  final Value<String?> timezoneMode;
  final Value<String?> timezoneId;
  final Value<String?> invalidDatePolicy;
  final Value<int?> occurrenceLimit;
  final Value<String?> inclusiveEndDate;
  final Value<int> createdAtMs;
  final Value<int> rowid;
  const ScheduleRevisionsCompanion({
    this.scheduleId = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.revision = const Value.absent(),
    this.calendarCode = const Value.absent(),
    this.frequencyCode = const Value.absent(),
    this.intervalCount = const Value.absent(),
    this.intervalUnit = const Value.absent(),
    this.anchorDate = const Value.absent(),
    this.shape = const Value.absent(),
    this.minuteOfDay = const Value.absent(),
    this.endMinute = const Value.absent(),
    this.endDayOffset = const Value.absent(),
    this.weekdaysMask = const Value.absent(),
    this.timezoneMode = const Value.absent(),
    this.timezoneId = const Value.absent(),
    this.invalidDatePolicy = const Value.absent(),
    this.occurrenceLimit = const Value.absent(),
    this.inclusiveEndDate = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScheduleRevisionsCompanion.insert({
    required String scheduleId,
    required String ownerId,
    required int revision,
    required String calendarCode,
    this.frequencyCode = const Value.absent(),
    this.intervalCount = const Value.absent(),
    this.intervalUnit = const Value.absent(),
    required String anchorDate,
    this.shape = const Value.absent(),
    this.minuteOfDay = const Value.absent(),
    this.endMinute = const Value.absent(),
    this.endDayOffset = const Value.absent(),
    required int weekdaysMask,
    this.timezoneMode = const Value.absent(),
    this.timezoneId = const Value.absent(),
    this.invalidDatePolicy = const Value.absent(),
    this.occurrenceLimit = const Value.absent(),
    this.inclusiveEndDate = const Value.absent(),
    required int createdAtMs,
    this.rowid = const Value.absent(),
  }) : scheduleId = Value(scheduleId),
       ownerId = Value(ownerId),
       revision = Value(revision),
       calendarCode = Value(calendarCode),
       anchorDate = Value(anchorDate),
       weekdaysMask = Value(weekdaysMask),
       createdAtMs = Value(createdAtMs);
  static Insertable<ScheduleRevision> custom({
    Expression<String>? scheduleId,
    Expression<String>? ownerId,
    Expression<int>? revision,
    Expression<String>? calendarCode,
    Expression<String>? frequencyCode,
    Expression<int>? intervalCount,
    Expression<String>? intervalUnit,
    Expression<String>? anchorDate,
    Expression<String>? shape,
    Expression<int>? minuteOfDay,
    Expression<int>? endMinute,
    Expression<int>? endDayOffset,
    Expression<int>? weekdaysMask,
    Expression<String>? timezoneMode,
    Expression<String>? timezoneId,
    Expression<String>? invalidDatePolicy,
    Expression<int>? occurrenceLimit,
    Expression<String>? inclusiveEndDate,
    Expression<int>? createdAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scheduleId != null) 'schedule_id': scheduleId,
      if (ownerId != null) 'owner_id': ownerId,
      if (revision != null) 'revision': revision,
      if (calendarCode != null) 'calendar_code': calendarCode,
      if (frequencyCode != null) 'frequency_code': frequencyCode,
      if (intervalCount != null) 'interval_count': intervalCount,
      if (intervalUnit != null) 'interval_unit': intervalUnit,
      if (anchorDate != null) 'anchor_date': anchorDate,
      if (shape != null) 'shape': shape,
      if (minuteOfDay != null) 'minute_of_day': minuteOfDay,
      if (endMinute != null) 'end_minute': endMinute,
      if (endDayOffset != null) 'end_day_offset': endDayOffset,
      if (weekdaysMask != null) 'weekdays_mask': weekdaysMask,
      if (timezoneMode != null) 'timezone_mode': timezoneMode,
      if (timezoneId != null) 'timezone_id': timezoneId,
      if (invalidDatePolicy != null) 'invalid_date_policy': invalidDatePolicy,
      if (occurrenceLimit != null) 'occurrence_limit': occurrenceLimit,
      if (inclusiveEndDate != null) 'inclusive_end_date': inclusiveEndDate,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScheduleRevisionsCompanion copyWith({
    Value<String>? scheduleId,
    Value<String>? ownerId,
    Value<int>? revision,
    Value<String>? calendarCode,
    Value<String?>? frequencyCode,
    Value<int?>? intervalCount,
    Value<String?>? intervalUnit,
    Value<String>? anchorDate,
    Value<String>? shape,
    Value<int?>? minuteOfDay,
    Value<int?>? endMinute,
    Value<int?>? endDayOffset,
    Value<int>? weekdaysMask,
    Value<String?>? timezoneMode,
    Value<String?>? timezoneId,
    Value<String?>? invalidDatePolicy,
    Value<int?>? occurrenceLimit,
    Value<String?>? inclusiveEndDate,
    Value<int>? createdAtMs,
    Value<int>? rowid,
  }) {
    return ScheduleRevisionsCompanion(
      scheduleId: scheduleId ?? this.scheduleId,
      ownerId: ownerId ?? this.ownerId,
      revision: revision ?? this.revision,
      calendarCode: calendarCode ?? this.calendarCode,
      frequencyCode: frequencyCode ?? this.frequencyCode,
      intervalCount: intervalCount ?? this.intervalCount,
      intervalUnit: intervalUnit ?? this.intervalUnit,
      anchorDate: anchorDate ?? this.anchorDate,
      shape: shape ?? this.shape,
      minuteOfDay: minuteOfDay ?? this.minuteOfDay,
      endMinute: endMinute ?? this.endMinute,
      endDayOffset: endDayOffset ?? this.endDayOffset,
      weekdaysMask: weekdaysMask ?? this.weekdaysMask,
      timezoneMode: timezoneMode ?? this.timezoneMode,
      timezoneId: timezoneId ?? this.timezoneId,
      invalidDatePolicy: invalidDatePolicy ?? this.invalidDatePolicy,
      occurrenceLimit: occurrenceLimit ?? this.occurrenceLimit,
      inclusiveEndDate: inclusiveEndDate ?? this.inclusiveEndDate,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scheduleId.present) {
      map['schedule_id'] = Variable<String>(scheduleId.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (calendarCode.present) {
      map['calendar_code'] = Variable<String>(calendarCode.value);
    }
    if (frequencyCode.present) {
      map['frequency_code'] = Variable<String>(frequencyCode.value);
    }
    if (intervalCount.present) {
      map['interval_count'] = Variable<int>(intervalCount.value);
    }
    if (intervalUnit.present) {
      map['interval_unit'] = Variable<String>(intervalUnit.value);
    }
    if (anchorDate.present) {
      map['anchor_date'] = Variable<String>(anchorDate.value);
    }
    if (shape.present) {
      map['shape'] = Variable<String>(shape.value);
    }
    if (minuteOfDay.present) {
      map['minute_of_day'] = Variable<int>(minuteOfDay.value);
    }
    if (endMinute.present) {
      map['end_minute'] = Variable<int>(endMinute.value);
    }
    if (endDayOffset.present) {
      map['end_day_offset'] = Variable<int>(endDayOffset.value);
    }
    if (weekdaysMask.present) {
      map['weekdays_mask'] = Variable<int>(weekdaysMask.value);
    }
    if (timezoneMode.present) {
      map['timezone_mode'] = Variable<String>(timezoneMode.value);
    }
    if (timezoneId.present) {
      map['timezone_id'] = Variable<String>(timezoneId.value);
    }
    if (invalidDatePolicy.present) {
      map['invalid_date_policy'] = Variable<String>(invalidDatePolicy.value);
    }
    if (occurrenceLimit.present) {
      map['occurrence_limit'] = Variable<int>(occurrenceLimit.value);
    }
    if (inclusiveEndDate.present) {
      map['inclusive_end_date'] = Variable<String>(inclusiveEndDate.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleRevisionsCompanion(')
          ..write('scheduleId: $scheduleId, ')
          ..write('ownerId: $ownerId, ')
          ..write('revision: $revision, ')
          ..write('calendarCode: $calendarCode, ')
          ..write('frequencyCode: $frequencyCode, ')
          ..write('intervalCount: $intervalCount, ')
          ..write('intervalUnit: $intervalUnit, ')
          ..write('anchorDate: $anchorDate, ')
          ..write('shape: $shape, ')
          ..write('minuteOfDay: $minuteOfDay, ')
          ..write('endMinute: $endMinute, ')
          ..write('endDayOffset: $endDayOffset, ')
          ..write('weekdaysMask: $weekdaysMask, ')
          ..write('timezoneMode: $timezoneMode, ')
          ..write('timezoneId: $timezoneId, ')
          ..write('invalidDatePolicy: $invalidDatePolicy, ')
          ..write('occurrenceLimit: $occurrenceLimit, ')
          ..write('inclusiveEndDate: $inclusiveEndDate, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ScheduleSegments extends Table
    with TableInfo<ScheduleSegments, ScheduleSegment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ScheduleSegments(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scheduleIdMeta = const VerificationMeta(
    'scheduleId',
  );
  late final GeneratedColumn<String> scheduleId = GeneratedColumn<String>(
    'schedule_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _originRevisionMeta = const VerificationMeta(
    'originRevision',
  );
  late final GeneratedColumn<int> originRevision = GeneratedColumn<int>(
    'origin_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _replacesRevisionMeta = const VerificationMeta(
    'replacesRevision',
  );
  late final GeneratedColumn<int> replacesRevision = GeneratedColumn<int>(
    'replaces_revision',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _lowerSlotMeta = const VerificationMeta(
    'lowerSlot',
  );
  late final GeneratedColumn<String> lowerSlot = GeneratedColumn<String>(
    'lower_slot',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _upperSlotMeta = const VerificationMeta(
    'upperSlot',
  );
  late final GeneratedColumn<String> upperSlot = GeneratedColumn<String>(
    'upper_slot',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  late final GeneratedColumn<int> active = GeneratedColumn<int>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (active IN (0, 1))',
  );
  static const VerificationMeta _historicalMeta = const VerificationMeta(
    'historical',
  );
  late final GeneratedColumn<int> historical = GeneratedColumn<int>(
    'historical',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (historical IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _historicalDeviceZoneMeta =
      const VerificationMeta('historicalDeviceZone');
  late final GeneratedColumn<String> historicalDeviceZone =
      GeneratedColumn<String>(
        'historical_device_zone',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints:
            'CHECK (historical_device_zone IS NULL OR historical = 1)',
      );
  @override
  List<GeneratedColumn> get $columns => [
    scheduleId,
    revision,
    ownerId,
    originRevision,
    replacesRevision,
    lowerSlot,
    upperSlot,
    active,
    historical,
    historicalDeviceZone,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'schedule_segments';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduleSegment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('schedule_id')) {
      context.handle(
        _scheduleIdMeta,
        scheduleId.isAcceptableOrUnknown(data['schedule_id']!, _scheduleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_scheduleIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('origin_revision')) {
      context.handle(
        _originRevisionMeta,
        originRevision.isAcceptableOrUnknown(
          data['origin_revision']!,
          _originRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_originRevisionMeta);
    }
    if (data.containsKey('replaces_revision')) {
      context.handle(
        _replacesRevisionMeta,
        replacesRevision.isAcceptableOrUnknown(
          data['replaces_revision']!,
          _replacesRevisionMeta,
        ),
      );
    }
    if (data.containsKey('lower_slot')) {
      context.handle(
        _lowerSlotMeta,
        lowerSlot.isAcceptableOrUnknown(data['lower_slot']!, _lowerSlotMeta),
      );
    }
    if (data.containsKey('upper_slot')) {
      context.handle(
        _upperSlotMeta,
        upperSlot.isAcceptableOrUnknown(data['upper_slot']!, _upperSlotMeta),
      );
    }
    if (data.containsKey('active')) {
      context.handle(
        _activeMeta,
        active.isAcceptableOrUnknown(data['active']!, _activeMeta),
      );
    } else if (isInserting) {
      context.missing(_activeMeta);
    }
    if (data.containsKey('historical')) {
      context.handle(
        _historicalMeta,
        historical.isAcceptableOrUnknown(data['historical']!, _historicalMeta),
      );
    }
    if (data.containsKey('historical_device_zone')) {
      context.handle(
        _historicalDeviceZoneMeta,
        historicalDeviceZone.isAcceptableOrUnknown(
          data['historical_device_zone']!,
          _historicalDeviceZoneMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scheduleId, revision};
  @override
  ScheduleSegment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduleSegment(
      scheduleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}schedule_id'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      originRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}origin_revision'],
      )!,
      replacesRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}replaces_revision'],
      ),
      lowerSlot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lower_slot'],
      ),
      upperSlot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}upper_slot'],
      ),
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}active'],
      )!,
      historical: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}historical'],
      )!,
      historicalDeviceZone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}historical_device_zone'],
      ),
    );
  }

  @override
  ScheduleSegments createAlias(String alias) {
    return ScheduleSegments(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'CHECK(lower_slot IS NULL OR upper_slot IS NULL OR lower_slot < upper_slot)',
    'PRIMARY KEY(schedule_id, revision)',
    'FOREIGN KEY(schedule_id, revision, owner_id)REFERENCES schedule_revisions(schedule_id, revision, owner_id)ON DELETE RESTRICT',
    'FOREIGN KEY(schedule_id, origin_revision, owner_id)REFERENCES schedule_revisions(schedule_id, revision, owner_id)ON DELETE RESTRICT',
    'FOREIGN KEY(schedule_id, replaces_revision)REFERENCES schedule_segments(schedule_id, revision)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class ScheduleSegment extends DataClass implements Insertable<ScheduleSegment> {
  final String scheduleId;
  final int revision;
  final String ownerId;
  final int originRevision;
  final int? replacesRevision;
  final String? lowerSlot;
  final String? upperSlot;
  final int active;

  /// Whole-series edits freeze old nominal prefixes without creating rows.
  final int historical;
  final String? historicalDeviceZone;
  const ScheduleSegment({
    required this.scheduleId,
    required this.revision,
    required this.ownerId,
    required this.originRevision,
    this.replacesRevision,
    this.lowerSlot,
    this.upperSlot,
    required this.active,
    required this.historical,
    this.historicalDeviceZone,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['schedule_id'] = Variable<String>(scheduleId);
    map['revision'] = Variable<int>(revision);
    map['owner_id'] = Variable<String>(ownerId);
    map['origin_revision'] = Variable<int>(originRevision);
    if (!nullToAbsent || replacesRevision != null) {
      map['replaces_revision'] = Variable<int>(replacesRevision);
    }
    if (!nullToAbsent || lowerSlot != null) {
      map['lower_slot'] = Variable<String>(lowerSlot);
    }
    if (!nullToAbsent || upperSlot != null) {
      map['upper_slot'] = Variable<String>(upperSlot);
    }
    map['active'] = Variable<int>(active);
    map['historical'] = Variable<int>(historical);
    if (!nullToAbsent || historicalDeviceZone != null) {
      map['historical_device_zone'] = Variable<String>(historicalDeviceZone);
    }
    return map;
  }

  ScheduleSegmentsCompanion toCompanion(bool nullToAbsent) {
    return ScheduleSegmentsCompanion(
      scheduleId: Value(scheduleId),
      revision: Value(revision),
      ownerId: Value(ownerId),
      originRevision: Value(originRevision),
      replacesRevision: replacesRevision == null && nullToAbsent
          ? const Value.absent()
          : Value(replacesRevision),
      lowerSlot: lowerSlot == null && nullToAbsent
          ? const Value.absent()
          : Value(lowerSlot),
      upperSlot: upperSlot == null && nullToAbsent
          ? const Value.absent()
          : Value(upperSlot),
      active: Value(active),
      historical: Value(historical),
      historicalDeviceZone: historicalDeviceZone == null && nullToAbsent
          ? const Value.absent()
          : Value(historicalDeviceZone),
    );
  }

  factory ScheduleSegment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduleSegment(
      scheduleId: serializer.fromJson<String>(json['schedule_id']),
      revision: serializer.fromJson<int>(json['revision']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      originRevision: serializer.fromJson<int>(json['origin_revision']),
      replacesRevision: serializer.fromJson<int?>(json['replaces_revision']),
      lowerSlot: serializer.fromJson<String?>(json['lower_slot']),
      upperSlot: serializer.fromJson<String?>(json['upper_slot']),
      active: serializer.fromJson<int>(json['active']),
      historical: serializer.fromJson<int>(json['historical']),
      historicalDeviceZone: serializer.fromJson<String?>(
        json['historical_device_zone'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'schedule_id': serializer.toJson<String>(scheduleId),
      'revision': serializer.toJson<int>(revision),
      'owner_id': serializer.toJson<String>(ownerId),
      'origin_revision': serializer.toJson<int>(originRevision),
      'replaces_revision': serializer.toJson<int?>(replacesRevision),
      'lower_slot': serializer.toJson<String?>(lowerSlot),
      'upper_slot': serializer.toJson<String?>(upperSlot),
      'active': serializer.toJson<int>(active),
      'historical': serializer.toJson<int>(historical),
      'historical_device_zone': serializer.toJson<String?>(
        historicalDeviceZone,
      ),
    };
  }

  ScheduleSegment copyWith({
    String? scheduleId,
    int? revision,
    String? ownerId,
    int? originRevision,
    Value<int?> replacesRevision = const Value.absent(),
    Value<String?> lowerSlot = const Value.absent(),
    Value<String?> upperSlot = const Value.absent(),
    int? active,
    int? historical,
    Value<String?> historicalDeviceZone = const Value.absent(),
  }) => ScheduleSegment(
    scheduleId: scheduleId ?? this.scheduleId,
    revision: revision ?? this.revision,
    ownerId: ownerId ?? this.ownerId,
    originRevision: originRevision ?? this.originRevision,
    replacesRevision: replacesRevision.present
        ? replacesRevision.value
        : this.replacesRevision,
    lowerSlot: lowerSlot.present ? lowerSlot.value : this.lowerSlot,
    upperSlot: upperSlot.present ? upperSlot.value : this.upperSlot,
    active: active ?? this.active,
    historical: historical ?? this.historical,
    historicalDeviceZone: historicalDeviceZone.present
        ? historicalDeviceZone.value
        : this.historicalDeviceZone,
  );
  ScheduleSegment copyWithCompanion(ScheduleSegmentsCompanion data) {
    return ScheduleSegment(
      scheduleId: data.scheduleId.present
          ? data.scheduleId.value
          : this.scheduleId,
      revision: data.revision.present ? data.revision.value : this.revision,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      originRevision: data.originRevision.present
          ? data.originRevision.value
          : this.originRevision,
      replacesRevision: data.replacesRevision.present
          ? data.replacesRevision.value
          : this.replacesRevision,
      lowerSlot: data.lowerSlot.present ? data.lowerSlot.value : this.lowerSlot,
      upperSlot: data.upperSlot.present ? data.upperSlot.value : this.upperSlot,
      active: data.active.present ? data.active.value : this.active,
      historical: data.historical.present
          ? data.historical.value
          : this.historical,
      historicalDeviceZone: data.historicalDeviceZone.present
          ? data.historicalDeviceZone.value
          : this.historicalDeviceZone,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleSegment(')
          ..write('scheduleId: $scheduleId, ')
          ..write('revision: $revision, ')
          ..write('ownerId: $ownerId, ')
          ..write('originRevision: $originRevision, ')
          ..write('replacesRevision: $replacesRevision, ')
          ..write('lowerSlot: $lowerSlot, ')
          ..write('upperSlot: $upperSlot, ')
          ..write('active: $active, ')
          ..write('historical: $historical, ')
          ..write('historicalDeviceZone: $historicalDeviceZone')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    scheduleId,
    revision,
    ownerId,
    originRevision,
    replacesRevision,
    lowerSlot,
    upperSlot,
    active,
    historical,
    historicalDeviceZone,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduleSegment &&
          other.scheduleId == this.scheduleId &&
          other.revision == this.revision &&
          other.ownerId == this.ownerId &&
          other.originRevision == this.originRevision &&
          other.replacesRevision == this.replacesRevision &&
          other.lowerSlot == this.lowerSlot &&
          other.upperSlot == this.upperSlot &&
          other.active == this.active &&
          other.historical == this.historical &&
          other.historicalDeviceZone == this.historicalDeviceZone);
}

class ScheduleSegmentsCompanion extends UpdateCompanion<ScheduleSegment> {
  final Value<String> scheduleId;
  final Value<int> revision;
  final Value<String> ownerId;
  final Value<int> originRevision;
  final Value<int?> replacesRevision;
  final Value<String?> lowerSlot;
  final Value<String?> upperSlot;
  final Value<int> active;
  final Value<int> historical;
  final Value<String?> historicalDeviceZone;
  final Value<int> rowid;
  const ScheduleSegmentsCompanion({
    this.scheduleId = const Value.absent(),
    this.revision = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.originRevision = const Value.absent(),
    this.replacesRevision = const Value.absent(),
    this.lowerSlot = const Value.absent(),
    this.upperSlot = const Value.absent(),
    this.active = const Value.absent(),
    this.historical = const Value.absent(),
    this.historicalDeviceZone = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScheduleSegmentsCompanion.insert({
    required String scheduleId,
    required int revision,
    required String ownerId,
    required int originRevision,
    this.replacesRevision = const Value.absent(),
    this.lowerSlot = const Value.absent(),
    this.upperSlot = const Value.absent(),
    required int active,
    this.historical = const Value.absent(),
    this.historicalDeviceZone = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : scheduleId = Value(scheduleId),
       revision = Value(revision),
       ownerId = Value(ownerId),
       originRevision = Value(originRevision),
       active = Value(active);
  static Insertable<ScheduleSegment> custom({
    Expression<String>? scheduleId,
    Expression<int>? revision,
    Expression<String>? ownerId,
    Expression<int>? originRevision,
    Expression<int>? replacesRevision,
    Expression<String>? lowerSlot,
    Expression<String>? upperSlot,
    Expression<int>? active,
    Expression<int>? historical,
    Expression<String>? historicalDeviceZone,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scheduleId != null) 'schedule_id': scheduleId,
      if (revision != null) 'revision': revision,
      if (ownerId != null) 'owner_id': ownerId,
      if (originRevision != null) 'origin_revision': originRevision,
      if (replacesRevision != null) 'replaces_revision': replacesRevision,
      if (lowerSlot != null) 'lower_slot': lowerSlot,
      if (upperSlot != null) 'upper_slot': upperSlot,
      if (active != null) 'active': active,
      if (historical != null) 'historical': historical,
      if (historicalDeviceZone != null)
        'historical_device_zone': historicalDeviceZone,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScheduleSegmentsCompanion copyWith({
    Value<String>? scheduleId,
    Value<int>? revision,
    Value<String>? ownerId,
    Value<int>? originRevision,
    Value<int?>? replacesRevision,
    Value<String?>? lowerSlot,
    Value<String?>? upperSlot,
    Value<int>? active,
    Value<int>? historical,
    Value<String?>? historicalDeviceZone,
    Value<int>? rowid,
  }) {
    return ScheduleSegmentsCompanion(
      scheduleId: scheduleId ?? this.scheduleId,
      revision: revision ?? this.revision,
      ownerId: ownerId ?? this.ownerId,
      originRevision: originRevision ?? this.originRevision,
      replacesRevision: replacesRevision ?? this.replacesRevision,
      lowerSlot: lowerSlot ?? this.lowerSlot,
      upperSlot: upperSlot ?? this.upperSlot,
      active: active ?? this.active,
      historical: historical ?? this.historical,
      historicalDeviceZone: historicalDeviceZone ?? this.historicalDeviceZone,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scheduleId.present) {
      map['schedule_id'] = Variable<String>(scheduleId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (originRevision.present) {
      map['origin_revision'] = Variable<int>(originRevision.value);
    }
    if (replacesRevision.present) {
      map['replaces_revision'] = Variable<int>(replacesRevision.value);
    }
    if (lowerSlot.present) {
      map['lower_slot'] = Variable<String>(lowerSlot.value);
    }
    if (upperSlot.present) {
      map['upper_slot'] = Variable<String>(upperSlot.value);
    }
    if (active.present) {
      map['active'] = Variable<int>(active.value);
    }
    if (historical.present) {
      map['historical'] = Variable<int>(historical.value);
    }
    if (historicalDeviceZone.present) {
      map['historical_device_zone'] = Variable<String>(
        historicalDeviceZone.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleSegmentsCompanion(')
          ..write('scheduleId: $scheduleId, ')
          ..write('revision: $revision, ')
          ..write('ownerId: $ownerId, ')
          ..write('originRevision: $originRevision, ')
          ..write('replacesRevision: $replacesRevision, ')
          ..write('lowerSlot: $lowerSlot, ')
          ..write('upperSlot: $upperSlot, ')
          ..write('active: $active, ')
          ..write('historical: $historical, ')
          ..write('historicalDeviceZone: $historicalDeviceZone, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ScheduledOccurrences extends Table
    with TableInfo<ScheduledOccurrences, ScheduledOccurrence> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ScheduledOccurrences(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _scheduleIdMeta = const VerificationMeta(
    'scheduleId',
  );
  late final GeneratedColumn<String> scheduleId = GeneratedColumn<String>(
    'schedule_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _scheduleRevisionMeta = const VerificationMeta(
    'scheduleRevision',
  );
  late final GeneratedColumn<int> scheduleRevision = GeneratedColumn<int>(
    'schedule_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _nominalKeyMeta = const VerificationMeta(
    'nominalKey',
  );
  late final GeneratedColumn<String> nominalKey = GeneratedColumn<String>(
    'nominal_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(nominal_key) > 0)',
  );
  static const VerificationMeta _originRevisionMeta = const VerificationMeta(
    'originRevision',
  );
  late final GeneratedColumn<int> originRevision = GeneratedColumn<int>(
    'origin_revision',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _originalSlotMeta = const VerificationMeta(
    'originalSlot',
  );
  late final GeneratedColumn<String> originalSlot = GeneratedColumn<String>(
    'original_slot',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _shapeMeta = const VerificationMeta('shape');
  late final GeneratedColumn<String> shape = GeneratedColumn<String>(
    'shape',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'legacy\' CHECK (shape IN (\'legacy\', \'date\', \'point\', \'range\'))',
    defaultValue: const CustomExpression('\'legacy\''),
  );
  static const VerificationMeta _civilDayMeta = const VerificationMeta(
    'civilDay',
  );
  late final GeneratedColumn<int> civilDay = GeneratedColumn<int>(
    'civil_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _startMsMeta = const VerificationMeta(
    'startMs',
  );
  late final GeneratedColumn<int> startMs = GeneratedColumn<int>(
    'start_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _endMsMeta = const VerificationMeta('endMs');
  late final GeneratedColumn<int> endMs = GeneratedColumn<int>(
    'end_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _resolvedTimezoneMeta = const VerificationMeta(
    'resolvedTimezone',
  );
  late final GeneratedColumn<String> resolvedTimezone = GeneratedColumn<String>(
    'resolved_timezone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (status IN (\'planned\', \'completed\', \'cancelled\'))',
  );
  static const VerificationMeta _retiredMeta = const VerificationMeta(
    'retired',
  );
  late final GeneratedColumn<int> retired = GeneratedColumn<int>(
    'retired',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (retired IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _retainedMeta = const VerificationMeta(
    'retained',
  );
  late final GeneratedColumn<int> retained = GeneratedColumn<int>(
    'retained',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (retained IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _restoredExceptionVersionMeta =
      const VerificationMeta('restoredExceptionVersion');
  late final GeneratedColumn<int> restoredExceptionVersion =
      GeneratedColumn<int>(
        'restored_exception_version',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        $customConstraints:
            'NOT NULL DEFAULT 0 CHECK (restored_exception_version >= 0)',
        defaultValue: const CustomExpression('0'),
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    scheduleId,
    scheduleRevision,
    nominalKey,
    originRevision,
    originalSlot,
    shape,
    civilDay,
    startMs,
    endMs,
    resolvedTimezone,
    status,
    retired,
    retained,
    restoredExceptionVersion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scheduled_occurrences';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduledOccurrence> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('schedule_id')) {
      context.handle(
        _scheduleIdMeta,
        scheduleId.isAcceptableOrUnknown(data['schedule_id']!, _scheduleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_scheduleIdMeta);
    }
    if (data.containsKey('schedule_revision')) {
      context.handle(
        _scheduleRevisionMeta,
        scheduleRevision.isAcceptableOrUnknown(
          data['schedule_revision']!,
          _scheduleRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduleRevisionMeta);
    }
    if (data.containsKey('nominal_key')) {
      context.handle(
        _nominalKeyMeta,
        nominalKey.isAcceptableOrUnknown(data['nominal_key']!, _nominalKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_nominalKeyMeta);
    }
    if (data.containsKey('origin_revision')) {
      context.handle(
        _originRevisionMeta,
        originRevision.isAcceptableOrUnknown(
          data['origin_revision']!,
          _originRevisionMeta,
        ),
      );
    }
    if (data.containsKey('original_slot')) {
      context.handle(
        _originalSlotMeta,
        originalSlot.isAcceptableOrUnknown(
          data['original_slot']!,
          _originalSlotMeta,
        ),
      );
    }
    if (data.containsKey('shape')) {
      context.handle(
        _shapeMeta,
        shape.isAcceptableOrUnknown(data['shape']!, _shapeMeta),
      );
    }
    if (data.containsKey('civil_day')) {
      context.handle(
        _civilDayMeta,
        civilDay.isAcceptableOrUnknown(data['civil_day']!, _civilDayMeta),
      );
    }
    if (data.containsKey('start_ms')) {
      context.handle(
        _startMsMeta,
        startMs.isAcceptableOrUnknown(data['start_ms']!, _startMsMeta),
      );
    }
    if (data.containsKey('end_ms')) {
      context.handle(
        _endMsMeta,
        endMs.isAcceptableOrUnknown(data['end_ms']!, _endMsMeta),
      );
    }
    if (data.containsKey('resolved_timezone')) {
      context.handle(
        _resolvedTimezoneMeta,
        resolvedTimezone.isAcceptableOrUnknown(
          data['resolved_timezone']!,
          _resolvedTimezoneMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('retired')) {
      context.handle(
        _retiredMeta,
        retired.isAcceptableOrUnknown(data['retired']!, _retiredMeta),
      );
    }
    if (data.containsKey('retained')) {
      context.handle(
        _retainedMeta,
        retained.isAcceptableOrUnknown(data['retained']!, _retainedMeta),
      );
    }
    if (data.containsKey('restored_exception_version')) {
      context.handle(
        _restoredExceptionVersionMeta,
        restoredExceptionVersion.isAcceptableOrUnknown(
          data['restored_exception_version']!,
          _restoredExceptionVersionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {scheduleId, nominalKey},
    {scheduleId, originRevision, originalSlot},
    {id, ownerId},
    {scheduleId, nominalKey, ownerId},
  ];
  @override
  ScheduledOccurrence map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduledOccurrence(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      scheduleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}schedule_id'],
      )!,
      scheduleRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}schedule_revision'],
      )!,
      nominalKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nominal_key'],
      )!,
      originRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}origin_revision'],
      ),
      originalSlot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_slot'],
      ),
      shape: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shape'],
      )!,
      civilDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}civil_day'],
      ),
      startMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_ms'],
      ),
      endMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_ms'],
      ),
      resolvedTimezone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resolved_timezone'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      retired: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retired'],
      )!,
      retained: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retained'],
      )!,
      restoredExceptionVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}restored_exception_version'],
      )!,
    );
  }

  @override
  ScheduledOccurrences createAlias(String alias) {
    return ScheduledOccurrences(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'CHECK(retired = 0 OR retained = 0)',
    'CHECK((shape = \'legacy\' AND origin_revision IS NULL AND original_slot IS NULL AND civil_day IS NULL)OR(shape != \'legacy\' AND origin_revision IS NOT NULL AND original_slot IS NOT NULL AND civil_day IS NOT NULL))',
    'CHECK(CASE shape WHEN \'date\' THEN start_ms IS NULL AND end_ms IS NULL AND resolved_timezone IS NULL WHEN \'point\' THEN start_ms IS NOT NULL AND end_ms IS NULL AND resolved_timezone IS NOT NULL WHEN \'range\' THEN start_ms IS NOT NULL AND end_ms IS NOT NULL AND end_ms > start_ms AND resolved_timezone IS NOT NULL ELSE start_ms IS NOT NULL AND resolved_timezone IS NOT NULL AND(end_ms IS NULL OR end_ms >= start_ms)END)',
    'UNIQUE(schedule_id, nominal_key)',
    'UNIQUE(schedule_id, origin_revision, original_slot)',
    'UNIQUE(id, owner_id)',
    'UNIQUE(schedule_id, nominal_key, owner_id)',
    'FOREIGN KEY(schedule_id, schedule_revision, owner_id)REFERENCES schedule_revisions(schedule_id, revision, owner_id)ON DELETE RESTRICT',
    'FOREIGN KEY(schedule_id, origin_revision, owner_id)REFERENCES schedule_revisions(schedule_id, revision, owner_id)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class ScheduledOccurrence extends DataClass
    implements Insertable<ScheduledOccurrence> {
  final String id;
  final String ownerId;
  final String scheduleId;
  final int scheduleRevision;
  final String nominalKey;
  final int? originRevision;
  final String? originalSlot;
  final String shape;
  final int? civilDay;
  final int? startMs;
  final int? endMs;
  final String? resolvedTimezone;
  final String status;
  final int retired;
  final int retained;

  /// The last restore advances the exception token even with no active row.
  final int restoredExceptionVersion;
  const ScheduledOccurrence({
    required this.id,
    required this.ownerId,
    required this.scheduleId,
    required this.scheduleRevision,
    required this.nominalKey,
    this.originRevision,
    this.originalSlot,
    required this.shape,
    this.civilDay,
    this.startMs,
    this.endMs,
    this.resolvedTimezone,
    required this.status,
    required this.retired,
    required this.retained,
    required this.restoredExceptionVersion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['schedule_id'] = Variable<String>(scheduleId);
    map['schedule_revision'] = Variable<int>(scheduleRevision);
    map['nominal_key'] = Variable<String>(nominalKey);
    if (!nullToAbsent || originRevision != null) {
      map['origin_revision'] = Variable<int>(originRevision);
    }
    if (!nullToAbsent || originalSlot != null) {
      map['original_slot'] = Variable<String>(originalSlot);
    }
    map['shape'] = Variable<String>(shape);
    if (!nullToAbsent || civilDay != null) {
      map['civil_day'] = Variable<int>(civilDay);
    }
    if (!nullToAbsent || startMs != null) {
      map['start_ms'] = Variable<int>(startMs);
    }
    if (!nullToAbsent || endMs != null) {
      map['end_ms'] = Variable<int>(endMs);
    }
    if (!nullToAbsent || resolvedTimezone != null) {
      map['resolved_timezone'] = Variable<String>(resolvedTimezone);
    }
    map['status'] = Variable<String>(status);
    map['retired'] = Variable<int>(retired);
    map['retained'] = Variable<int>(retained);
    map['restored_exception_version'] = Variable<int>(restoredExceptionVersion);
    return map;
  }

  ScheduledOccurrencesCompanion toCompanion(bool nullToAbsent) {
    return ScheduledOccurrencesCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      scheduleId: Value(scheduleId),
      scheduleRevision: Value(scheduleRevision),
      nominalKey: Value(nominalKey),
      originRevision: originRevision == null && nullToAbsent
          ? const Value.absent()
          : Value(originRevision),
      originalSlot: originalSlot == null && nullToAbsent
          ? const Value.absent()
          : Value(originalSlot),
      shape: Value(shape),
      civilDay: civilDay == null && nullToAbsent
          ? const Value.absent()
          : Value(civilDay),
      startMs: startMs == null && nullToAbsent
          ? const Value.absent()
          : Value(startMs),
      endMs: endMs == null && nullToAbsent
          ? const Value.absent()
          : Value(endMs),
      resolvedTimezone: resolvedTimezone == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedTimezone),
      status: Value(status),
      retired: Value(retired),
      retained: Value(retained),
      restoredExceptionVersion: Value(restoredExceptionVersion),
    );
  }

  factory ScheduledOccurrence.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduledOccurrence(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      scheduleId: serializer.fromJson<String>(json['schedule_id']),
      scheduleRevision: serializer.fromJson<int>(json['schedule_revision']),
      nominalKey: serializer.fromJson<String>(json['nominal_key']),
      originRevision: serializer.fromJson<int?>(json['origin_revision']),
      originalSlot: serializer.fromJson<String?>(json['original_slot']),
      shape: serializer.fromJson<String>(json['shape']),
      civilDay: serializer.fromJson<int?>(json['civil_day']),
      startMs: serializer.fromJson<int?>(json['start_ms']),
      endMs: serializer.fromJson<int?>(json['end_ms']),
      resolvedTimezone: serializer.fromJson<String?>(json['resolved_timezone']),
      status: serializer.fromJson<String>(json['status']),
      retired: serializer.fromJson<int>(json['retired']),
      retained: serializer.fromJson<int>(json['retained']),
      restoredExceptionVersion: serializer.fromJson<int>(
        json['restored_exception_version'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'schedule_id': serializer.toJson<String>(scheduleId),
      'schedule_revision': serializer.toJson<int>(scheduleRevision),
      'nominal_key': serializer.toJson<String>(nominalKey),
      'origin_revision': serializer.toJson<int?>(originRevision),
      'original_slot': serializer.toJson<String?>(originalSlot),
      'shape': serializer.toJson<String>(shape),
      'civil_day': serializer.toJson<int?>(civilDay),
      'start_ms': serializer.toJson<int?>(startMs),
      'end_ms': serializer.toJson<int?>(endMs),
      'resolved_timezone': serializer.toJson<String?>(resolvedTimezone),
      'status': serializer.toJson<String>(status),
      'retired': serializer.toJson<int>(retired),
      'retained': serializer.toJson<int>(retained),
      'restored_exception_version': serializer.toJson<int>(
        restoredExceptionVersion,
      ),
    };
  }

  ScheduledOccurrence copyWith({
    String? id,
    String? ownerId,
    String? scheduleId,
    int? scheduleRevision,
    String? nominalKey,
    Value<int?> originRevision = const Value.absent(),
    Value<String?> originalSlot = const Value.absent(),
    String? shape,
    Value<int?> civilDay = const Value.absent(),
    Value<int?> startMs = const Value.absent(),
    Value<int?> endMs = const Value.absent(),
    Value<String?> resolvedTimezone = const Value.absent(),
    String? status,
    int? retired,
    int? retained,
    int? restoredExceptionVersion,
  }) => ScheduledOccurrence(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    scheduleId: scheduleId ?? this.scheduleId,
    scheduleRevision: scheduleRevision ?? this.scheduleRevision,
    nominalKey: nominalKey ?? this.nominalKey,
    originRevision: originRevision.present
        ? originRevision.value
        : this.originRevision,
    originalSlot: originalSlot.present ? originalSlot.value : this.originalSlot,
    shape: shape ?? this.shape,
    civilDay: civilDay.present ? civilDay.value : this.civilDay,
    startMs: startMs.present ? startMs.value : this.startMs,
    endMs: endMs.present ? endMs.value : this.endMs,
    resolvedTimezone: resolvedTimezone.present
        ? resolvedTimezone.value
        : this.resolvedTimezone,
    status: status ?? this.status,
    retired: retired ?? this.retired,
    retained: retained ?? this.retained,
    restoredExceptionVersion:
        restoredExceptionVersion ?? this.restoredExceptionVersion,
  );
  ScheduledOccurrence copyWithCompanion(ScheduledOccurrencesCompanion data) {
    return ScheduledOccurrence(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      scheduleId: data.scheduleId.present
          ? data.scheduleId.value
          : this.scheduleId,
      scheduleRevision: data.scheduleRevision.present
          ? data.scheduleRevision.value
          : this.scheduleRevision,
      nominalKey: data.nominalKey.present
          ? data.nominalKey.value
          : this.nominalKey,
      originRevision: data.originRevision.present
          ? data.originRevision.value
          : this.originRevision,
      originalSlot: data.originalSlot.present
          ? data.originalSlot.value
          : this.originalSlot,
      shape: data.shape.present ? data.shape.value : this.shape,
      civilDay: data.civilDay.present ? data.civilDay.value : this.civilDay,
      startMs: data.startMs.present ? data.startMs.value : this.startMs,
      endMs: data.endMs.present ? data.endMs.value : this.endMs,
      resolvedTimezone: data.resolvedTimezone.present
          ? data.resolvedTimezone.value
          : this.resolvedTimezone,
      status: data.status.present ? data.status.value : this.status,
      retired: data.retired.present ? data.retired.value : this.retired,
      retained: data.retained.present ? data.retained.value : this.retained,
      restoredExceptionVersion: data.restoredExceptionVersion.present
          ? data.restoredExceptionVersion.value
          : this.restoredExceptionVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledOccurrence(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('scheduleId: $scheduleId, ')
          ..write('scheduleRevision: $scheduleRevision, ')
          ..write('nominalKey: $nominalKey, ')
          ..write('originRevision: $originRevision, ')
          ..write('originalSlot: $originalSlot, ')
          ..write('shape: $shape, ')
          ..write('civilDay: $civilDay, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('resolvedTimezone: $resolvedTimezone, ')
          ..write('status: $status, ')
          ..write('retired: $retired, ')
          ..write('retained: $retained, ')
          ..write('restoredExceptionVersion: $restoredExceptionVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    scheduleId,
    scheduleRevision,
    nominalKey,
    originRevision,
    originalSlot,
    shape,
    civilDay,
    startMs,
    endMs,
    resolvedTimezone,
    status,
    retired,
    retained,
    restoredExceptionVersion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduledOccurrence &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.scheduleId == this.scheduleId &&
          other.scheduleRevision == this.scheduleRevision &&
          other.nominalKey == this.nominalKey &&
          other.originRevision == this.originRevision &&
          other.originalSlot == this.originalSlot &&
          other.shape == this.shape &&
          other.civilDay == this.civilDay &&
          other.startMs == this.startMs &&
          other.endMs == this.endMs &&
          other.resolvedTimezone == this.resolvedTimezone &&
          other.status == this.status &&
          other.retired == this.retired &&
          other.retained == this.retained &&
          other.restoredExceptionVersion == this.restoredExceptionVersion);
}

class ScheduledOccurrencesCompanion
    extends UpdateCompanion<ScheduledOccurrence> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> scheduleId;
  final Value<int> scheduleRevision;
  final Value<String> nominalKey;
  final Value<int?> originRevision;
  final Value<String?> originalSlot;
  final Value<String> shape;
  final Value<int?> civilDay;
  final Value<int?> startMs;
  final Value<int?> endMs;
  final Value<String?> resolvedTimezone;
  final Value<String> status;
  final Value<int> retired;
  final Value<int> retained;
  final Value<int> restoredExceptionVersion;
  final Value<int> rowid;
  const ScheduledOccurrencesCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.scheduleId = const Value.absent(),
    this.scheduleRevision = const Value.absent(),
    this.nominalKey = const Value.absent(),
    this.originRevision = const Value.absent(),
    this.originalSlot = const Value.absent(),
    this.shape = const Value.absent(),
    this.civilDay = const Value.absent(),
    this.startMs = const Value.absent(),
    this.endMs = const Value.absent(),
    this.resolvedTimezone = const Value.absent(),
    this.status = const Value.absent(),
    this.retired = const Value.absent(),
    this.retained = const Value.absent(),
    this.restoredExceptionVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScheduledOccurrencesCompanion.insert({
    required String id,
    required String ownerId,
    required String scheduleId,
    required int scheduleRevision,
    required String nominalKey,
    this.originRevision = const Value.absent(),
    this.originalSlot = const Value.absent(),
    this.shape = const Value.absent(),
    this.civilDay = const Value.absent(),
    this.startMs = const Value.absent(),
    this.endMs = const Value.absent(),
    this.resolvedTimezone = const Value.absent(),
    required String status,
    this.retired = const Value.absent(),
    this.retained = const Value.absent(),
    this.restoredExceptionVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       scheduleId = Value(scheduleId),
       scheduleRevision = Value(scheduleRevision),
       nominalKey = Value(nominalKey),
       status = Value(status);
  static Insertable<ScheduledOccurrence> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? scheduleId,
    Expression<int>? scheduleRevision,
    Expression<String>? nominalKey,
    Expression<int>? originRevision,
    Expression<String>? originalSlot,
    Expression<String>? shape,
    Expression<int>? civilDay,
    Expression<int>? startMs,
    Expression<int>? endMs,
    Expression<String>? resolvedTimezone,
    Expression<String>? status,
    Expression<int>? retired,
    Expression<int>? retained,
    Expression<int>? restoredExceptionVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (scheduleId != null) 'schedule_id': scheduleId,
      if (scheduleRevision != null) 'schedule_revision': scheduleRevision,
      if (nominalKey != null) 'nominal_key': nominalKey,
      if (originRevision != null) 'origin_revision': originRevision,
      if (originalSlot != null) 'original_slot': originalSlot,
      if (shape != null) 'shape': shape,
      if (civilDay != null) 'civil_day': civilDay,
      if (startMs != null) 'start_ms': startMs,
      if (endMs != null) 'end_ms': endMs,
      if (resolvedTimezone != null) 'resolved_timezone': resolvedTimezone,
      if (status != null) 'status': status,
      if (retired != null) 'retired': retired,
      if (retained != null) 'retained': retained,
      if (restoredExceptionVersion != null)
        'restored_exception_version': restoredExceptionVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScheduledOccurrencesCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? scheduleId,
    Value<int>? scheduleRevision,
    Value<String>? nominalKey,
    Value<int?>? originRevision,
    Value<String?>? originalSlot,
    Value<String>? shape,
    Value<int?>? civilDay,
    Value<int?>? startMs,
    Value<int?>? endMs,
    Value<String?>? resolvedTimezone,
    Value<String>? status,
    Value<int>? retired,
    Value<int>? retained,
    Value<int>? restoredExceptionVersion,
    Value<int>? rowid,
  }) {
    return ScheduledOccurrencesCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      scheduleId: scheduleId ?? this.scheduleId,
      scheduleRevision: scheduleRevision ?? this.scheduleRevision,
      nominalKey: nominalKey ?? this.nominalKey,
      originRevision: originRevision ?? this.originRevision,
      originalSlot: originalSlot ?? this.originalSlot,
      shape: shape ?? this.shape,
      civilDay: civilDay ?? this.civilDay,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
      resolvedTimezone: resolvedTimezone ?? this.resolvedTimezone,
      status: status ?? this.status,
      retired: retired ?? this.retired,
      retained: retained ?? this.retained,
      restoredExceptionVersion:
          restoredExceptionVersion ?? this.restoredExceptionVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (scheduleId.present) {
      map['schedule_id'] = Variable<String>(scheduleId.value);
    }
    if (scheduleRevision.present) {
      map['schedule_revision'] = Variable<int>(scheduleRevision.value);
    }
    if (nominalKey.present) {
      map['nominal_key'] = Variable<String>(nominalKey.value);
    }
    if (originRevision.present) {
      map['origin_revision'] = Variable<int>(originRevision.value);
    }
    if (originalSlot.present) {
      map['original_slot'] = Variable<String>(originalSlot.value);
    }
    if (shape.present) {
      map['shape'] = Variable<String>(shape.value);
    }
    if (civilDay.present) {
      map['civil_day'] = Variable<int>(civilDay.value);
    }
    if (startMs.present) {
      map['start_ms'] = Variable<int>(startMs.value);
    }
    if (endMs.present) {
      map['end_ms'] = Variable<int>(endMs.value);
    }
    if (resolvedTimezone.present) {
      map['resolved_timezone'] = Variable<String>(resolvedTimezone.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (retired.present) {
      map['retired'] = Variable<int>(retired.value);
    }
    if (retained.present) {
      map['retained'] = Variable<int>(retained.value);
    }
    if (restoredExceptionVersion.present) {
      map['restored_exception_version'] = Variable<int>(
        restoredExceptionVersion.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledOccurrencesCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('scheduleId: $scheduleId, ')
          ..write('scheduleRevision: $scheduleRevision, ')
          ..write('nominalKey: $nominalKey, ')
          ..write('originRevision: $originRevision, ')
          ..write('originalSlot: $originalSlot, ')
          ..write('shape: $shape, ')
          ..write('civilDay: $civilDay, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('resolvedTimezone: $resolvedTimezone, ')
          ..write('status: $status, ')
          ..write('retired: $retired, ')
          ..write('retained: $retained, ')
          ..write('restoredExceptionVersion: $restoredExceptionVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ScheduleExceptions extends Table
    with TableInfo<ScheduleExceptions, ScheduleException> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ScheduleExceptions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scheduleIdMeta = const VerificationMeta(
    'scheduleId',
  );
  late final GeneratedColumn<String> scheduleId = GeneratedColumn<String>(
    'schedule_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _nominalKeyMeta = const VerificationMeta(
    'nominalKey',
  );
  late final GeneratedColumn<String> nominalKey = GeneratedColumn<String>(
    'nominal_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (version > 0)',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (kind IN (\'skip\', \'move\'))',
  );
  static const VerificationMeta _replacementDateMeta = const VerificationMeta(
    'replacementDate',
  );
  late final GeneratedColumn<String> replacementDate = GeneratedColumn<String>(
    'replacement_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _replacementCalendarMeta =
      const VerificationMeta('replacementCalendar');
  late final GeneratedColumn<String> replacementCalendar =
      GeneratedColumn<String>(
        'replacement_calendar',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints:
            'CHECK (replacement_calendar IN (\'gregorian\', \'jalali\'))',
      );
  static const VerificationMeta _minuteOfDayMeta = const VerificationMeta(
    'minuteOfDay',
  );
  late final GeneratedColumn<int> minuteOfDay = GeneratedColumn<int>(
    'minute_of_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (minute_of_day BETWEEN 0 AND 1439)',
  );
  static const VerificationMeta _endMinuteMeta = const VerificationMeta(
    'endMinute',
  );
  late final GeneratedColumn<int> endMinute = GeneratedColumn<int>(
    'end_minute',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (end_minute BETWEEN 0 AND 1439)',
  );
  static const VerificationMeta _endDayOffsetMeta = const VerificationMeta(
    'endDayOffset',
  );
  late final GeneratedColumn<int> endDayOffset = GeneratedColumn<int>(
    'end_day_offset',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (end_day_offset IN (0, 1))',
  );
  static const VerificationMeta _timezoneModeMeta = const VerificationMeta(
    'timezoneMode',
  );
  late final GeneratedColumn<String> timezoneMode = GeneratedColumn<String>(
    'timezone_mode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (timezone_mode IN (\'fixed\', \'device\'))',
  );
  static const VerificationMeta _timezoneIdMeta = const VerificationMeta(
    'timezoneId',
  );
  late final GeneratedColumn<String> timezoneId = GeneratedColumn<String>(
    'timezone_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    scheduleId,
    nominalKey,
    ownerId,
    version,
    kind,
    replacementDate,
    replacementCalendar,
    minuteOfDay,
    endMinute,
    endDayOffset,
    timezoneMode,
    timezoneId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'schedule_exceptions';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduleException> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('schedule_id')) {
      context.handle(
        _scheduleIdMeta,
        scheduleId.isAcceptableOrUnknown(data['schedule_id']!, _scheduleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_scheduleIdMeta);
    }
    if (data.containsKey('nominal_key')) {
      context.handle(
        _nominalKeyMeta,
        nominalKey.isAcceptableOrUnknown(data['nominal_key']!, _nominalKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_nominalKeyMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('replacement_date')) {
      context.handle(
        _replacementDateMeta,
        replacementDate.isAcceptableOrUnknown(
          data['replacement_date']!,
          _replacementDateMeta,
        ),
      );
    }
    if (data.containsKey('replacement_calendar')) {
      context.handle(
        _replacementCalendarMeta,
        replacementCalendar.isAcceptableOrUnknown(
          data['replacement_calendar']!,
          _replacementCalendarMeta,
        ),
      );
    }
    if (data.containsKey('minute_of_day')) {
      context.handle(
        _minuteOfDayMeta,
        minuteOfDay.isAcceptableOrUnknown(
          data['minute_of_day']!,
          _minuteOfDayMeta,
        ),
      );
    }
    if (data.containsKey('end_minute')) {
      context.handle(
        _endMinuteMeta,
        endMinute.isAcceptableOrUnknown(data['end_minute']!, _endMinuteMeta),
      );
    }
    if (data.containsKey('end_day_offset')) {
      context.handle(
        _endDayOffsetMeta,
        endDayOffset.isAcceptableOrUnknown(
          data['end_day_offset']!,
          _endDayOffsetMeta,
        ),
      );
    }
    if (data.containsKey('timezone_mode')) {
      context.handle(
        _timezoneModeMeta,
        timezoneMode.isAcceptableOrUnknown(
          data['timezone_mode']!,
          _timezoneModeMeta,
        ),
      );
    }
    if (data.containsKey('timezone_id')) {
      context.handle(
        _timezoneIdMeta,
        timezoneId.isAcceptableOrUnknown(data['timezone_id']!, _timezoneIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scheduleId, nominalKey};
  @override
  ScheduleException map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduleException(
      scheduleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}schedule_id'],
      )!,
      nominalKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nominal_key'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      replacementDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}replacement_date'],
      ),
      replacementCalendar: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}replacement_calendar'],
      ),
      minuteOfDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minute_of_day'],
      ),
      endMinute: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_minute'],
      ),
      endDayOffset: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_day_offset'],
      ),
      timezoneMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}timezone_mode'],
      ),
      timezoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}timezone_id'],
      ),
    );
  }

  @override
  ScheduleExceptions createAlias(String alias) {
    return ScheduleExceptions(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'CHECK((kind = \'move\')=(replacement_date IS NOT NULL))',
    'CHECK((replacement_date IS NULL)=(replacement_calendar IS NULL))',
    'CHECK((minute_of_day IS NULL)=(timezone_mode IS NULL))',
    'CHECK(replacement_date IS NOT NULL OR minute_of_day IS NULL)',
    'CHECK(CASE WHEN timezone_mode = \'fixed\' THEN timezone_id IS NOT NULL ELSE timezone_id IS NULL END)',
    'CHECK((end_minute IS NULL AND end_day_offset IS NULL)OR(end_minute IS NOT NULL AND end_day_offset IS NOT NULL AND minute_of_day IS NOT NULL AND end_minute + end_day_offset * 1440 > minute_of_day))',
    'PRIMARY KEY(schedule_id, nominal_key)',
    'FOREIGN KEY(schedule_id, nominal_key, owner_id)REFERENCES scheduled_occurrences(schedule_id, nominal_key, owner_id)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class ScheduleException extends DataClass
    implements Insertable<ScheduleException> {
  final String scheduleId;
  final String nominalKey;
  final String ownerId;
  final int version;
  final String kind;
  final String? replacementDate;
  final String? replacementCalendar;
  final int? minuteOfDay;
  final int? endMinute;
  final int? endDayOffset;
  final String? timezoneMode;
  final String? timezoneId;
  const ScheduleException({
    required this.scheduleId,
    required this.nominalKey,
    required this.ownerId,
    required this.version,
    required this.kind,
    this.replacementDate,
    this.replacementCalendar,
    this.minuteOfDay,
    this.endMinute,
    this.endDayOffset,
    this.timezoneMode,
    this.timezoneId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['schedule_id'] = Variable<String>(scheduleId);
    map['nominal_key'] = Variable<String>(nominalKey);
    map['owner_id'] = Variable<String>(ownerId);
    map['version'] = Variable<int>(version);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || replacementDate != null) {
      map['replacement_date'] = Variable<String>(replacementDate);
    }
    if (!nullToAbsent || replacementCalendar != null) {
      map['replacement_calendar'] = Variable<String>(replacementCalendar);
    }
    if (!nullToAbsent || minuteOfDay != null) {
      map['minute_of_day'] = Variable<int>(minuteOfDay);
    }
    if (!nullToAbsent || endMinute != null) {
      map['end_minute'] = Variable<int>(endMinute);
    }
    if (!nullToAbsent || endDayOffset != null) {
      map['end_day_offset'] = Variable<int>(endDayOffset);
    }
    if (!nullToAbsent || timezoneMode != null) {
      map['timezone_mode'] = Variable<String>(timezoneMode);
    }
    if (!nullToAbsent || timezoneId != null) {
      map['timezone_id'] = Variable<String>(timezoneId);
    }
    return map;
  }

  ScheduleExceptionsCompanion toCompanion(bool nullToAbsent) {
    return ScheduleExceptionsCompanion(
      scheduleId: Value(scheduleId),
      nominalKey: Value(nominalKey),
      ownerId: Value(ownerId),
      version: Value(version),
      kind: Value(kind),
      replacementDate: replacementDate == null && nullToAbsent
          ? const Value.absent()
          : Value(replacementDate),
      replacementCalendar: replacementCalendar == null && nullToAbsent
          ? const Value.absent()
          : Value(replacementCalendar),
      minuteOfDay: minuteOfDay == null && nullToAbsent
          ? const Value.absent()
          : Value(minuteOfDay),
      endMinute: endMinute == null && nullToAbsent
          ? const Value.absent()
          : Value(endMinute),
      endDayOffset: endDayOffset == null && nullToAbsent
          ? const Value.absent()
          : Value(endDayOffset),
      timezoneMode: timezoneMode == null && nullToAbsent
          ? const Value.absent()
          : Value(timezoneMode),
      timezoneId: timezoneId == null && nullToAbsent
          ? const Value.absent()
          : Value(timezoneId),
    );
  }

  factory ScheduleException.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduleException(
      scheduleId: serializer.fromJson<String>(json['schedule_id']),
      nominalKey: serializer.fromJson<String>(json['nominal_key']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      version: serializer.fromJson<int>(json['version']),
      kind: serializer.fromJson<String>(json['kind']),
      replacementDate: serializer.fromJson<String?>(json['replacement_date']),
      replacementCalendar: serializer.fromJson<String?>(
        json['replacement_calendar'],
      ),
      minuteOfDay: serializer.fromJson<int?>(json['minute_of_day']),
      endMinute: serializer.fromJson<int?>(json['end_minute']),
      endDayOffset: serializer.fromJson<int?>(json['end_day_offset']),
      timezoneMode: serializer.fromJson<String?>(json['timezone_mode']),
      timezoneId: serializer.fromJson<String?>(json['timezone_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'schedule_id': serializer.toJson<String>(scheduleId),
      'nominal_key': serializer.toJson<String>(nominalKey),
      'owner_id': serializer.toJson<String>(ownerId),
      'version': serializer.toJson<int>(version),
      'kind': serializer.toJson<String>(kind),
      'replacement_date': serializer.toJson<String?>(replacementDate),
      'replacement_calendar': serializer.toJson<String?>(replacementCalendar),
      'minute_of_day': serializer.toJson<int?>(minuteOfDay),
      'end_minute': serializer.toJson<int?>(endMinute),
      'end_day_offset': serializer.toJson<int?>(endDayOffset),
      'timezone_mode': serializer.toJson<String?>(timezoneMode),
      'timezone_id': serializer.toJson<String?>(timezoneId),
    };
  }

  ScheduleException copyWith({
    String? scheduleId,
    String? nominalKey,
    String? ownerId,
    int? version,
    String? kind,
    Value<String?> replacementDate = const Value.absent(),
    Value<String?> replacementCalendar = const Value.absent(),
    Value<int?> minuteOfDay = const Value.absent(),
    Value<int?> endMinute = const Value.absent(),
    Value<int?> endDayOffset = const Value.absent(),
    Value<String?> timezoneMode = const Value.absent(),
    Value<String?> timezoneId = const Value.absent(),
  }) => ScheduleException(
    scheduleId: scheduleId ?? this.scheduleId,
    nominalKey: nominalKey ?? this.nominalKey,
    ownerId: ownerId ?? this.ownerId,
    version: version ?? this.version,
    kind: kind ?? this.kind,
    replacementDate: replacementDate.present
        ? replacementDate.value
        : this.replacementDate,
    replacementCalendar: replacementCalendar.present
        ? replacementCalendar.value
        : this.replacementCalendar,
    minuteOfDay: minuteOfDay.present ? minuteOfDay.value : this.minuteOfDay,
    endMinute: endMinute.present ? endMinute.value : this.endMinute,
    endDayOffset: endDayOffset.present ? endDayOffset.value : this.endDayOffset,
    timezoneMode: timezoneMode.present ? timezoneMode.value : this.timezoneMode,
    timezoneId: timezoneId.present ? timezoneId.value : this.timezoneId,
  );
  ScheduleException copyWithCompanion(ScheduleExceptionsCompanion data) {
    return ScheduleException(
      scheduleId: data.scheduleId.present
          ? data.scheduleId.value
          : this.scheduleId,
      nominalKey: data.nominalKey.present
          ? data.nominalKey.value
          : this.nominalKey,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      version: data.version.present ? data.version.value : this.version,
      kind: data.kind.present ? data.kind.value : this.kind,
      replacementDate: data.replacementDate.present
          ? data.replacementDate.value
          : this.replacementDate,
      replacementCalendar: data.replacementCalendar.present
          ? data.replacementCalendar.value
          : this.replacementCalendar,
      minuteOfDay: data.minuteOfDay.present
          ? data.minuteOfDay.value
          : this.minuteOfDay,
      endMinute: data.endMinute.present ? data.endMinute.value : this.endMinute,
      endDayOffset: data.endDayOffset.present
          ? data.endDayOffset.value
          : this.endDayOffset,
      timezoneMode: data.timezoneMode.present
          ? data.timezoneMode.value
          : this.timezoneMode,
      timezoneId: data.timezoneId.present
          ? data.timezoneId.value
          : this.timezoneId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleException(')
          ..write('scheduleId: $scheduleId, ')
          ..write('nominalKey: $nominalKey, ')
          ..write('ownerId: $ownerId, ')
          ..write('version: $version, ')
          ..write('kind: $kind, ')
          ..write('replacementDate: $replacementDate, ')
          ..write('replacementCalendar: $replacementCalendar, ')
          ..write('minuteOfDay: $minuteOfDay, ')
          ..write('endMinute: $endMinute, ')
          ..write('endDayOffset: $endDayOffset, ')
          ..write('timezoneMode: $timezoneMode, ')
          ..write('timezoneId: $timezoneId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    scheduleId,
    nominalKey,
    ownerId,
    version,
    kind,
    replacementDate,
    replacementCalendar,
    minuteOfDay,
    endMinute,
    endDayOffset,
    timezoneMode,
    timezoneId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduleException &&
          other.scheduleId == this.scheduleId &&
          other.nominalKey == this.nominalKey &&
          other.ownerId == this.ownerId &&
          other.version == this.version &&
          other.kind == this.kind &&
          other.replacementDate == this.replacementDate &&
          other.replacementCalendar == this.replacementCalendar &&
          other.minuteOfDay == this.minuteOfDay &&
          other.endMinute == this.endMinute &&
          other.endDayOffset == this.endDayOffset &&
          other.timezoneMode == this.timezoneMode &&
          other.timezoneId == this.timezoneId);
}

class ScheduleExceptionsCompanion extends UpdateCompanion<ScheduleException> {
  final Value<String> scheduleId;
  final Value<String> nominalKey;
  final Value<String> ownerId;
  final Value<int> version;
  final Value<String> kind;
  final Value<String?> replacementDate;
  final Value<String?> replacementCalendar;
  final Value<int?> minuteOfDay;
  final Value<int?> endMinute;
  final Value<int?> endDayOffset;
  final Value<String?> timezoneMode;
  final Value<String?> timezoneId;
  final Value<int> rowid;
  const ScheduleExceptionsCompanion({
    this.scheduleId = const Value.absent(),
    this.nominalKey = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.version = const Value.absent(),
    this.kind = const Value.absent(),
    this.replacementDate = const Value.absent(),
    this.replacementCalendar = const Value.absent(),
    this.minuteOfDay = const Value.absent(),
    this.endMinute = const Value.absent(),
    this.endDayOffset = const Value.absent(),
    this.timezoneMode = const Value.absent(),
    this.timezoneId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScheduleExceptionsCompanion.insert({
    required String scheduleId,
    required String nominalKey,
    required String ownerId,
    required int version,
    required String kind,
    this.replacementDate = const Value.absent(),
    this.replacementCalendar = const Value.absent(),
    this.minuteOfDay = const Value.absent(),
    this.endMinute = const Value.absent(),
    this.endDayOffset = const Value.absent(),
    this.timezoneMode = const Value.absent(),
    this.timezoneId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : scheduleId = Value(scheduleId),
       nominalKey = Value(nominalKey),
       ownerId = Value(ownerId),
       version = Value(version),
       kind = Value(kind);
  static Insertable<ScheduleException> custom({
    Expression<String>? scheduleId,
    Expression<String>? nominalKey,
    Expression<String>? ownerId,
    Expression<int>? version,
    Expression<String>? kind,
    Expression<String>? replacementDate,
    Expression<String>? replacementCalendar,
    Expression<int>? minuteOfDay,
    Expression<int>? endMinute,
    Expression<int>? endDayOffset,
    Expression<String>? timezoneMode,
    Expression<String>? timezoneId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scheduleId != null) 'schedule_id': scheduleId,
      if (nominalKey != null) 'nominal_key': nominalKey,
      if (ownerId != null) 'owner_id': ownerId,
      if (version != null) 'version': version,
      if (kind != null) 'kind': kind,
      if (replacementDate != null) 'replacement_date': replacementDate,
      if (replacementCalendar != null)
        'replacement_calendar': replacementCalendar,
      if (minuteOfDay != null) 'minute_of_day': minuteOfDay,
      if (endMinute != null) 'end_minute': endMinute,
      if (endDayOffset != null) 'end_day_offset': endDayOffset,
      if (timezoneMode != null) 'timezone_mode': timezoneMode,
      if (timezoneId != null) 'timezone_id': timezoneId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScheduleExceptionsCompanion copyWith({
    Value<String>? scheduleId,
    Value<String>? nominalKey,
    Value<String>? ownerId,
    Value<int>? version,
    Value<String>? kind,
    Value<String?>? replacementDate,
    Value<String?>? replacementCalendar,
    Value<int?>? minuteOfDay,
    Value<int?>? endMinute,
    Value<int?>? endDayOffset,
    Value<String?>? timezoneMode,
    Value<String?>? timezoneId,
    Value<int>? rowid,
  }) {
    return ScheduleExceptionsCompanion(
      scheduleId: scheduleId ?? this.scheduleId,
      nominalKey: nominalKey ?? this.nominalKey,
      ownerId: ownerId ?? this.ownerId,
      version: version ?? this.version,
      kind: kind ?? this.kind,
      replacementDate: replacementDate ?? this.replacementDate,
      replacementCalendar: replacementCalendar ?? this.replacementCalendar,
      minuteOfDay: minuteOfDay ?? this.minuteOfDay,
      endMinute: endMinute ?? this.endMinute,
      endDayOffset: endDayOffset ?? this.endDayOffset,
      timezoneMode: timezoneMode ?? this.timezoneMode,
      timezoneId: timezoneId ?? this.timezoneId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scheduleId.present) {
      map['schedule_id'] = Variable<String>(scheduleId.value);
    }
    if (nominalKey.present) {
      map['nominal_key'] = Variable<String>(nominalKey.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (replacementDate.present) {
      map['replacement_date'] = Variable<String>(replacementDate.value);
    }
    if (replacementCalendar.present) {
      map['replacement_calendar'] = Variable<String>(replacementCalendar.value);
    }
    if (minuteOfDay.present) {
      map['minute_of_day'] = Variable<int>(minuteOfDay.value);
    }
    if (endMinute.present) {
      map['end_minute'] = Variable<int>(endMinute.value);
    }
    if (endDayOffset.present) {
      map['end_day_offset'] = Variable<int>(endDayOffset.value);
    }
    if (timezoneMode.present) {
      map['timezone_mode'] = Variable<String>(timezoneMode.value);
    }
    if (timezoneId.present) {
      map['timezone_id'] = Variable<String>(timezoneId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleExceptionsCompanion(')
          ..write('scheduleId: $scheduleId, ')
          ..write('nominalKey: $nominalKey, ')
          ..write('ownerId: $ownerId, ')
          ..write('version: $version, ')
          ..write('kind: $kind, ')
          ..write('replacementDate: $replacementDate, ')
          ..write('replacementCalendar: $replacementCalendar, ')
          ..write('minuteOfDay: $minuteOfDay, ')
          ..write('endMinute: $endMinute, ')
          ..write('endDayOffset: $endDayOffset, ')
          ..write('timezoneMode: $timezoneMode, ')
          ..write('timezoneId: $timezoneId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class TimeSessions extends Table with TableInfo<TimeSessions, TimeSession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  TimeSessions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_profiles(id)ON DELETE RESTRICT',
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _subtaskIdMeta = const VerificationMeta(
    'subtaskId',
  );
  late final GeneratedColumn<String> subtaskId = GeneratedColumn<String>(
    'subtask_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _occurrenceIdMeta = const VerificationMeta(
    'occurrenceId',
  );
  late final GeneratedColumn<String> occurrenceId = GeneratedColumn<String>(
    'occurrence_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL CHECK (state IN (\'running\', \'paused\', \'stopped\'))',
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (source IN (\'timer\', \'manual\'))',
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    taskId,
    subtaskId,
    occurrenceId,
    state,
    source,
    createdAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'time_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<TimeSession> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    }
    if (data.containsKey('subtask_id')) {
      context.handle(
        _subtaskIdMeta,
        subtaskId.isAcceptableOrUnknown(data['subtask_id']!, _subtaskIdMeta),
      );
    }
    if (data.containsKey('occurrence_id')) {
      context.handle(
        _occurrenceIdMeta,
        occurrenceId.isAcceptableOrUnknown(
          data['occurrence_id']!,
          _occurrenceIdMeta,
        ),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {id, ownerId},
  ];
  @override
  TimeSession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TimeSession(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      ),
      subtaskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtask_id'],
      ),
      occurrenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}occurrence_id'],
      ),
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
    );
  }

  @override
  TimeSessions createAlias(String alias) {
    return TimeSessions(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'CHECK((task_id IS NOT NULL AND subtask_id IS NULL)OR(task_id IS NULL AND subtask_id IS NOT NULL)OR(task_id IS NULL AND subtask_id IS NULL AND source = \'manual\' AND state = \'stopped\' AND occurrence_id IS NULL))',
    'UNIQUE(id, owner_id)',
    'FOREIGN KEY(task_id, owner_id)REFERENCES tasks(id, owner_id)ON DELETE RESTRICT',
    'FOREIGN KEY(subtask_id, owner_id)REFERENCES subtasks(id, owner_id)ON DELETE RESTRICT',
    'FOREIGN KEY(occurrence_id, owner_id)REFERENCES scheduled_occurrences(id, owner_id)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class TimeSession extends DataClass implements Insertable<TimeSession> {
  final String id;
  final String ownerId;
  final String? taskId;
  final String? subtaskId;
  final String? occurrenceId;
  final String state;
  final String source;
  final int createdAtMs;
  const TimeSession({
    required this.id,
    required this.ownerId,
    this.taskId,
    this.subtaskId,
    this.occurrenceId,
    required this.state,
    required this.source,
    required this.createdAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    if (!nullToAbsent || taskId != null) {
      map['task_id'] = Variable<String>(taskId);
    }
    if (!nullToAbsent || subtaskId != null) {
      map['subtask_id'] = Variable<String>(subtaskId);
    }
    if (!nullToAbsent || occurrenceId != null) {
      map['occurrence_id'] = Variable<String>(occurrenceId);
    }
    map['state'] = Variable<String>(state);
    map['source'] = Variable<String>(source);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    return map;
  }

  TimeSessionsCompanion toCompanion(bool nullToAbsent) {
    return TimeSessionsCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      taskId: taskId == null && nullToAbsent
          ? const Value.absent()
          : Value(taskId),
      subtaskId: subtaskId == null && nullToAbsent
          ? const Value.absent()
          : Value(subtaskId),
      occurrenceId: occurrenceId == null && nullToAbsent
          ? const Value.absent()
          : Value(occurrenceId),
      state: Value(state),
      source: Value(source),
      createdAtMs: Value(createdAtMs),
    );
  }

  factory TimeSession.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TimeSession(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      taskId: serializer.fromJson<String?>(json['task_id']),
      subtaskId: serializer.fromJson<String?>(json['subtask_id']),
      occurrenceId: serializer.fromJson<String?>(json['occurrence_id']),
      state: serializer.fromJson<String>(json['state']),
      source: serializer.fromJson<String>(json['source']),
      createdAtMs: serializer.fromJson<int>(json['created_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'task_id': serializer.toJson<String?>(taskId),
      'subtask_id': serializer.toJson<String?>(subtaskId),
      'occurrence_id': serializer.toJson<String?>(occurrenceId),
      'state': serializer.toJson<String>(state),
      'source': serializer.toJson<String>(source),
      'created_at_ms': serializer.toJson<int>(createdAtMs),
    };
  }

  TimeSession copyWith({
    String? id,
    String? ownerId,
    Value<String?> taskId = const Value.absent(),
    Value<String?> subtaskId = const Value.absent(),
    Value<String?> occurrenceId = const Value.absent(),
    String? state,
    String? source,
    int? createdAtMs,
  }) => TimeSession(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    taskId: taskId.present ? taskId.value : this.taskId,
    subtaskId: subtaskId.present ? subtaskId.value : this.subtaskId,
    occurrenceId: occurrenceId.present ? occurrenceId.value : this.occurrenceId,
    state: state ?? this.state,
    source: source ?? this.source,
    createdAtMs: createdAtMs ?? this.createdAtMs,
  );
  TimeSession copyWithCompanion(TimeSessionsCompanion data) {
    return TimeSession(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      subtaskId: data.subtaskId.present ? data.subtaskId.value : this.subtaskId,
      occurrenceId: data.occurrenceId.present
          ? data.occurrenceId.value
          : this.occurrenceId,
      state: data.state.present ? data.state.value : this.state,
      source: data.source.present ? data.source.value : this.source,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TimeSession(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('taskId: $taskId, ')
          ..write('subtaskId: $subtaskId, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('state: $state, ')
          ..write('source: $source, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    taskId,
    subtaskId,
    occurrenceId,
    state,
    source,
    createdAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TimeSession &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.taskId == this.taskId &&
          other.subtaskId == this.subtaskId &&
          other.occurrenceId == this.occurrenceId &&
          other.state == this.state &&
          other.source == this.source &&
          other.createdAtMs == this.createdAtMs);
}

class TimeSessionsCompanion extends UpdateCompanion<TimeSession> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String?> taskId;
  final Value<String?> subtaskId;
  final Value<String?> occurrenceId;
  final Value<String> state;
  final Value<String> source;
  final Value<int> createdAtMs;
  final Value<int> rowid;
  const TimeSessionsCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.taskId = const Value.absent(),
    this.subtaskId = const Value.absent(),
    this.occurrenceId = const Value.absent(),
    this.state = const Value.absent(),
    this.source = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TimeSessionsCompanion.insert({
    required String id,
    required String ownerId,
    this.taskId = const Value.absent(),
    this.subtaskId = const Value.absent(),
    this.occurrenceId = const Value.absent(),
    required String state,
    required String source,
    required int createdAtMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       state = Value(state),
       source = Value(source),
       createdAtMs = Value(createdAtMs);
  static Insertable<TimeSession> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? taskId,
    Expression<String>? subtaskId,
    Expression<String>? occurrenceId,
    Expression<String>? state,
    Expression<String>? source,
    Expression<int>? createdAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (taskId != null) 'task_id': taskId,
      if (subtaskId != null) 'subtask_id': subtaskId,
      if (occurrenceId != null) 'occurrence_id': occurrenceId,
      if (state != null) 'state': state,
      if (source != null) 'source': source,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TimeSessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String?>? taskId,
    Value<String?>? subtaskId,
    Value<String?>? occurrenceId,
    Value<String>? state,
    Value<String>? source,
    Value<int>? createdAtMs,
    Value<int>? rowid,
  }) {
    return TimeSessionsCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      taskId: taskId ?? this.taskId,
      subtaskId: subtaskId ?? this.subtaskId,
      occurrenceId: occurrenceId ?? this.occurrenceId,
      state: state ?? this.state,
      source: source ?? this.source,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (subtaskId.present) {
      map['subtask_id'] = Variable<String>(subtaskId.value);
    }
    if (occurrenceId.present) {
      map['occurrence_id'] = Variable<String>(occurrenceId.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TimeSessionsCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('taskId: $taskId, ')
          ..write('subtaskId: $subtaskId, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('state: $state, ')
          ..write('source: $source, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class TimeSegments extends Table with TableInfo<TimeSegments, TimeSegment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  TimeSegments(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _startedAtMsMeta = const VerificationMeta(
    'startedAtMs',
  );
  late final GeneratedColumn<int> startedAtMs = GeneratedColumn<int>(
    'started_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _endedAtMsMeta = const VerificationMeta(
    'endedAtMs',
  );
  late final GeneratedColumn<int> endedAtMs = GeneratedColumn<int>(
    'ended_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints:
        'CHECK (ended_at_ms IS NULL OR ended_at_ms >= started_at_ms)',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    sessionId,
    startedAtMs,
    endedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'time_segments';
  @override
  VerificationContext validateIntegrity(
    Insertable<TimeSegment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('started_at_ms')) {
      context.handle(
        _startedAtMsMeta,
        startedAtMs.isAcceptableOrUnknown(
          data['started_at_ms']!,
          _startedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_startedAtMsMeta);
    }
    if (data.containsKey('ended_at_ms')) {
      context.handle(
        _endedAtMsMeta,
        endedAtMs.isAcceptableOrUnknown(data['ended_at_ms']!, _endedAtMsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TimeSegment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TimeSegment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      startedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}started_at_ms'],
      )!,
      endedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ended_at_ms'],
      ),
    );
  }

  @override
  TimeSegments createAlias(String alias) {
    return TimeSegments(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(session_id, owner_id)REFERENCES time_sessions(id, owner_id)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class TimeSegment extends DataClass implements Insertable<TimeSegment> {
  final String id;
  final String ownerId;
  final String sessionId;
  final int startedAtMs;
  final int? endedAtMs;
  const TimeSegment({
    required this.id,
    required this.ownerId,
    required this.sessionId,
    required this.startedAtMs,
    this.endedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['session_id'] = Variable<String>(sessionId);
    map['started_at_ms'] = Variable<int>(startedAtMs);
    if (!nullToAbsent || endedAtMs != null) {
      map['ended_at_ms'] = Variable<int>(endedAtMs);
    }
    return map;
  }

  TimeSegmentsCompanion toCompanion(bool nullToAbsent) {
    return TimeSegmentsCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      sessionId: Value(sessionId),
      startedAtMs: Value(startedAtMs),
      endedAtMs: endedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAtMs),
    );
  }

  factory TimeSegment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TimeSegment(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      sessionId: serializer.fromJson<String>(json['session_id']),
      startedAtMs: serializer.fromJson<int>(json['started_at_ms']),
      endedAtMs: serializer.fromJson<int?>(json['ended_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'session_id': serializer.toJson<String>(sessionId),
      'started_at_ms': serializer.toJson<int>(startedAtMs),
      'ended_at_ms': serializer.toJson<int?>(endedAtMs),
    };
  }

  TimeSegment copyWith({
    String? id,
    String? ownerId,
    String? sessionId,
    int? startedAtMs,
    Value<int?> endedAtMs = const Value.absent(),
  }) => TimeSegment(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    sessionId: sessionId ?? this.sessionId,
    startedAtMs: startedAtMs ?? this.startedAtMs,
    endedAtMs: endedAtMs.present ? endedAtMs.value : this.endedAtMs,
  );
  TimeSegment copyWithCompanion(TimeSegmentsCompanion data) {
    return TimeSegment(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      startedAtMs: data.startedAtMs.present
          ? data.startedAtMs.value
          : this.startedAtMs,
      endedAtMs: data.endedAtMs.present ? data.endedAtMs.value : this.endedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TimeSegment(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('sessionId: $sessionId, ')
          ..write('startedAtMs: $startedAtMs, ')
          ..write('endedAtMs: $endedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, ownerId, sessionId, startedAtMs, endedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TimeSegment &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.sessionId == this.sessionId &&
          other.startedAtMs == this.startedAtMs &&
          other.endedAtMs == this.endedAtMs);
}

class TimeSegmentsCompanion extends UpdateCompanion<TimeSegment> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> sessionId;
  final Value<int> startedAtMs;
  final Value<int?> endedAtMs;
  final Value<int> rowid;
  const TimeSegmentsCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.startedAtMs = const Value.absent(),
    this.endedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TimeSegmentsCompanion.insert({
    required String id,
    required String ownerId,
    required String sessionId,
    required int startedAtMs,
    this.endedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       sessionId = Value(sessionId),
       startedAtMs = Value(startedAtMs);
  static Insertable<TimeSegment> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? sessionId,
    Expression<int>? startedAtMs,
    Expression<int>? endedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (sessionId != null) 'session_id': sessionId,
      if (startedAtMs != null) 'started_at_ms': startedAtMs,
      if (endedAtMs != null) 'ended_at_ms': endedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TimeSegmentsCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? sessionId,
    Value<int>? startedAtMs,
    Value<int?>? endedAtMs,
    Value<int>? rowid,
  }) {
    return TimeSegmentsCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      sessionId: sessionId ?? this.sessionId,
      startedAtMs: startedAtMs ?? this.startedAtMs,
      endedAtMs: endedAtMs ?? this.endedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (startedAtMs.present) {
      map['started_at_ms'] = Variable<int>(startedAtMs.value);
    }
    if (endedAtMs.present) {
      map['ended_at_ms'] = Variable<int>(endedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TimeSegmentsCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('sessionId: $sessionId, ')
          ..write('startedAtMs: $startedAtMs, ')
          ..write('endedAtMs: $endedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class TimeCorrections extends Table
    with TableInfo<TimeCorrections, TimeCorrection> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  TimeCorrections(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _segmentIdMeta = const VerificationMeta(
    'segmentId',
  );
  late final GeneratedColumn<String> segmentId = GeneratedColumn<String>(
    'segment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES time_segments(id)ON DELETE RESTRICT',
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (revision > 0)',
  );
  static const VerificationMeta _startedAtMsMeta = const VerificationMeta(
    'startedAtMs',
  );
  late final GeneratedColumn<int> startedAtMs = GeneratedColumn<int>(
    'started_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _endedAtMsMeta = const VerificationMeta(
    'endedAtMs',
  );
  late final GeneratedColumn<int> endedAtMs = GeneratedColumn<int>(
    'ended_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (ended_at_ms > started_at_ms)',
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(trim(reason)) > 0)',
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    segmentId,
    revision,
    startedAtMs,
    endedAtMs,
    reason,
    createdAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'time_corrections';
  @override
  VerificationContext validateIntegrity(
    Insertable<TimeCorrection> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('segment_id')) {
      context.handle(
        _segmentIdMeta,
        segmentId.isAcceptableOrUnknown(data['segment_id']!, _segmentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_segmentIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('started_at_ms')) {
      context.handle(
        _startedAtMsMeta,
        startedAtMs.isAcceptableOrUnknown(
          data['started_at_ms']!,
          _startedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_startedAtMsMeta);
    }
    if (data.containsKey('ended_at_ms')) {
      context.handle(
        _endedAtMsMeta,
        endedAtMs.isAcceptableOrUnknown(data['ended_at_ms']!, _endedAtMsMeta),
      );
    } else if (isInserting) {
      context.missing(_endedAtMsMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    } else if (isInserting) {
      context.missing(_reasonMeta);
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {segmentId, revision};
  @override
  TimeCorrection map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TimeCorrection(
      segmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}segment_id'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      startedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}started_at_ms'],
      )!,
      endedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ended_at_ms'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
    );
  }

  @override
  TimeCorrections createAlias(String alias) {
    return TimeCorrections(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY(segment_id, revision)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class TimeCorrection extends DataClass implements Insertable<TimeCorrection> {
  final String segmentId;
  final int revision;
  final int startedAtMs;
  final int endedAtMs;
  final String reason;
  final int createdAtMs;
  const TimeCorrection({
    required this.segmentId,
    required this.revision,
    required this.startedAtMs,
    required this.endedAtMs,
    required this.reason,
    required this.createdAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['segment_id'] = Variable<String>(segmentId);
    map['revision'] = Variable<int>(revision);
    map['started_at_ms'] = Variable<int>(startedAtMs);
    map['ended_at_ms'] = Variable<int>(endedAtMs);
    map['reason'] = Variable<String>(reason);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    return map;
  }

  TimeCorrectionsCompanion toCompanion(bool nullToAbsent) {
    return TimeCorrectionsCompanion(
      segmentId: Value(segmentId),
      revision: Value(revision),
      startedAtMs: Value(startedAtMs),
      endedAtMs: Value(endedAtMs),
      reason: Value(reason),
      createdAtMs: Value(createdAtMs),
    );
  }

  factory TimeCorrection.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TimeCorrection(
      segmentId: serializer.fromJson<String>(json['segment_id']),
      revision: serializer.fromJson<int>(json['revision']),
      startedAtMs: serializer.fromJson<int>(json['started_at_ms']),
      endedAtMs: serializer.fromJson<int>(json['ended_at_ms']),
      reason: serializer.fromJson<String>(json['reason']),
      createdAtMs: serializer.fromJson<int>(json['created_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'segment_id': serializer.toJson<String>(segmentId),
      'revision': serializer.toJson<int>(revision),
      'started_at_ms': serializer.toJson<int>(startedAtMs),
      'ended_at_ms': serializer.toJson<int>(endedAtMs),
      'reason': serializer.toJson<String>(reason),
      'created_at_ms': serializer.toJson<int>(createdAtMs),
    };
  }

  TimeCorrection copyWith({
    String? segmentId,
    int? revision,
    int? startedAtMs,
    int? endedAtMs,
    String? reason,
    int? createdAtMs,
  }) => TimeCorrection(
    segmentId: segmentId ?? this.segmentId,
    revision: revision ?? this.revision,
    startedAtMs: startedAtMs ?? this.startedAtMs,
    endedAtMs: endedAtMs ?? this.endedAtMs,
    reason: reason ?? this.reason,
    createdAtMs: createdAtMs ?? this.createdAtMs,
  );
  TimeCorrection copyWithCompanion(TimeCorrectionsCompanion data) {
    return TimeCorrection(
      segmentId: data.segmentId.present ? data.segmentId.value : this.segmentId,
      revision: data.revision.present ? data.revision.value : this.revision,
      startedAtMs: data.startedAtMs.present
          ? data.startedAtMs.value
          : this.startedAtMs,
      endedAtMs: data.endedAtMs.present ? data.endedAtMs.value : this.endedAtMs,
      reason: data.reason.present ? data.reason.value : this.reason,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TimeCorrection(')
          ..write('segmentId: $segmentId, ')
          ..write('revision: $revision, ')
          ..write('startedAtMs: $startedAtMs, ')
          ..write('endedAtMs: $endedAtMs, ')
          ..write('reason: $reason, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    segmentId,
    revision,
    startedAtMs,
    endedAtMs,
    reason,
    createdAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TimeCorrection &&
          other.segmentId == this.segmentId &&
          other.revision == this.revision &&
          other.startedAtMs == this.startedAtMs &&
          other.endedAtMs == this.endedAtMs &&
          other.reason == this.reason &&
          other.createdAtMs == this.createdAtMs);
}

class TimeCorrectionsCompanion extends UpdateCompanion<TimeCorrection> {
  final Value<String> segmentId;
  final Value<int> revision;
  final Value<int> startedAtMs;
  final Value<int> endedAtMs;
  final Value<String> reason;
  final Value<int> createdAtMs;
  final Value<int> rowid;
  const TimeCorrectionsCompanion({
    this.segmentId = const Value.absent(),
    this.revision = const Value.absent(),
    this.startedAtMs = const Value.absent(),
    this.endedAtMs = const Value.absent(),
    this.reason = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TimeCorrectionsCompanion.insert({
    required String segmentId,
    required int revision,
    required int startedAtMs,
    required int endedAtMs,
    required String reason,
    required int createdAtMs,
    this.rowid = const Value.absent(),
  }) : segmentId = Value(segmentId),
       revision = Value(revision),
       startedAtMs = Value(startedAtMs),
       endedAtMs = Value(endedAtMs),
       reason = Value(reason),
       createdAtMs = Value(createdAtMs);
  static Insertable<TimeCorrection> custom({
    Expression<String>? segmentId,
    Expression<int>? revision,
    Expression<int>? startedAtMs,
    Expression<int>? endedAtMs,
    Expression<String>? reason,
    Expression<int>? createdAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (segmentId != null) 'segment_id': segmentId,
      if (revision != null) 'revision': revision,
      if (startedAtMs != null) 'started_at_ms': startedAtMs,
      if (endedAtMs != null) 'ended_at_ms': endedAtMs,
      if (reason != null) 'reason': reason,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TimeCorrectionsCompanion copyWith({
    Value<String>? segmentId,
    Value<int>? revision,
    Value<int>? startedAtMs,
    Value<int>? endedAtMs,
    Value<String>? reason,
    Value<int>? createdAtMs,
    Value<int>? rowid,
  }) {
    return TimeCorrectionsCompanion(
      segmentId: segmentId ?? this.segmentId,
      revision: revision ?? this.revision,
      startedAtMs: startedAtMs ?? this.startedAtMs,
      endedAtMs: endedAtMs ?? this.endedAtMs,
      reason: reason ?? this.reason,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (segmentId.present) {
      map['segment_id'] = Variable<String>(segmentId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (startedAtMs.present) {
      map['started_at_ms'] = Variable<int>(startedAtMs.value);
    }
    if (endedAtMs.present) {
      map['ended_at_ms'] = Variable<int>(endedAtMs.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TimeCorrectionsCompanion(')
          ..write('segmentId: $segmentId, ')
          ..write('revision: $revision, ')
          ..write('startedAtMs: $startedAtMs, ')
          ..write('endedAtMs: $endedAtMs, ')
          ..write('reason: $reason, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class EffectiveTimeSegment extends DataClass {
  final String id;
  final String ownerId;
  final String sessionId;
  final int startedAtMs;
  final int? endedAtMs;
  const EffectiveTimeSegment({
    required this.id,
    required this.ownerId,
    required this.sessionId,
    required this.startedAtMs,
    this.endedAtMs,
  });
  factory EffectiveTimeSegment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EffectiveTimeSegment(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      sessionId: serializer.fromJson<String>(json['session_id']),
      startedAtMs: serializer.fromJson<int>(json['started_at_ms']),
      endedAtMs: serializer.fromJson<int?>(json['ended_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'session_id': serializer.toJson<String>(sessionId),
      'started_at_ms': serializer.toJson<int>(startedAtMs),
      'ended_at_ms': serializer.toJson<int?>(endedAtMs),
    };
  }

  EffectiveTimeSegment copyWith({
    String? id,
    String? ownerId,
    String? sessionId,
    int? startedAtMs,
    Value<int?> endedAtMs = const Value.absent(),
  }) => EffectiveTimeSegment(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    sessionId: sessionId ?? this.sessionId,
    startedAtMs: startedAtMs ?? this.startedAtMs,
    endedAtMs: endedAtMs.present ? endedAtMs.value : this.endedAtMs,
  );
  @override
  String toString() {
    return (StringBuffer('EffectiveTimeSegment(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('sessionId: $sessionId, ')
          ..write('startedAtMs: $startedAtMs, ')
          ..write('endedAtMs: $endedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, ownerId, sessionId, startedAtMs, endedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EffectiveTimeSegment &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.sessionId == this.sessionId &&
          other.startedAtMs == this.startedAtMs &&
          other.endedAtMs == this.endedAtMs);
}

class EffectiveTimeSegments
    extends ViewInfo<EffectiveTimeSegments, EffectiveTimeSegment>
    implements HasResultSet {
  final String? _alias;
  @override
  final _$ZamaanDatabase attachedDatabase;
  EffectiveTimeSegments(this.attachedDatabase, [this._alias]);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    sessionId,
    startedAtMs,
    endedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? entityName;
  @override
  String get entityName => 'effective_time_segments';
  @override
  Map<SqlDialect, String> get createViewStatements => {
    SqlDialect.sqlite: 'CREATE VIEW effective_time_segments AS SELECT s.id, s.owner_id, s.session_id, coalesce(c.started_at_ms, s.started_at_ms) AS started_at_ms, coalesce(c.ended_at_ms, s.ended_at_ms) AS ended_at_ms FROM time_segments AS s LEFT JOIN time_corrections AS c ON c.segment_id = s.id AND c.revision = (SELECT max(prior.revision) FROM time_corrections AS prior WHERE prior.segment_id = s.id)',
  };
  @override
  EffectiveTimeSegments get asDslTable => this;
  @override
  EffectiveTimeSegment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EffectiveTimeSegment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      startedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}started_at_ms'],
      )!,
      endedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ended_at_ms'],
      ),
    );
  }

  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
  );
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
  );
  late final GeneratedColumn<int> startedAtMs = GeneratedColumn<int>(
    'started_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
  );
  late final GeneratedColumn<int> endedAtMs = GeneratedColumn<int>(
    'ended_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
  );
  @override
  EffectiveTimeSegments createAlias(String alias) {
    return EffectiveTimeSegments(attachedDatabase, alias);
  }

  @override
  Query? get query => null;
  @override
  Set<String> get readTables => const {
    'time_segments',
    'time_corrections',
    'time_sessions',
    'local_profiles',
    'tasks',
    'subtasks',
    'scheduled_occurrences',
    'schedule_revisions',
    'schedules',
    'projects',
    'categories',
  };
}

class GoalProgress extends Table
    with TableInfo<GoalProgress, GoalProgressData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  GoalProgress(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _goalIdMeta = const VerificationMeta('goalId');
  late final GeneratedColumn<String> goalId = GeneratedColumn<String>(
    'goal_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _goalRevisionMeta = const VerificationMeta(
    'goalRevision',
  );
  late final GeneratedColumn<int> goalRevision = GeneratedColumn<int>(
    'goal_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _occurrenceIdMeta = const VerificationMeta(
    'occurrenceId',
  );
  late final GeneratedColumn<String> occurrenceId = GeneratedColumn<String>(
    'occurrence_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _deltaValueMeta = const VerificationMeta(
    'deltaValue',
  );
  late final GeneratedColumn<int> deltaValue = GeneratedColumn<int>(
    'delta_value',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (delta_value != 0)',
  );
  static const VerificationMeta _correctionOfMeta = const VerificationMeta(
    'correctionOf',
  );
  late final GeneratedColumn<String> correctionOf = GeneratedColumn<String>(
    'correction_of',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'REFERENCES goal_progress(id)ON DELETE RESTRICT',
  );
  static const VerificationMeta _recordedAtMsMeta = const VerificationMeta(
    'recordedAtMs',
  );
  late final GeneratedColumn<int> recordedAtMs = GeneratedColumn<int>(
    'recorded_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    goalId,
    goalRevision,
    occurrenceId,
    deltaValue,
    correctionOf,
    recordedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'goal_progress';
  @override
  VerificationContext validateIntegrity(
    Insertable<GoalProgressData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('goal_id')) {
      context.handle(
        _goalIdMeta,
        goalId.isAcceptableOrUnknown(data['goal_id']!, _goalIdMeta),
      );
    } else if (isInserting) {
      context.missing(_goalIdMeta);
    }
    if (data.containsKey('goal_revision')) {
      context.handle(
        _goalRevisionMeta,
        goalRevision.isAcceptableOrUnknown(
          data['goal_revision']!,
          _goalRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_goalRevisionMeta);
    }
    if (data.containsKey('occurrence_id')) {
      context.handle(
        _occurrenceIdMeta,
        occurrenceId.isAcceptableOrUnknown(
          data['occurrence_id']!,
          _occurrenceIdMeta,
        ),
      );
    }
    if (data.containsKey('delta_value')) {
      context.handle(
        _deltaValueMeta,
        deltaValue.isAcceptableOrUnknown(data['delta_value']!, _deltaValueMeta),
      );
    } else if (isInserting) {
      context.missing(_deltaValueMeta);
    }
    if (data.containsKey('correction_of')) {
      context.handle(
        _correctionOfMeta,
        correctionOf.isAcceptableOrUnknown(
          data['correction_of']!,
          _correctionOfMeta,
        ),
      );
    }
    if (data.containsKey('recorded_at_ms')) {
      context.handle(
        _recordedAtMsMeta,
        recordedAtMs.isAcceptableOrUnknown(
          data['recorded_at_ms']!,
          _recordedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GoalProgressData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GoalProgressData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      goalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}goal_id'],
      )!,
      goalRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}goal_revision'],
      )!,
      occurrenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}occurrence_id'],
      ),
      deltaValue: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}delta_value'],
      )!,
      correctionOf: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}correction_of'],
      ),
      recordedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_at_ms'],
      )!,
    );
  }

  @override
  GoalProgress createAlias(String alias) {
    return GoalProgress(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(goal_id, owner_id)REFERENCES task_goals(id, owner_id)ON DELETE RESTRICT',
    'FOREIGN KEY(goal_id, goal_revision)REFERENCES goal_revisions(goal_id, revision)ON DELETE RESTRICT',
    'FOREIGN KEY(occurrence_id, owner_id)REFERENCES scheduled_occurrences(id, owner_id)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class GoalProgressData extends DataClass
    implements Insertable<GoalProgressData> {
  final String id;
  final String ownerId;
  final String goalId;
  final int goalRevision;
  final String? occurrenceId;
  final int deltaValue;
  final String? correctionOf;
  final int recordedAtMs;
  const GoalProgressData({
    required this.id,
    required this.ownerId,
    required this.goalId,
    required this.goalRevision,
    this.occurrenceId,
    required this.deltaValue,
    this.correctionOf,
    required this.recordedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['goal_id'] = Variable<String>(goalId);
    map['goal_revision'] = Variable<int>(goalRevision);
    if (!nullToAbsent || occurrenceId != null) {
      map['occurrence_id'] = Variable<String>(occurrenceId);
    }
    map['delta_value'] = Variable<int>(deltaValue);
    if (!nullToAbsent || correctionOf != null) {
      map['correction_of'] = Variable<String>(correctionOf);
    }
    map['recorded_at_ms'] = Variable<int>(recordedAtMs);
    return map;
  }

  GoalProgressCompanion toCompanion(bool nullToAbsent) {
    return GoalProgressCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      goalId: Value(goalId),
      goalRevision: Value(goalRevision),
      occurrenceId: occurrenceId == null && nullToAbsent
          ? const Value.absent()
          : Value(occurrenceId),
      deltaValue: Value(deltaValue),
      correctionOf: correctionOf == null && nullToAbsent
          ? const Value.absent()
          : Value(correctionOf),
      recordedAtMs: Value(recordedAtMs),
    );
  }

  factory GoalProgressData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GoalProgressData(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      goalId: serializer.fromJson<String>(json['goal_id']),
      goalRevision: serializer.fromJson<int>(json['goal_revision']),
      occurrenceId: serializer.fromJson<String?>(json['occurrence_id']),
      deltaValue: serializer.fromJson<int>(json['delta_value']),
      correctionOf: serializer.fromJson<String?>(json['correction_of']),
      recordedAtMs: serializer.fromJson<int>(json['recorded_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'goal_id': serializer.toJson<String>(goalId),
      'goal_revision': serializer.toJson<int>(goalRevision),
      'occurrence_id': serializer.toJson<String?>(occurrenceId),
      'delta_value': serializer.toJson<int>(deltaValue),
      'correction_of': serializer.toJson<String?>(correctionOf),
      'recorded_at_ms': serializer.toJson<int>(recordedAtMs),
    };
  }

  GoalProgressData copyWith({
    String? id,
    String? ownerId,
    String? goalId,
    int? goalRevision,
    Value<String?> occurrenceId = const Value.absent(),
    int? deltaValue,
    Value<String?> correctionOf = const Value.absent(),
    int? recordedAtMs,
  }) => GoalProgressData(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    goalId: goalId ?? this.goalId,
    goalRevision: goalRevision ?? this.goalRevision,
    occurrenceId: occurrenceId.present ? occurrenceId.value : this.occurrenceId,
    deltaValue: deltaValue ?? this.deltaValue,
    correctionOf: correctionOf.present ? correctionOf.value : this.correctionOf,
    recordedAtMs: recordedAtMs ?? this.recordedAtMs,
  );
  GoalProgressData copyWithCompanion(GoalProgressCompanion data) {
    return GoalProgressData(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      goalId: data.goalId.present ? data.goalId.value : this.goalId,
      goalRevision: data.goalRevision.present
          ? data.goalRevision.value
          : this.goalRevision,
      occurrenceId: data.occurrenceId.present
          ? data.occurrenceId.value
          : this.occurrenceId,
      deltaValue: data.deltaValue.present
          ? data.deltaValue.value
          : this.deltaValue,
      correctionOf: data.correctionOf.present
          ? data.correctionOf.value
          : this.correctionOf,
      recordedAtMs: data.recordedAtMs.present
          ? data.recordedAtMs.value
          : this.recordedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GoalProgressData(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('goalId: $goalId, ')
          ..write('goalRevision: $goalRevision, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('deltaValue: $deltaValue, ')
          ..write('correctionOf: $correctionOf, ')
          ..write('recordedAtMs: $recordedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    goalId,
    goalRevision,
    occurrenceId,
    deltaValue,
    correctionOf,
    recordedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GoalProgressData &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.goalId == this.goalId &&
          other.goalRevision == this.goalRevision &&
          other.occurrenceId == this.occurrenceId &&
          other.deltaValue == this.deltaValue &&
          other.correctionOf == this.correctionOf &&
          other.recordedAtMs == this.recordedAtMs);
}

class GoalProgressCompanion extends UpdateCompanion<GoalProgressData> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> goalId;
  final Value<int> goalRevision;
  final Value<String?> occurrenceId;
  final Value<int> deltaValue;
  final Value<String?> correctionOf;
  final Value<int> recordedAtMs;
  final Value<int> rowid;
  const GoalProgressCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.goalId = const Value.absent(),
    this.goalRevision = const Value.absent(),
    this.occurrenceId = const Value.absent(),
    this.deltaValue = const Value.absent(),
    this.correctionOf = const Value.absent(),
    this.recordedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GoalProgressCompanion.insert({
    required String id,
    required String ownerId,
    required String goalId,
    required int goalRevision,
    this.occurrenceId = const Value.absent(),
    required int deltaValue,
    this.correctionOf = const Value.absent(),
    required int recordedAtMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       goalId = Value(goalId),
       goalRevision = Value(goalRevision),
       deltaValue = Value(deltaValue),
       recordedAtMs = Value(recordedAtMs);
  static Insertable<GoalProgressData> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? goalId,
    Expression<int>? goalRevision,
    Expression<String>? occurrenceId,
    Expression<int>? deltaValue,
    Expression<String>? correctionOf,
    Expression<int>? recordedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (goalId != null) 'goal_id': goalId,
      if (goalRevision != null) 'goal_revision': goalRevision,
      if (occurrenceId != null) 'occurrence_id': occurrenceId,
      if (deltaValue != null) 'delta_value': deltaValue,
      if (correctionOf != null) 'correction_of': correctionOf,
      if (recordedAtMs != null) 'recorded_at_ms': recordedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GoalProgressCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? goalId,
    Value<int>? goalRevision,
    Value<String?>? occurrenceId,
    Value<int>? deltaValue,
    Value<String?>? correctionOf,
    Value<int>? recordedAtMs,
    Value<int>? rowid,
  }) {
    return GoalProgressCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      goalId: goalId ?? this.goalId,
      goalRevision: goalRevision ?? this.goalRevision,
      occurrenceId: occurrenceId ?? this.occurrenceId,
      deltaValue: deltaValue ?? this.deltaValue,
      correctionOf: correctionOf ?? this.correctionOf,
      recordedAtMs: recordedAtMs ?? this.recordedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (goalId.present) {
      map['goal_id'] = Variable<String>(goalId.value);
    }
    if (goalRevision.present) {
      map['goal_revision'] = Variable<int>(goalRevision.value);
    }
    if (occurrenceId.present) {
      map['occurrence_id'] = Variable<String>(occurrenceId.value);
    }
    if (deltaValue.present) {
      map['delta_value'] = Variable<int>(deltaValue.value);
    }
    if (correctionOf.present) {
      map['correction_of'] = Variable<String>(correctionOf.value);
    }
    if (recordedAtMs.present) {
      map['recorded_at_ms'] = Variable<int>(recordedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GoalProgressCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('goalId: $goalId, ')
          ..write('goalRevision: $goalRevision, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('deltaValue: $deltaValue, ')
          ..write('correctionOf: $correctionOf, ')
          ..write('recordedAtMs: $recordedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class OccurrenceGoalBindings extends Table
    with TableInfo<OccurrenceGoalBindings, OccurrenceGoalBinding> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  OccurrenceGoalBindings(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _goalIdMeta = const VerificationMeta('goalId');
  late final GeneratedColumn<String> goalId = GeneratedColumn<String>(
    'goal_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _occurrenceIdMeta = const VerificationMeta(
    'occurrenceId',
  );
  late final GeneratedColumn<String> occurrenceId = GeneratedColumn<String>(
    'occurrence_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _goalRevisionMeta = const VerificationMeta(
    'goalRevision',
  );
  late final GeneratedColumn<int> goalRevision = GeneratedColumn<int>(
    'goal_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (goal_revision > 0)',
  );
  static const VerificationMeta _boundAtMsMeta = const VerificationMeta(
    'boundAtMs',
  );
  late final GeneratedColumn<int> boundAtMs = GeneratedColumn<int>(
    'bound_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _bindingSourceMeta = const VerificationMeta(
    'bindingSource',
  );
  late final GeneratedColumn<String> bindingSource = GeneratedColumn<String>(
    'binding_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (binding_source IN (\'firstActivity\', \'historicalAssignment\'))',
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerId,
    goalId,
    occurrenceId,
    goalRevision,
    boundAtMs,
    bindingSource,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'occurrence_goal_bindings';
  @override
  VerificationContext validateIntegrity(
    Insertable<OccurrenceGoalBinding> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('goal_id')) {
      context.handle(
        _goalIdMeta,
        goalId.isAcceptableOrUnknown(data['goal_id']!, _goalIdMeta),
      );
    } else if (isInserting) {
      context.missing(_goalIdMeta);
    }
    if (data.containsKey('occurrence_id')) {
      context.handle(
        _occurrenceIdMeta,
        occurrenceId.isAcceptableOrUnknown(
          data['occurrence_id']!,
          _occurrenceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_occurrenceIdMeta);
    }
    if (data.containsKey('goal_revision')) {
      context.handle(
        _goalRevisionMeta,
        goalRevision.isAcceptableOrUnknown(
          data['goal_revision']!,
          _goalRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_goalRevisionMeta);
    }
    if (data.containsKey('bound_at_ms')) {
      context.handle(
        _boundAtMsMeta,
        boundAtMs.isAcceptableOrUnknown(data['bound_at_ms']!, _boundAtMsMeta),
      );
    } else if (isInserting) {
      context.missing(_boundAtMsMeta);
    }
    if (data.containsKey('binding_source')) {
      context.handle(
        _bindingSourceMeta,
        bindingSource.isAcceptableOrUnknown(
          data['binding_source']!,
          _bindingSourceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_bindingSourceMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {goalId, occurrenceId};
  @override
  OccurrenceGoalBinding map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OccurrenceGoalBinding(
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      goalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}goal_id'],
      )!,
      occurrenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}occurrence_id'],
      )!,
      goalRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}goal_revision'],
      )!,
      boundAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bound_at_ms'],
      )!,
      bindingSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}binding_source'],
      )!,
    );
  }

  @override
  OccurrenceGoalBindings createAlias(String alias) {
    return OccurrenceGoalBindings(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY(goal_id, occurrence_id)',
    'FOREIGN KEY(goal_id, owner_id)REFERENCES task_goals(id, owner_id)ON DELETE RESTRICT',
    'FOREIGN KEY(goal_id, goal_revision)REFERENCES goal_revisions(goal_id, revision)ON DELETE RESTRICT',
    'FOREIGN KEY(occurrence_id, owner_id)REFERENCES scheduled_occurrences(id, owner_id)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class OccurrenceGoalBinding extends DataClass
    implements Insertable<OccurrenceGoalBinding> {
  final String ownerId;
  final String goalId;
  final String occurrenceId;
  final int goalRevision;
  final int boundAtMs;
  final String bindingSource;
  const OccurrenceGoalBinding({
    required this.ownerId,
    required this.goalId,
    required this.occurrenceId,
    required this.goalRevision,
    required this.boundAtMs,
    required this.bindingSource,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_id'] = Variable<String>(ownerId);
    map['goal_id'] = Variable<String>(goalId);
    map['occurrence_id'] = Variable<String>(occurrenceId);
    map['goal_revision'] = Variable<int>(goalRevision);
    map['bound_at_ms'] = Variable<int>(boundAtMs);
    map['binding_source'] = Variable<String>(bindingSource);
    return map;
  }

  OccurrenceGoalBindingsCompanion toCompanion(bool nullToAbsent) {
    return OccurrenceGoalBindingsCompanion(
      ownerId: Value(ownerId),
      goalId: Value(goalId),
      occurrenceId: Value(occurrenceId),
      goalRevision: Value(goalRevision),
      boundAtMs: Value(boundAtMs),
      bindingSource: Value(bindingSource),
    );
  }

  factory OccurrenceGoalBinding.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OccurrenceGoalBinding(
      ownerId: serializer.fromJson<String>(json['owner_id']),
      goalId: serializer.fromJson<String>(json['goal_id']),
      occurrenceId: serializer.fromJson<String>(json['occurrence_id']),
      goalRevision: serializer.fromJson<int>(json['goal_revision']),
      boundAtMs: serializer.fromJson<int>(json['bound_at_ms']),
      bindingSource: serializer.fromJson<String>(json['binding_source']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'owner_id': serializer.toJson<String>(ownerId),
      'goal_id': serializer.toJson<String>(goalId),
      'occurrence_id': serializer.toJson<String>(occurrenceId),
      'goal_revision': serializer.toJson<int>(goalRevision),
      'bound_at_ms': serializer.toJson<int>(boundAtMs),
      'binding_source': serializer.toJson<String>(bindingSource),
    };
  }

  OccurrenceGoalBinding copyWith({
    String? ownerId,
    String? goalId,
    String? occurrenceId,
    int? goalRevision,
    int? boundAtMs,
    String? bindingSource,
  }) => OccurrenceGoalBinding(
    ownerId: ownerId ?? this.ownerId,
    goalId: goalId ?? this.goalId,
    occurrenceId: occurrenceId ?? this.occurrenceId,
    goalRevision: goalRevision ?? this.goalRevision,
    boundAtMs: boundAtMs ?? this.boundAtMs,
    bindingSource: bindingSource ?? this.bindingSource,
  );
  OccurrenceGoalBinding copyWithCompanion(
    OccurrenceGoalBindingsCompanion data,
  ) {
    return OccurrenceGoalBinding(
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      goalId: data.goalId.present ? data.goalId.value : this.goalId,
      occurrenceId: data.occurrenceId.present
          ? data.occurrenceId.value
          : this.occurrenceId,
      goalRevision: data.goalRevision.present
          ? data.goalRevision.value
          : this.goalRevision,
      boundAtMs: data.boundAtMs.present ? data.boundAtMs.value : this.boundAtMs,
      bindingSource: data.bindingSource.present
          ? data.bindingSource.value
          : this.bindingSource,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OccurrenceGoalBinding(')
          ..write('ownerId: $ownerId, ')
          ..write('goalId: $goalId, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('goalRevision: $goalRevision, ')
          ..write('boundAtMs: $boundAtMs, ')
          ..write('bindingSource: $bindingSource')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerId,
    goalId,
    occurrenceId,
    goalRevision,
    boundAtMs,
    bindingSource,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OccurrenceGoalBinding &&
          other.ownerId == this.ownerId &&
          other.goalId == this.goalId &&
          other.occurrenceId == this.occurrenceId &&
          other.goalRevision == this.goalRevision &&
          other.boundAtMs == this.boundAtMs &&
          other.bindingSource == this.bindingSource);
}

class OccurrenceGoalBindingsCompanion
    extends UpdateCompanion<OccurrenceGoalBinding> {
  final Value<String> ownerId;
  final Value<String> goalId;
  final Value<String> occurrenceId;
  final Value<int> goalRevision;
  final Value<int> boundAtMs;
  final Value<String> bindingSource;
  final Value<int> rowid;
  const OccurrenceGoalBindingsCompanion({
    this.ownerId = const Value.absent(),
    this.goalId = const Value.absent(),
    this.occurrenceId = const Value.absent(),
    this.goalRevision = const Value.absent(),
    this.boundAtMs = const Value.absent(),
    this.bindingSource = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OccurrenceGoalBindingsCompanion.insert({
    required String ownerId,
    required String goalId,
    required String occurrenceId,
    required int goalRevision,
    required int boundAtMs,
    required String bindingSource,
    this.rowid = const Value.absent(),
  }) : ownerId = Value(ownerId),
       goalId = Value(goalId),
       occurrenceId = Value(occurrenceId),
       goalRevision = Value(goalRevision),
       boundAtMs = Value(boundAtMs),
       bindingSource = Value(bindingSource);
  static Insertable<OccurrenceGoalBinding> custom({
    Expression<String>? ownerId,
    Expression<String>? goalId,
    Expression<String>? occurrenceId,
    Expression<int>? goalRevision,
    Expression<int>? boundAtMs,
    Expression<String>? bindingSource,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerId != null) 'owner_id': ownerId,
      if (goalId != null) 'goal_id': goalId,
      if (occurrenceId != null) 'occurrence_id': occurrenceId,
      if (goalRevision != null) 'goal_revision': goalRevision,
      if (boundAtMs != null) 'bound_at_ms': boundAtMs,
      if (bindingSource != null) 'binding_source': bindingSource,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OccurrenceGoalBindingsCompanion copyWith({
    Value<String>? ownerId,
    Value<String>? goalId,
    Value<String>? occurrenceId,
    Value<int>? goalRevision,
    Value<int>? boundAtMs,
    Value<String>? bindingSource,
    Value<int>? rowid,
  }) {
    return OccurrenceGoalBindingsCompanion(
      ownerId: ownerId ?? this.ownerId,
      goalId: goalId ?? this.goalId,
      occurrenceId: occurrenceId ?? this.occurrenceId,
      goalRevision: goalRevision ?? this.goalRevision,
      boundAtMs: boundAtMs ?? this.boundAtMs,
      bindingSource: bindingSource ?? this.bindingSource,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (goalId.present) {
      map['goal_id'] = Variable<String>(goalId.value);
    }
    if (occurrenceId.present) {
      map['occurrence_id'] = Variable<String>(occurrenceId.value);
    }
    if (goalRevision.present) {
      map['goal_revision'] = Variable<int>(goalRevision.value);
    }
    if (boundAtMs.present) {
      map['bound_at_ms'] = Variable<int>(boundAtMs.value);
    }
    if (bindingSource.present) {
      map['binding_source'] = Variable<String>(bindingSource.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OccurrenceGoalBindingsCompanion(')
          ..write('ownerId: $ownerId, ')
          ..write('goalId: $goalId, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('goalRevision: $goalRevision, ')
          ..write('boundAtMs: $boundAtMs, ')
          ..write('bindingSource: $bindingSource, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ReminderScheduleSettings extends Table
    with TableInfo<ReminderScheduleSettings, ReminderScheduleSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ReminderScheduleSettings(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scheduleIdMeta = const VerificationMeta(
    'scheduleId',
  );
  late final GeneratedColumn<String> scheduleId = GeneratedColumn<String>(
    'schedule_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _configurationMeta = const VerificationMeta(
    'configuration',
  );
  late final GeneratedColumn<String> configuration = GeneratedColumn<String>(
    'configuration',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(configuration) > 0)',
  );
  @override
  List<GeneratedColumn> get $columns => [scheduleId, ownerId, configuration];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_schedule_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReminderScheduleSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('schedule_id')) {
      context.handle(
        _scheduleIdMeta,
        scheduleId.isAcceptableOrUnknown(data['schedule_id']!, _scheduleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_scheduleIdMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('configuration')) {
      context.handle(
        _configurationMeta,
        configuration.isAcceptableOrUnknown(
          data['configuration']!,
          _configurationMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_configurationMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scheduleId};
  @override
  ReminderScheduleSetting map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderScheduleSetting(
      scheduleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}schedule_id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      configuration: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}configuration'],
      )!,
    );
  }

  @override
  ReminderScheduleSettings createAlias(String alias) {
    return ReminderScheduleSettings(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(schedule_id, owner_id)REFERENCES schedules(id, owner_id)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class ReminderScheduleSetting extends DataClass
    implements Insertable<ReminderScheduleSetting> {
  final String scheduleId;
  final String ownerId;
  final String configuration;
  const ReminderScheduleSetting({
    required this.scheduleId,
    required this.ownerId,
    required this.configuration,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['schedule_id'] = Variable<String>(scheduleId);
    map['owner_id'] = Variable<String>(ownerId);
    map['configuration'] = Variable<String>(configuration);
    return map;
  }

  ReminderScheduleSettingsCompanion toCompanion(bool nullToAbsent) {
    return ReminderScheduleSettingsCompanion(
      scheduleId: Value(scheduleId),
      ownerId: Value(ownerId),
      configuration: Value(configuration),
    );
  }

  factory ReminderScheduleSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderScheduleSetting(
      scheduleId: serializer.fromJson<String>(json['schedule_id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      configuration: serializer.fromJson<String>(json['configuration']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'schedule_id': serializer.toJson<String>(scheduleId),
      'owner_id': serializer.toJson<String>(ownerId),
      'configuration': serializer.toJson<String>(configuration),
    };
  }

  ReminderScheduleSetting copyWith({
    String? scheduleId,
    String? ownerId,
    String? configuration,
  }) => ReminderScheduleSetting(
    scheduleId: scheduleId ?? this.scheduleId,
    ownerId: ownerId ?? this.ownerId,
    configuration: configuration ?? this.configuration,
  );
  ReminderScheduleSetting copyWithCompanion(
    ReminderScheduleSettingsCompanion data,
  ) {
    return ReminderScheduleSetting(
      scheduleId: data.scheduleId.present
          ? data.scheduleId.value
          : this.scheduleId,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      configuration: data.configuration.present
          ? data.configuration.value
          : this.configuration,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderScheduleSetting(')
          ..write('scheduleId: $scheduleId, ')
          ..write('ownerId: $ownerId, ')
          ..write('configuration: $configuration')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(scheduleId, ownerId, configuration);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderScheduleSetting &&
          other.scheduleId == this.scheduleId &&
          other.ownerId == this.ownerId &&
          other.configuration == this.configuration);
}

class ReminderScheduleSettingsCompanion
    extends UpdateCompanion<ReminderScheduleSetting> {
  final Value<String> scheduleId;
  final Value<String> ownerId;
  final Value<String> configuration;
  final Value<int> rowid;
  const ReminderScheduleSettingsCompanion({
    this.scheduleId = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.configuration = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReminderScheduleSettingsCompanion.insert({
    required String scheduleId,
    required String ownerId,
    required String configuration,
    this.rowid = const Value.absent(),
  }) : scheduleId = Value(scheduleId),
       ownerId = Value(ownerId),
       configuration = Value(configuration);
  static Insertable<ReminderScheduleSetting> custom({
    Expression<String>? scheduleId,
    Expression<String>? ownerId,
    Expression<String>? configuration,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scheduleId != null) 'schedule_id': scheduleId,
      if (ownerId != null) 'owner_id': ownerId,
      if (configuration != null) 'configuration': configuration,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReminderScheduleSettingsCompanion copyWith({
    Value<String>? scheduleId,
    Value<String>? ownerId,
    Value<String>? configuration,
    Value<int>? rowid,
  }) {
    return ReminderScheduleSettingsCompanion(
      scheduleId: scheduleId ?? this.scheduleId,
      ownerId: ownerId ?? this.ownerId,
      configuration: configuration ?? this.configuration,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scheduleId.present) {
      map['schedule_id'] = Variable<String>(scheduleId.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (configuration.present) {
      map['configuration'] = Variable<String>(configuration.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReminderScheduleSettingsCompanion(')
          ..write('scheduleId: $scheduleId, ')
          ..write('ownerId: $ownerId, ')
          ..write('configuration: $configuration, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ReminderOccurrenceSettings extends Table
    with TableInfo<ReminderOccurrenceSettings, ReminderOccurrenceSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ReminderOccurrenceSettings(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _occurrenceIdMeta = const VerificationMeta(
    'occurrenceId',
  );
  late final GeneratedColumn<String> occurrenceId = GeneratedColumn<String>(
    'occurrence_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (mode IN (\'disabled\', \'replace\'))',
  );
  static const VerificationMeta _configurationMeta = const VerificationMeta(
    'configuration',
  );
  late final GeneratedColumn<String> configuration = GeneratedColumn<String>(
    'configuration',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(configuration) > 0)',
  );
  @override
  List<GeneratedColumn> get $columns => [
    occurrenceId,
    ownerId,
    mode,
    configuration,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_occurrence_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReminderOccurrenceSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('occurrence_id')) {
      context.handle(
        _occurrenceIdMeta,
        occurrenceId.isAcceptableOrUnknown(
          data['occurrence_id']!,
          _occurrenceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_occurrenceIdMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('mode')) {
      context.handle(
        _modeMeta,
        mode.isAcceptableOrUnknown(data['mode']!, _modeMeta),
      );
    } else if (isInserting) {
      context.missing(_modeMeta);
    }
    if (data.containsKey('configuration')) {
      context.handle(
        _configurationMeta,
        configuration.isAcceptableOrUnknown(
          data['configuration']!,
          _configurationMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_configurationMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {occurrenceId};
  @override
  ReminderOccurrenceSetting map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderOccurrenceSetting(
      occurrenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}occurrence_id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      mode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mode'],
      )!,
      configuration: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}configuration'],
      )!,
    );
  }

  @override
  ReminderOccurrenceSettings createAlias(String alias) {
    return ReminderOccurrenceSettings(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(occurrence_id, owner_id)REFERENCES scheduled_occurrences(id, owner_id)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class ReminderOccurrenceSetting extends DataClass
    implements Insertable<ReminderOccurrenceSetting> {
  final String occurrenceId;
  final String ownerId;
  final String mode;
  final String configuration;
  const ReminderOccurrenceSetting({
    required this.occurrenceId,
    required this.ownerId,
    required this.mode,
    required this.configuration,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['occurrence_id'] = Variable<String>(occurrenceId);
    map['owner_id'] = Variable<String>(ownerId);
    map['mode'] = Variable<String>(mode);
    map['configuration'] = Variable<String>(configuration);
    return map;
  }

  ReminderOccurrenceSettingsCompanion toCompanion(bool nullToAbsent) {
    return ReminderOccurrenceSettingsCompanion(
      occurrenceId: Value(occurrenceId),
      ownerId: Value(ownerId),
      mode: Value(mode),
      configuration: Value(configuration),
    );
  }

  factory ReminderOccurrenceSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderOccurrenceSetting(
      occurrenceId: serializer.fromJson<String>(json['occurrence_id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      mode: serializer.fromJson<String>(json['mode']),
      configuration: serializer.fromJson<String>(json['configuration']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'occurrence_id': serializer.toJson<String>(occurrenceId),
      'owner_id': serializer.toJson<String>(ownerId),
      'mode': serializer.toJson<String>(mode),
      'configuration': serializer.toJson<String>(configuration),
    };
  }

  ReminderOccurrenceSetting copyWith({
    String? occurrenceId,
    String? ownerId,
    String? mode,
    String? configuration,
  }) => ReminderOccurrenceSetting(
    occurrenceId: occurrenceId ?? this.occurrenceId,
    ownerId: ownerId ?? this.ownerId,
    mode: mode ?? this.mode,
    configuration: configuration ?? this.configuration,
  );
  ReminderOccurrenceSetting copyWithCompanion(
    ReminderOccurrenceSettingsCompanion data,
  ) {
    return ReminderOccurrenceSetting(
      occurrenceId: data.occurrenceId.present
          ? data.occurrenceId.value
          : this.occurrenceId,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      mode: data.mode.present ? data.mode.value : this.mode,
      configuration: data.configuration.present
          ? data.configuration.value
          : this.configuration,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderOccurrenceSetting(')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('ownerId: $ownerId, ')
          ..write('mode: $mode, ')
          ..write('configuration: $configuration')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(occurrenceId, ownerId, mode, configuration);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderOccurrenceSetting &&
          other.occurrenceId == this.occurrenceId &&
          other.ownerId == this.ownerId &&
          other.mode == this.mode &&
          other.configuration == this.configuration);
}

class ReminderOccurrenceSettingsCompanion
    extends UpdateCompanion<ReminderOccurrenceSetting> {
  final Value<String> occurrenceId;
  final Value<String> ownerId;
  final Value<String> mode;
  final Value<String> configuration;
  final Value<int> rowid;
  const ReminderOccurrenceSettingsCompanion({
    this.occurrenceId = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.mode = const Value.absent(),
    this.configuration = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReminderOccurrenceSettingsCompanion.insert({
    required String occurrenceId,
    required String ownerId,
    required String mode,
    required String configuration,
    this.rowid = const Value.absent(),
  }) : occurrenceId = Value(occurrenceId),
       ownerId = Value(ownerId),
       mode = Value(mode),
       configuration = Value(configuration);
  static Insertable<ReminderOccurrenceSetting> custom({
    Expression<String>? occurrenceId,
    Expression<String>? ownerId,
    Expression<String>? mode,
    Expression<String>? configuration,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (occurrenceId != null) 'occurrence_id': occurrenceId,
      if (ownerId != null) 'owner_id': ownerId,
      if (mode != null) 'mode': mode,
      if (configuration != null) 'configuration': configuration,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReminderOccurrenceSettingsCompanion copyWith({
    Value<String>? occurrenceId,
    Value<String>? ownerId,
    Value<String>? mode,
    Value<String>? configuration,
    Value<int>? rowid,
  }) {
    return ReminderOccurrenceSettingsCompanion(
      occurrenceId: occurrenceId ?? this.occurrenceId,
      ownerId: ownerId ?? this.ownerId,
      mode: mode ?? this.mode,
      configuration: configuration ?? this.configuration,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (occurrenceId.present) {
      map['occurrence_id'] = Variable<String>(occurrenceId.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (configuration.present) {
      map['configuration'] = Variable<String>(configuration.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReminderOccurrenceSettingsCompanion(')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('ownerId: $ownerId, ')
          ..write('mode: $mode, ')
          ..write('configuration: $configuration, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class DeviceReminderRequests extends Table
    with TableInfo<DeviceReminderRequests, DeviceReminderRequest> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  DeviceReminderRequests(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY AUTOINCREMENT CHECK (id BETWEEN 1 AND 2147483647)',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _occurrenceIdMeta = const VerificationMeta(
    'occurrenceId',
  );
  late final GeneratedColumn<String> occurrenceId = GeneratedColumn<String>(
    'occurrence_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _triggerKeyMeta = const VerificationMeta(
    'triggerKey',
  );
  late final GeneratedColumn<String> triggerKey = GeneratedColumn<String>(
    'trigger_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _fingerprintMeta = const VerificationMeta(
    'fingerprint',
  );
  late final GeneratedColumn<String> fingerprint = GeneratedColumn<String>(
    'fingerprint',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _acknowledgedMeta = const VerificationMeta(
    'acknowledged',
  );
  late final GeneratedColumn<int> acknowledged = GeneratedColumn<int>(
    'acknowledged',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (acknowledged IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    occurrenceId,
    triggerKey,
    fingerprint,
    acknowledged,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'device_reminder_requests';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeviceReminderRequest> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('occurrence_id')) {
      context.handle(
        _occurrenceIdMeta,
        occurrenceId.isAcceptableOrUnknown(
          data['occurrence_id']!,
          _occurrenceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_occurrenceIdMeta);
    }
    if (data.containsKey('trigger_key')) {
      context.handle(
        _triggerKeyMeta,
        triggerKey.isAcceptableOrUnknown(data['trigger_key']!, _triggerKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_triggerKeyMeta);
    }
    if (data.containsKey('fingerprint')) {
      context.handle(
        _fingerprintMeta,
        fingerprint.isAcceptableOrUnknown(
          data['fingerprint']!,
          _fingerprintMeta,
        ),
      );
    }
    if (data.containsKey('acknowledged')) {
      context.handle(
        _acknowledgedMeta,
        acknowledged.isAcceptableOrUnknown(
          data['acknowledged']!,
          _acknowledgedMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {ownerId, occurrenceId, triggerKey},
  ];
  @override
  DeviceReminderRequest map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeviceReminderRequest(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      occurrenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}occurrence_id'],
      )!,
      triggerKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trigger_key'],
      )!,
      fingerprint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fingerprint'],
      ),
      acknowledged: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}acknowledged'],
      )!,
    );
  }

  @override
  DeviceReminderRequests createAlias(String alias) {
    return DeviceReminderRequests(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'CHECK(fingerprint IS NOT NULL OR acknowledged = 0)',
    'UNIQUE(owner_id, occurrence_id, trigger_key)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class DeviceReminderRequest extends DataClass
    implements Insertable<DeviceReminderRequest> {
  final int id;
  final String ownerId;
  final String occurrenceId;
  final String triggerKey;
  final String? fingerprint;
  final int acknowledged;
  const DeviceReminderRequest({
    required this.id,
    required this.ownerId,
    required this.occurrenceId,
    required this.triggerKey,
    this.fingerprint,
    required this.acknowledged,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['occurrence_id'] = Variable<String>(occurrenceId);
    map['trigger_key'] = Variable<String>(triggerKey);
    if (!nullToAbsent || fingerprint != null) {
      map['fingerprint'] = Variable<String>(fingerprint);
    }
    map['acknowledged'] = Variable<int>(acknowledged);
    return map;
  }

  DeviceReminderRequestsCompanion toCompanion(bool nullToAbsent) {
    return DeviceReminderRequestsCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      occurrenceId: Value(occurrenceId),
      triggerKey: Value(triggerKey),
      fingerprint: fingerprint == null && nullToAbsent
          ? const Value.absent()
          : Value(fingerprint),
      acknowledged: Value(acknowledged),
    );
  }

  factory DeviceReminderRequest.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeviceReminderRequest(
      id: serializer.fromJson<int>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      occurrenceId: serializer.fromJson<String>(json['occurrence_id']),
      triggerKey: serializer.fromJson<String>(json['trigger_key']),
      fingerprint: serializer.fromJson<String?>(json['fingerprint']),
      acknowledged: serializer.fromJson<int>(json['acknowledged']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'occurrence_id': serializer.toJson<String>(occurrenceId),
      'trigger_key': serializer.toJson<String>(triggerKey),
      'fingerprint': serializer.toJson<String?>(fingerprint),
      'acknowledged': serializer.toJson<int>(acknowledged),
    };
  }

  DeviceReminderRequest copyWith({
    int? id,
    String? ownerId,
    String? occurrenceId,
    String? triggerKey,
    Value<String?> fingerprint = const Value.absent(),
    int? acknowledged,
  }) => DeviceReminderRequest(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    occurrenceId: occurrenceId ?? this.occurrenceId,
    triggerKey: triggerKey ?? this.triggerKey,
    fingerprint: fingerprint.present ? fingerprint.value : this.fingerprint,
    acknowledged: acknowledged ?? this.acknowledged,
  );
  DeviceReminderRequest copyWithCompanion(
    DeviceReminderRequestsCompanion data,
  ) {
    return DeviceReminderRequest(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      occurrenceId: data.occurrenceId.present
          ? data.occurrenceId.value
          : this.occurrenceId,
      triggerKey: data.triggerKey.present
          ? data.triggerKey.value
          : this.triggerKey,
      fingerprint: data.fingerprint.present
          ? data.fingerprint.value
          : this.fingerprint,
      acknowledged: data.acknowledged.present
          ? data.acknowledged.value
          : this.acknowledged,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeviceReminderRequest(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('triggerKey: $triggerKey, ')
          ..write('fingerprint: $fingerprint, ')
          ..write('acknowledged: $acknowledged')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    occurrenceId,
    triggerKey,
    fingerprint,
    acknowledged,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeviceReminderRequest &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.occurrenceId == this.occurrenceId &&
          other.triggerKey == this.triggerKey &&
          other.fingerprint == this.fingerprint &&
          other.acknowledged == this.acknowledged);
}

class DeviceReminderRequestsCompanion
    extends UpdateCompanion<DeviceReminderRequest> {
  final Value<int> id;
  final Value<String> ownerId;
  final Value<String> occurrenceId;
  final Value<String> triggerKey;
  final Value<String?> fingerprint;
  final Value<int> acknowledged;
  const DeviceReminderRequestsCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.occurrenceId = const Value.absent(),
    this.triggerKey = const Value.absent(),
    this.fingerprint = const Value.absent(),
    this.acknowledged = const Value.absent(),
  });
  DeviceReminderRequestsCompanion.insert({
    this.id = const Value.absent(),
    required String ownerId,
    required String occurrenceId,
    required String triggerKey,
    this.fingerprint = const Value.absent(),
    this.acknowledged = const Value.absent(),
  }) : ownerId = Value(ownerId),
       occurrenceId = Value(occurrenceId),
       triggerKey = Value(triggerKey);
  static Insertable<DeviceReminderRequest> custom({
    Expression<int>? id,
    Expression<String>? ownerId,
    Expression<String>? occurrenceId,
    Expression<String>? triggerKey,
    Expression<String>? fingerprint,
    Expression<int>? acknowledged,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (occurrenceId != null) 'occurrence_id': occurrenceId,
      if (triggerKey != null) 'trigger_key': triggerKey,
      if (fingerprint != null) 'fingerprint': fingerprint,
      if (acknowledged != null) 'acknowledged': acknowledged,
    });
  }

  DeviceReminderRequestsCompanion copyWith({
    Value<int>? id,
    Value<String>? ownerId,
    Value<String>? occurrenceId,
    Value<String>? triggerKey,
    Value<String?>? fingerprint,
    Value<int>? acknowledged,
  }) {
    return DeviceReminderRequestsCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      occurrenceId: occurrenceId ?? this.occurrenceId,
      triggerKey: triggerKey ?? this.triggerKey,
      fingerprint: fingerprint ?? this.fingerprint,
      acknowledged: acknowledged ?? this.acknowledged,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (occurrenceId.present) {
      map['occurrence_id'] = Variable<String>(occurrenceId.value);
    }
    if (triggerKey.present) {
      map['trigger_key'] = Variable<String>(triggerKey.value);
    }
    if (fingerprint.present) {
      map['fingerprint'] = Variable<String>(fingerprint.value);
    }
    if (acknowledged.present) {
      map['acknowledged'] = Variable<int>(acknowledged.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeviceReminderRequestsCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('triggerKey: $triggerKey, ')
          ..write('fingerprint: $fingerprint, ')
          ..write('acknowledged: $acknowledged')
          ..write(')'))
        .toString();
  }
}

class WorkDeadlines extends Table with TableInfo<WorkDeadlines, WorkDeadline> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorkDeadlines(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_profiles(id)ON DELETE RESTRICT',
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _subtaskIdMeta = const VerificationMeta(
    'subtaskId',
  );
  late final GeneratedColumn<String> subtaskId = GeneratedColumn<String>(
    'subtask_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _civilDayMeta = const VerificationMeta(
    'civilDay',
  );
  late final GeneratedColumn<int> civilDay = GeneratedColumn<int>(
    'civil_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL CHECK (civil_day BETWEEN -719162 AND 2932896)',
  );
  static const VerificationMeta _minuteOfDayMeta = const VerificationMeta(
    'minuteOfDay',
  );
  late final GeneratedColumn<int> minuteOfDay = GeneratedColumn<int>(
    'minute_of_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _timezoneIdMeta = const VerificationMeta(
    'timezoneId',
  );
  late final GeneratedColumn<String> timezoneId = GeneratedColumn<String>(
    'timezone_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _dueMsMeta = const VerificationMeta('dueMs');
  late final GeneratedColumn<int> dueMs = GeneratedColumn<int>(
    'due_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    taskId,
    subtaskId,
    civilDay,
    minuteOfDay,
    timezoneId,
    dueMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'work_deadlines';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkDeadline> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    }
    if (data.containsKey('subtask_id')) {
      context.handle(
        _subtaskIdMeta,
        subtaskId.isAcceptableOrUnknown(data['subtask_id']!, _subtaskIdMeta),
      );
    }
    if (data.containsKey('civil_day')) {
      context.handle(
        _civilDayMeta,
        civilDay.isAcceptableOrUnknown(data['civil_day']!, _civilDayMeta),
      );
    } else if (isInserting) {
      context.missing(_civilDayMeta);
    }
    if (data.containsKey('minute_of_day')) {
      context.handle(
        _minuteOfDayMeta,
        minuteOfDay.isAcceptableOrUnknown(
          data['minute_of_day']!,
          _minuteOfDayMeta,
        ),
      );
    }
    if (data.containsKey('timezone_id')) {
      context.handle(
        _timezoneIdMeta,
        timezoneId.isAcceptableOrUnknown(data['timezone_id']!, _timezoneIdMeta),
      );
    }
    if (data.containsKey('due_ms')) {
      context.handle(
        _dueMsMeta,
        dueMs.isAcceptableOrUnknown(data['due_ms']!, _dueMsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkDeadline map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkDeadline(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      ),
      subtaskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtask_id'],
      ),
      civilDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}civil_day'],
      )!,
      minuteOfDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minute_of_day'],
      ),
      timezoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}timezone_id'],
      ),
      dueMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_ms'],
      ),
    );
  }

  @override
  WorkDeadlines createAlias(String alias) {
    return WorkDeadlines(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'CHECK((task_id IS NOT NULL AND subtask_id IS NULL AND id = \'task:\' || task_id)OR(subtask_id IS NOT NULL AND task_id IS NULL AND id = \'subtask:\' || subtask_id))',
    'CHECK((minute_of_day IS NULL AND timezone_id IS NULL AND due_ms IS NULL)OR(minute_of_day IS NOT NULL AND minute_of_day BETWEEN 0 AND 1439 AND timezone_id IS NOT NULL AND length(timezone_id) > 0 AND due_ms IS NOT NULL AND abs(due_ms -(civil_day * 86400000 + minute_of_day * 60000)) <= 93600000))',
    'FOREIGN KEY(task_id, owner_id)REFERENCES tasks(id, owner_id)ON DELETE CASCADE',
    'FOREIGN KEY(subtask_id, owner_id)REFERENCES subtasks(id, owner_id)ON DELETE CASCADE',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class WorkDeadline extends DataClass implements Insertable<WorkDeadline> {
  final String id;
  final String ownerId;
  final String? taskId;
  final String? subtaskId;
  final int civilDay;
  final int? minuteOfDay;
  final String? timezoneId;
  final int? dueMs;
  const WorkDeadline({
    required this.id,
    required this.ownerId,
    this.taskId,
    this.subtaskId,
    required this.civilDay,
    this.minuteOfDay,
    this.timezoneId,
    this.dueMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    if (!nullToAbsent || taskId != null) {
      map['task_id'] = Variable<String>(taskId);
    }
    if (!nullToAbsent || subtaskId != null) {
      map['subtask_id'] = Variable<String>(subtaskId);
    }
    map['civil_day'] = Variable<int>(civilDay);
    if (!nullToAbsent || minuteOfDay != null) {
      map['minute_of_day'] = Variable<int>(minuteOfDay);
    }
    if (!nullToAbsent || timezoneId != null) {
      map['timezone_id'] = Variable<String>(timezoneId);
    }
    if (!nullToAbsent || dueMs != null) {
      map['due_ms'] = Variable<int>(dueMs);
    }
    return map;
  }

  WorkDeadlinesCompanion toCompanion(bool nullToAbsent) {
    return WorkDeadlinesCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      taskId: taskId == null && nullToAbsent
          ? const Value.absent()
          : Value(taskId),
      subtaskId: subtaskId == null && nullToAbsent
          ? const Value.absent()
          : Value(subtaskId),
      civilDay: Value(civilDay),
      minuteOfDay: minuteOfDay == null && nullToAbsent
          ? const Value.absent()
          : Value(minuteOfDay),
      timezoneId: timezoneId == null && nullToAbsent
          ? const Value.absent()
          : Value(timezoneId),
      dueMs: dueMs == null && nullToAbsent
          ? const Value.absent()
          : Value(dueMs),
    );
  }

  factory WorkDeadline.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkDeadline(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      taskId: serializer.fromJson<String?>(json['task_id']),
      subtaskId: serializer.fromJson<String?>(json['subtask_id']),
      civilDay: serializer.fromJson<int>(json['civil_day']),
      minuteOfDay: serializer.fromJson<int?>(json['minute_of_day']),
      timezoneId: serializer.fromJson<String?>(json['timezone_id']),
      dueMs: serializer.fromJson<int?>(json['due_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'task_id': serializer.toJson<String?>(taskId),
      'subtask_id': serializer.toJson<String?>(subtaskId),
      'civil_day': serializer.toJson<int>(civilDay),
      'minute_of_day': serializer.toJson<int?>(minuteOfDay),
      'timezone_id': serializer.toJson<String?>(timezoneId),
      'due_ms': serializer.toJson<int?>(dueMs),
    };
  }

  WorkDeadline copyWith({
    String? id,
    String? ownerId,
    Value<String?> taskId = const Value.absent(),
    Value<String?> subtaskId = const Value.absent(),
    int? civilDay,
    Value<int?> minuteOfDay = const Value.absent(),
    Value<String?> timezoneId = const Value.absent(),
    Value<int?> dueMs = const Value.absent(),
  }) => WorkDeadline(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    taskId: taskId.present ? taskId.value : this.taskId,
    subtaskId: subtaskId.present ? subtaskId.value : this.subtaskId,
    civilDay: civilDay ?? this.civilDay,
    minuteOfDay: minuteOfDay.present ? minuteOfDay.value : this.minuteOfDay,
    timezoneId: timezoneId.present ? timezoneId.value : this.timezoneId,
    dueMs: dueMs.present ? dueMs.value : this.dueMs,
  );
  WorkDeadline copyWithCompanion(WorkDeadlinesCompanion data) {
    return WorkDeadline(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      subtaskId: data.subtaskId.present ? data.subtaskId.value : this.subtaskId,
      civilDay: data.civilDay.present ? data.civilDay.value : this.civilDay,
      minuteOfDay: data.minuteOfDay.present
          ? data.minuteOfDay.value
          : this.minuteOfDay,
      timezoneId: data.timezoneId.present
          ? data.timezoneId.value
          : this.timezoneId,
      dueMs: data.dueMs.present ? data.dueMs.value : this.dueMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkDeadline(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('taskId: $taskId, ')
          ..write('subtaskId: $subtaskId, ')
          ..write('civilDay: $civilDay, ')
          ..write('minuteOfDay: $minuteOfDay, ')
          ..write('timezoneId: $timezoneId, ')
          ..write('dueMs: $dueMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    taskId,
    subtaskId,
    civilDay,
    minuteOfDay,
    timezoneId,
    dueMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkDeadline &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.taskId == this.taskId &&
          other.subtaskId == this.subtaskId &&
          other.civilDay == this.civilDay &&
          other.minuteOfDay == this.minuteOfDay &&
          other.timezoneId == this.timezoneId &&
          other.dueMs == this.dueMs);
}

class WorkDeadlinesCompanion extends UpdateCompanion<WorkDeadline> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String?> taskId;
  final Value<String?> subtaskId;
  final Value<int> civilDay;
  final Value<int?> minuteOfDay;
  final Value<String?> timezoneId;
  final Value<int?> dueMs;
  final Value<int> rowid;
  const WorkDeadlinesCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.taskId = const Value.absent(),
    this.subtaskId = const Value.absent(),
    this.civilDay = const Value.absent(),
    this.minuteOfDay = const Value.absent(),
    this.timezoneId = const Value.absent(),
    this.dueMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkDeadlinesCompanion.insert({
    required String id,
    required String ownerId,
    this.taskId = const Value.absent(),
    this.subtaskId = const Value.absent(),
    required int civilDay,
    this.minuteOfDay = const Value.absent(),
    this.timezoneId = const Value.absent(),
    this.dueMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       civilDay = Value(civilDay);
  static Insertable<WorkDeadline> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? taskId,
    Expression<String>? subtaskId,
    Expression<int>? civilDay,
    Expression<int>? minuteOfDay,
    Expression<String>? timezoneId,
    Expression<int>? dueMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (taskId != null) 'task_id': taskId,
      if (subtaskId != null) 'subtask_id': subtaskId,
      if (civilDay != null) 'civil_day': civilDay,
      if (minuteOfDay != null) 'minute_of_day': minuteOfDay,
      if (timezoneId != null) 'timezone_id': timezoneId,
      if (dueMs != null) 'due_ms': dueMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkDeadlinesCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String?>? taskId,
    Value<String?>? subtaskId,
    Value<int>? civilDay,
    Value<int?>? minuteOfDay,
    Value<String?>? timezoneId,
    Value<int?>? dueMs,
    Value<int>? rowid,
  }) {
    return WorkDeadlinesCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      taskId: taskId ?? this.taskId,
      subtaskId: subtaskId ?? this.subtaskId,
      civilDay: civilDay ?? this.civilDay,
      minuteOfDay: minuteOfDay ?? this.minuteOfDay,
      timezoneId: timezoneId ?? this.timezoneId,
      dueMs: dueMs ?? this.dueMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (subtaskId.present) {
      map['subtask_id'] = Variable<String>(subtaskId.value);
    }
    if (civilDay.present) {
      map['civil_day'] = Variable<int>(civilDay.value);
    }
    if (minuteOfDay.present) {
      map['minute_of_day'] = Variable<int>(minuteOfDay.value);
    }
    if (timezoneId.present) {
      map['timezone_id'] = Variable<String>(timezoneId.value);
    }
    if (dueMs.present) {
      map['due_ms'] = Variable<int>(dueMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkDeadlinesCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('taskId: $taskId, ')
          ..write('subtaskId: $subtaskId, ')
          ..write('civilDay: $civilDay, ')
          ..write('minuteOfDay: $minuteOfDay, ')
          ..write('timezoneId: $timezoneId, ')
          ..write('dueMs: $dueMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class TimerClockEvents extends Table
    with TableInfo<TimerClockEvents, TimerClockEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  TimerClockEvents(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _segmentIdMeta = const VerificationMeta(
    'segmentId',
  );
  late final GeneratedColumn<String> segmentId = GeneratedColumn<String>(
    'segment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES time_segments(id)ON DELETE RESTRICT',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL CHECK (kind IN (\'reconstructed\', \'anomaly\'))',
  );
  static const VerificationMeta _observedAtMsMeta = const VerificationMeta(
    'observedAtMs',
  );
  late final GeneratedColumn<int> observedAtMs = GeneratedColumn<int>(
    'observed_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _expectedAtMsMeta = const VerificationMeta(
    'expectedAtMs',
  );
  late final GeneratedColumn<int> expectedAtMs = GeneratedColumn<int>(
    'expected_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _resolutionMeta = const VerificationMeta(
    'resolution',
  );
  late final GeneratedColumn<String> resolution = GeneratedColumn<String>(
    'resolution',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints:
        'CHECK (resolution IN (\'revalidated\', \'discarded\', \'confirmed\'))',
  );
  static const VerificationMeta _resolvedAtMsMeta = const VerificationMeta(
    'resolvedAtMs',
  );
  late final GeneratedColumn<int> resolvedAtMs = GeneratedColumn<int>(
    'resolved_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _creditedEndMsMeta = const VerificationMeta(
    'creditedEndMs',
  );
  late final GeneratedColumn<int> creditedEndMs = GeneratedColumn<int>(
    'credited_end_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    segmentId,
    kind,
    observedAtMs,
    expectedAtMs,
    resolution,
    resolvedAtMs,
    creditedEndMs,
    reason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'timer_clock_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<TimerClockEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('segment_id')) {
      context.handle(
        _segmentIdMeta,
        segmentId.isAcceptableOrUnknown(data['segment_id']!, _segmentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_segmentIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('observed_at_ms')) {
      context.handle(
        _observedAtMsMeta,
        observedAtMs.isAcceptableOrUnknown(
          data['observed_at_ms']!,
          _observedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_observedAtMsMeta);
    }
    if (data.containsKey('expected_at_ms')) {
      context.handle(
        _expectedAtMsMeta,
        expectedAtMs.isAcceptableOrUnknown(
          data['expected_at_ms']!,
          _expectedAtMsMeta,
        ),
      );
    }
    if (data.containsKey('resolution')) {
      context.handle(
        _resolutionMeta,
        resolution.isAcceptableOrUnknown(data['resolution']!, _resolutionMeta),
      );
    }
    if (data.containsKey('resolved_at_ms')) {
      context.handle(
        _resolvedAtMsMeta,
        resolvedAtMs.isAcceptableOrUnknown(
          data['resolved_at_ms']!,
          _resolvedAtMsMeta,
        ),
      );
    }
    if (data.containsKey('credited_end_ms')) {
      context.handle(
        _creditedEndMsMeta,
        creditedEndMs.isAcceptableOrUnknown(
          data['credited_end_ms']!,
          _creditedEndMsMeta,
        ),
      );
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TimerClockEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TimerClockEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      segmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}segment_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      observedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}observed_at_ms'],
      )!,
      expectedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expected_at_ms'],
      ),
      resolution: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resolution'],
      ),
      resolvedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}resolved_at_ms'],
      ),
      creditedEndMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}credited_end_ms'],
      ),
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      ),
    );
  }

  @override
  TimerClockEvents createAlias(String alias) {
    return TimerClockEvents(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'CHECK((kind = \'reconstructed\' AND expected_at_ms IS NULL AND resolution IS NULL AND resolved_at_ms IS NULL AND credited_end_ms IS NULL AND reason IS NULL)OR(kind = \'anomaly\' AND((resolution IS NULL AND resolved_at_ms IS NULL AND credited_end_ms IS NULL AND reason IS NULL)OR(resolution IS NOT NULL AND resolved_at_ms IS NOT NULL AND((resolution = \'revalidated\' AND credited_end_ms IS NULL AND reason IS NULL)OR(resolution = \'discarded\' AND credited_end_ms IS NOT NULL AND reason IS NULL)OR(resolution = \'confirmed\' AND credited_end_ms IS NOT NULL AND reason IS NOT NULL AND length(trim(reason)) > 0))))))',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class TimerClockEvent extends DataClass implements Insertable<TimerClockEvent> {
  final String id;
  final String segmentId;
  final String kind;
  final int observedAtMs;
  final int? expectedAtMs;
  final String? resolution;
  final int? resolvedAtMs;
  final int? creditedEndMs;
  final String? reason;
  const TimerClockEvent({
    required this.id,
    required this.segmentId,
    required this.kind,
    required this.observedAtMs,
    this.expectedAtMs,
    this.resolution,
    this.resolvedAtMs,
    this.creditedEndMs,
    this.reason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['segment_id'] = Variable<String>(segmentId);
    map['kind'] = Variable<String>(kind);
    map['observed_at_ms'] = Variable<int>(observedAtMs);
    if (!nullToAbsent || expectedAtMs != null) {
      map['expected_at_ms'] = Variable<int>(expectedAtMs);
    }
    if (!nullToAbsent || resolution != null) {
      map['resolution'] = Variable<String>(resolution);
    }
    if (!nullToAbsent || resolvedAtMs != null) {
      map['resolved_at_ms'] = Variable<int>(resolvedAtMs);
    }
    if (!nullToAbsent || creditedEndMs != null) {
      map['credited_end_ms'] = Variable<int>(creditedEndMs);
    }
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    return map;
  }

  TimerClockEventsCompanion toCompanion(bool nullToAbsent) {
    return TimerClockEventsCompanion(
      id: Value(id),
      segmentId: Value(segmentId),
      kind: Value(kind),
      observedAtMs: Value(observedAtMs),
      expectedAtMs: expectedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(expectedAtMs),
      resolution: resolution == null && nullToAbsent
          ? const Value.absent()
          : Value(resolution),
      resolvedAtMs: resolvedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedAtMs),
      creditedEndMs: creditedEndMs == null && nullToAbsent
          ? const Value.absent()
          : Value(creditedEndMs),
      reason: reason == null && nullToAbsent
          ? const Value.absent()
          : Value(reason),
    );
  }

  factory TimerClockEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TimerClockEvent(
      id: serializer.fromJson<String>(json['id']),
      segmentId: serializer.fromJson<String>(json['segment_id']),
      kind: serializer.fromJson<String>(json['kind']),
      observedAtMs: serializer.fromJson<int>(json['observed_at_ms']),
      expectedAtMs: serializer.fromJson<int?>(json['expected_at_ms']),
      resolution: serializer.fromJson<String?>(json['resolution']),
      resolvedAtMs: serializer.fromJson<int?>(json['resolved_at_ms']),
      creditedEndMs: serializer.fromJson<int?>(json['credited_end_ms']),
      reason: serializer.fromJson<String?>(json['reason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'segment_id': serializer.toJson<String>(segmentId),
      'kind': serializer.toJson<String>(kind),
      'observed_at_ms': serializer.toJson<int>(observedAtMs),
      'expected_at_ms': serializer.toJson<int?>(expectedAtMs),
      'resolution': serializer.toJson<String?>(resolution),
      'resolved_at_ms': serializer.toJson<int?>(resolvedAtMs),
      'credited_end_ms': serializer.toJson<int?>(creditedEndMs),
      'reason': serializer.toJson<String?>(reason),
    };
  }

  TimerClockEvent copyWith({
    String? id,
    String? segmentId,
    String? kind,
    int? observedAtMs,
    Value<int?> expectedAtMs = const Value.absent(),
    Value<String?> resolution = const Value.absent(),
    Value<int?> resolvedAtMs = const Value.absent(),
    Value<int?> creditedEndMs = const Value.absent(),
    Value<String?> reason = const Value.absent(),
  }) => TimerClockEvent(
    id: id ?? this.id,
    segmentId: segmentId ?? this.segmentId,
    kind: kind ?? this.kind,
    observedAtMs: observedAtMs ?? this.observedAtMs,
    expectedAtMs: expectedAtMs.present ? expectedAtMs.value : this.expectedAtMs,
    resolution: resolution.present ? resolution.value : this.resolution,
    resolvedAtMs: resolvedAtMs.present ? resolvedAtMs.value : this.resolvedAtMs,
    creditedEndMs: creditedEndMs.present
        ? creditedEndMs.value
        : this.creditedEndMs,
    reason: reason.present ? reason.value : this.reason,
  );
  TimerClockEvent copyWithCompanion(TimerClockEventsCompanion data) {
    return TimerClockEvent(
      id: data.id.present ? data.id.value : this.id,
      segmentId: data.segmentId.present ? data.segmentId.value : this.segmentId,
      kind: data.kind.present ? data.kind.value : this.kind,
      observedAtMs: data.observedAtMs.present
          ? data.observedAtMs.value
          : this.observedAtMs,
      expectedAtMs: data.expectedAtMs.present
          ? data.expectedAtMs.value
          : this.expectedAtMs,
      resolution: data.resolution.present
          ? data.resolution.value
          : this.resolution,
      resolvedAtMs: data.resolvedAtMs.present
          ? data.resolvedAtMs.value
          : this.resolvedAtMs,
      creditedEndMs: data.creditedEndMs.present
          ? data.creditedEndMs.value
          : this.creditedEndMs,
      reason: data.reason.present ? data.reason.value : this.reason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TimerClockEvent(')
          ..write('id: $id, ')
          ..write('segmentId: $segmentId, ')
          ..write('kind: $kind, ')
          ..write('observedAtMs: $observedAtMs, ')
          ..write('expectedAtMs: $expectedAtMs, ')
          ..write('resolution: $resolution, ')
          ..write('resolvedAtMs: $resolvedAtMs, ')
          ..write('creditedEndMs: $creditedEndMs, ')
          ..write('reason: $reason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    segmentId,
    kind,
    observedAtMs,
    expectedAtMs,
    resolution,
    resolvedAtMs,
    creditedEndMs,
    reason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TimerClockEvent &&
          other.id == this.id &&
          other.segmentId == this.segmentId &&
          other.kind == this.kind &&
          other.observedAtMs == this.observedAtMs &&
          other.expectedAtMs == this.expectedAtMs &&
          other.resolution == this.resolution &&
          other.resolvedAtMs == this.resolvedAtMs &&
          other.creditedEndMs == this.creditedEndMs &&
          other.reason == this.reason);
}

class TimerClockEventsCompanion extends UpdateCompanion<TimerClockEvent> {
  final Value<String> id;
  final Value<String> segmentId;
  final Value<String> kind;
  final Value<int> observedAtMs;
  final Value<int?> expectedAtMs;
  final Value<String?> resolution;
  final Value<int?> resolvedAtMs;
  final Value<int?> creditedEndMs;
  final Value<String?> reason;
  final Value<int> rowid;
  const TimerClockEventsCompanion({
    this.id = const Value.absent(),
    this.segmentId = const Value.absent(),
    this.kind = const Value.absent(),
    this.observedAtMs = const Value.absent(),
    this.expectedAtMs = const Value.absent(),
    this.resolution = const Value.absent(),
    this.resolvedAtMs = const Value.absent(),
    this.creditedEndMs = const Value.absent(),
    this.reason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TimerClockEventsCompanion.insert({
    required String id,
    required String segmentId,
    required String kind,
    required int observedAtMs,
    this.expectedAtMs = const Value.absent(),
    this.resolution = const Value.absent(),
    this.resolvedAtMs = const Value.absent(),
    this.creditedEndMs = const Value.absent(),
    this.reason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       segmentId = Value(segmentId),
       kind = Value(kind),
       observedAtMs = Value(observedAtMs);
  static Insertable<TimerClockEvent> custom({
    Expression<String>? id,
    Expression<String>? segmentId,
    Expression<String>? kind,
    Expression<int>? observedAtMs,
    Expression<int>? expectedAtMs,
    Expression<String>? resolution,
    Expression<int>? resolvedAtMs,
    Expression<int>? creditedEndMs,
    Expression<String>? reason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (segmentId != null) 'segment_id': segmentId,
      if (kind != null) 'kind': kind,
      if (observedAtMs != null) 'observed_at_ms': observedAtMs,
      if (expectedAtMs != null) 'expected_at_ms': expectedAtMs,
      if (resolution != null) 'resolution': resolution,
      if (resolvedAtMs != null) 'resolved_at_ms': resolvedAtMs,
      if (creditedEndMs != null) 'credited_end_ms': creditedEndMs,
      if (reason != null) 'reason': reason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TimerClockEventsCompanion copyWith({
    Value<String>? id,
    Value<String>? segmentId,
    Value<String>? kind,
    Value<int>? observedAtMs,
    Value<int?>? expectedAtMs,
    Value<String?>? resolution,
    Value<int?>? resolvedAtMs,
    Value<int?>? creditedEndMs,
    Value<String?>? reason,
    Value<int>? rowid,
  }) {
    return TimerClockEventsCompanion(
      id: id ?? this.id,
      segmentId: segmentId ?? this.segmentId,
      kind: kind ?? this.kind,
      observedAtMs: observedAtMs ?? this.observedAtMs,
      expectedAtMs: expectedAtMs ?? this.expectedAtMs,
      resolution: resolution ?? this.resolution,
      resolvedAtMs: resolvedAtMs ?? this.resolvedAtMs,
      creditedEndMs: creditedEndMs ?? this.creditedEndMs,
      reason: reason ?? this.reason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (segmentId.present) {
      map['segment_id'] = Variable<String>(segmentId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (observedAtMs.present) {
      map['observed_at_ms'] = Variable<int>(observedAtMs.value);
    }
    if (expectedAtMs.present) {
      map['expected_at_ms'] = Variable<int>(expectedAtMs.value);
    }
    if (resolution.present) {
      map['resolution'] = Variable<String>(resolution.value);
    }
    if (resolvedAtMs.present) {
      map['resolved_at_ms'] = Variable<int>(resolvedAtMs.value);
    }
    if (creditedEndMs.present) {
      map['credited_end_ms'] = Variable<int>(creditedEndMs.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TimerClockEventsCompanion(')
          ..write('id: $id, ')
          ..write('segmentId: $segmentId, ')
          ..write('kind: $kind, ')
          ..write('observedAtMs: $observedAtMs, ')
          ..write('expectedAtMs: $expectedAtMs, ')
          ..write('resolution: $resolution, ')
          ..write('resolvedAtMs: $resolvedAtMs, ')
          ..write('creditedEndMs: $creditedEndMs, ')
          ..write('reason: $reason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ScheduleLifecycleCutoffs extends Table
    with TableInfo<ScheduleLifecycleCutoffs, ScheduleLifecycleCutoff> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ScheduleLifecycleCutoffs(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scheduleIdMeta = const VerificationMeta(
    'scheduleId',
  );
  late final GeneratedColumn<String> scheduleId = GeneratedColumn<String>(
    'schedule_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _cutoffMsMeta = const VerificationMeta(
    'cutoffMs',
  );
  late final GeneratedColumn<int> cutoffMs = GeneratedColumn<int>(
    'cutoff_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _cutoffDayMeta = const VerificationMeta(
    'cutoffDay',
  );
  late final GeneratedColumn<int> cutoffDay = GeneratedColumn<int>(
    'cutoff_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    scheduleId,
    ownerId,
    cutoffMs,
    cutoffDay,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'schedule_lifecycle_cutoffs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduleLifecycleCutoff> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('schedule_id')) {
      context.handle(
        _scheduleIdMeta,
        scheduleId.isAcceptableOrUnknown(data['schedule_id']!, _scheduleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_scheduleIdMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('cutoff_ms')) {
      context.handle(
        _cutoffMsMeta,
        cutoffMs.isAcceptableOrUnknown(data['cutoff_ms']!, _cutoffMsMeta),
      );
    } else if (isInserting) {
      context.missing(_cutoffMsMeta);
    }
    if (data.containsKey('cutoff_day')) {
      context.handle(
        _cutoffDayMeta,
        cutoffDay.isAcceptableOrUnknown(data['cutoff_day']!, _cutoffDayMeta),
      );
    } else if (isInserting) {
      context.missing(_cutoffDayMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scheduleId};
  @override
  ScheduleLifecycleCutoff map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduleLifecycleCutoff(
      scheduleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}schedule_id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      cutoffMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cutoff_ms'],
      )!,
      cutoffDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cutoff_day'],
      )!,
    );
  }

  @override
  ScheduleLifecycleCutoffs createAlias(String alias) {
    return ScheduleLifecycleCutoffs(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(schedule_id, owner_id)REFERENCES schedules(id, owner_id)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class ScheduleLifecycleCutoff extends DataClass
    implements Insertable<ScheduleLifecycleCutoff> {
  final String scheduleId;
  final String ownerId;
  final int cutoffMs;
  final int cutoffDay;
  const ScheduleLifecycleCutoff({
    required this.scheduleId,
    required this.ownerId,
    required this.cutoffMs,
    required this.cutoffDay,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['schedule_id'] = Variable<String>(scheduleId);
    map['owner_id'] = Variable<String>(ownerId);
    map['cutoff_ms'] = Variable<int>(cutoffMs);
    map['cutoff_day'] = Variable<int>(cutoffDay);
    return map;
  }

  ScheduleLifecycleCutoffsCompanion toCompanion(bool nullToAbsent) {
    return ScheduleLifecycleCutoffsCompanion(
      scheduleId: Value(scheduleId),
      ownerId: Value(ownerId),
      cutoffMs: Value(cutoffMs),
      cutoffDay: Value(cutoffDay),
    );
  }

  factory ScheduleLifecycleCutoff.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduleLifecycleCutoff(
      scheduleId: serializer.fromJson<String>(json['schedule_id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      cutoffMs: serializer.fromJson<int>(json['cutoff_ms']),
      cutoffDay: serializer.fromJson<int>(json['cutoff_day']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'schedule_id': serializer.toJson<String>(scheduleId),
      'owner_id': serializer.toJson<String>(ownerId),
      'cutoff_ms': serializer.toJson<int>(cutoffMs),
      'cutoff_day': serializer.toJson<int>(cutoffDay),
    };
  }

  ScheduleLifecycleCutoff copyWith({
    String? scheduleId,
    String? ownerId,
    int? cutoffMs,
    int? cutoffDay,
  }) => ScheduleLifecycleCutoff(
    scheduleId: scheduleId ?? this.scheduleId,
    ownerId: ownerId ?? this.ownerId,
    cutoffMs: cutoffMs ?? this.cutoffMs,
    cutoffDay: cutoffDay ?? this.cutoffDay,
  );
  ScheduleLifecycleCutoff copyWithCompanion(
    ScheduleLifecycleCutoffsCompanion data,
  ) {
    return ScheduleLifecycleCutoff(
      scheduleId: data.scheduleId.present
          ? data.scheduleId.value
          : this.scheduleId,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      cutoffMs: data.cutoffMs.present ? data.cutoffMs.value : this.cutoffMs,
      cutoffDay: data.cutoffDay.present ? data.cutoffDay.value : this.cutoffDay,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleLifecycleCutoff(')
          ..write('scheduleId: $scheduleId, ')
          ..write('ownerId: $ownerId, ')
          ..write('cutoffMs: $cutoffMs, ')
          ..write('cutoffDay: $cutoffDay')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(scheduleId, ownerId, cutoffMs, cutoffDay);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduleLifecycleCutoff &&
          other.scheduleId == this.scheduleId &&
          other.ownerId == this.ownerId &&
          other.cutoffMs == this.cutoffMs &&
          other.cutoffDay == this.cutoffDay);
}

class ScheduleLifecycleCutoffsCompanion
    extends UpdateCompanion<ScheduleLifecycleCutoff> {
  final Value<String> scheduleId;
  final Value<String> ownerId;
  final Value<int> cutoffMs;
  final Value<int> cutoffDay;
  final Value<int> rowid;
  const ScheduleLifecycleCutoffsCompanion({
    this.scheduleId = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.cutoffMs = const Value.absent(),
    this.cutoffDay = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScheduleLifecycleCutoffsCompanion.insert({
    required String scheduleId,
    required String ownerId,
    required int cutoffMs,
    required int cutoffDay,
    this.rowid = const Value.absent(),
  }) : scheduleId = Value(scheduleId),
       ownerId = Value(ownerId),
       cutoffMs = Value(cutoffMs),
       cutoffDay = Value(cutoffDay);
  static Insertable<ScheduleLifecycleCutoff> custom({
    Expression<String>? scheduleId,
    Expression<String>? ownerId,
    Expression<int>? cutoffMs,
    Expression<int>? cutoffDay,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scheduleId != null) 'schedule_id': scheduleId,
      if (ownerId != null) 'owner_id': ownerId,
      if (cutoffMs != null) 'cutoff_ms': cutoffMs,
      if (cutoffDay != null) 'cutoff_day': cutoffDay,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScheduleLifecycleCutoffsCompanion copyWith({
    Value<String>? scheduleId,
    Value<String>? ownerId,
    Value<int>? cutoffMs,
    Value<int>? cutoffDay,
    Value<int>? rowid,
  }) {
    return ScheduleLifecycleCutoffsCompanion(
      scheduleId: scheduleId ?? this.scheduleId,
      ownerId: ownerId ?? this.ownerId,
      cutoffMs: cutoffMs ?? this.cutoffMs,
      cutoffDay: cutoffDay ?? this.cutoffDay,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scheduleId.present) {
      map['schedule_id'] = Variable<String>(scheduleId.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (cutoffMs.present) {
      map['cutoff_ms'] = Variable<int>(cutoffMs.value);
    }
    if (cutoffDay.present) {
      map['cutoff_day'] = Variable<int>(cutoffDay.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleLifecycleCutoffsCompanion(')
          ..write('scheduleId: $scheduleId, ')
          ..write('ownerId: $ownerId, ')
          ..write('cutoffMs: $cutoffMs, ')
          ..write('cutoffDay: $cutoffDay, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class WorkEffortEstimates extends Table
    with TableInfo<WorkEffortEstimates, WorkEffortEstimate> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorkEffortEstimates(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _subtaskIdMeta = const VerificationMeta(
    'subtaskId',
  );
  late final GeneratedColumn<String> subtaskId = GeneratedColumn<String>(
    'subtask_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _minutesMeta = const VerificationMeta(
    'minutes',
  );
  late final GeneratedColumn<int> minutes = GeneratedColumn<int>(
    'minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (minutes BETWEEN 1 AND 525600)',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    taskId,
    subtaskId,
    minutes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'work_effort_estimates';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkEffortEstimate> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    }
    if (data.containsKey('subtask_id')) {
      context.handle(
        _subtaskIdMeta,
        subtaskId.isAcceptableOrUnknown(data['subtask_id']!, _subtaskIdMeta),
      );
    }
    if (data.containsKey('minutes')) {
      context.handle(
        _minutesMeta,
        minutes.isAcceptableOrUnknown(data['minutes']!, _minutesMeta),
      );
    } else if (isInserting) {
      context.missing(_minutesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkEffortEstimate map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkEffortEstimate(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      ),
      subtaskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtask_id'],
      ),
      minutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minutes'],
      )!,
    );
  }

  @override
  WorkEffortEstimates createAlias(String alias) {
    return WorkEffortEstimates(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'CHECK((task_id IS NOT NULL AND subtask_id IS NULL AND id = \'task:\' || task_id)OR(task_id IS NULL AND subtask_id IS NOT NULL AND id = \'subtask:\' || subtask_id))',
    'FOREIGN KEY(task_id, owner_id)REFERENCES tasks(id, owner_id)ON DELETE CASCADE',
    'FOREIGN KEY(subtask_id, owner_id)REFERENCES subtasks(id, owner_id)ON DELETE CASCADE',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class WorkEffortEstimate extends DataClass
    implements Insertable<WorkEffortEstimate> {
  final String id;
  final String ownerId;
  final String? taskId;
  final String? subtaskId;
  final int minutes;
  const WorkEffortEstimate({
    required this.id,
    required this.ownerId,
    this.taskId,
    this.subtaskId,
    required this.minutes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    if (!nullToAbsent || taskId != null) {
      map['task_id'] = Variable<String>(taskId);
    }
    if (!nullToAbsent || subtaskId != null) {
      map['subtask_id'] = Variable<String>(subtaskId);
    }
    map['minutes'] = Variable<int>(minutes);
    return map;
  }

  WorkEffortEstimatesCompanion toCompanion(bool nullToAbsent) {
    return WorkEffortEstimatesCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      taskId: taskId == null && nullToAbsent
          ? const Value.absent()
          : Value(taskId),
      subtaskId: subtaskId == null && nullToAbsent
          ? const Value.absent()
          : Value(subtaskId),
      minutes: Value(minutes),
    );
  }

  factory WorkEffortEstimate.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkEffortEstimate(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      taskId: serializer.fromJson<String?>(json['task_id']),
      subtaskId: serializer.fromJson<String?>(json['subtask_id']),
      minutes: serializer.fromJson<int>(json['minutes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'task_id': serializer.toJson<String?>(taskId),
      'subtask_id': serializer.toJson<String?>(subtaskId),
      'minutes': serializer.toJson<int>(minutes),
    };
  }

  WorkEffortEstimate copyWith({
    String? id,
    String? ownerId,
    Value<String?> taskId = const Value.absent(),
    Value<String?> subtaskId = const Value.absent(),
    int? minutes,
  }) => WorkEffortEstimate(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    taskId: taskId.present ? taskId.value : this.taskId,
    subtaskId: subtaskId.present ? subtaskId.value : this.subtaskId,
    minutes: minutes ?? this.minutes,
  );
  WorkEffortEstimate copyWithCompanion(WorkEffortEstimatesCompanion data) {
    return WorkEffortEstimate(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      subtaskId: data.subtaskId.present ? data.subtaskId.value : this.subtaskId,
      minutes: data.minutes.present ? data.minutes.value : this.minutes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkEffortEstimate(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('taskId: $taskId, ')
          ..write('subtaskId: $subtaskId, ')
          ..write('minutes: $minutes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, ownerId, taskId, subtaskId, minutes);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkEffortEstimate &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.taskId == this.taskId &&
          other.subtaskId == this.subtaskId &&
          other.minutes == this.minutes);
}

class WorkEffortEstimatesCompanion extends UpdateCompanion<WorkEffortEstimate> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String?> taskId;
  final Value<String?> subtaskId;
  final Value<int> minutes;
  final Value<int> rowid;
  const WorkEffortEstimatesCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.taskId = const Value.absent(),
    this.subtaskId = const Value.absent(),
    this.minutes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkEffortEstimatesCompanion.insert({
    required String id,
    required String ownerId,
    this.taskId = const Value.absent(),
    this.subtaskId = const Value.absent(),
    required int minutes,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       minutes = Value(minutes);
  static Insertable<WorkEffortEstimate> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? taskId,
    Expression<String>? subtaskId,
    Expression<int>? minutes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (taskId != null) 'task_id': taskId,
      if (subtaskId != null) 'subtask_id': subtaskId,
      if (minutes != null) 'minutes': minutes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkEffortEstimatesCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String?>? taskId,
    Value<String?>? subtaskId,
    Value<int>? minutes,
    Value<int>? rowid,
  }) {
    return WorkEffortEstimatesCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      taskId: taskId ?? this.taskId,
      subtaskId: subtaskId ?? this.subtaskId,
      minutes: minutes ?? this.minutes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (subtaskId.present) {
      map['subtask_id'] = Variable<String>(subtaskId.value);
    }
    if (minutes.present) {
      map['minutes'] = Variable<int>(minutes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkEffortEstimatesCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('taskId: $taskId, ')
          ..write('subtaskId: $subtaskId, ')
          ..write('minutes: $minutes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class TimeOrganizationAttributions extends Table
    with TableInfo<TimeOrganizationAttributions, TimeOrganizationAttribution> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  TimeOrganizationAttributions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _segmentIdMeta = const VerificationMeta(
    'segmentId',
  );
  late final GeneratedColumn<String> segmentId = GeneratedColumn<String>(
    'segment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES time_segments(id)ON DELETE RESTRICT',
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (revision >= 0)',
  );
  static const VerificationMeta _capturedAtMsMeta = const VerificationMeta(
    'capturedAtMs',
  );
  late final GeneratedColumn<int> capturedAtMs = GeneratedColumn<int>(
    'captured_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _projectIdMeta = const VerificationMeta(
    'projectId',
  );
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
    'project_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _projectTitleMeta = const VerificationMeta(
    'projectTitle',
  );
  late final GeneratedColumn<String> projectTitle = GeneratedColumn<String>(
    'project_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _categoryTitleMeta = const VerificationMeta(
    'categoryTitle',
  );
  late final GeneratedColumn<String> categoryTitle = GeneratedColumn<String>(
    'category_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _tagsJsonMeta = const VerificationMeta(
    'tagsJson',
  );
  late final GeneratedColumn<String> tagsJson = GeneratedColumn<String>(
    'tags_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    segmentId,
    revision,
    capturedAtMs,
    projectId,
    projectTitle,
    categoryId,
    categoryTitle,
    tagsJson,
    reason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'time_organization_attributions';
  @override
  VerificationContext validateIntegrity(
    Insertable<TimeOrganizationAttribution> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('segment_id')) {
      context.handle(
        _segmentIdMeta,
        segmentId.isAcceptableOrUnknown(data['segment_id']!, _segmentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_segmentIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('captured_at_ms')) {
      context.handle(
        _capturedAtMsMeta,
        capturedAtMs.isAcceptableOrUnknown(
          data['captured_at_ms']!,
          _capturedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_capturedAtMsMeta);
    }
    if (data.containsKey('project_id')) {
      context.handle(
        _projectIdMeta,
        projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta),
      );
    }
    if (data.containsKey('project_title')) {
      context.handle(
        _projectTitleMeta,
        projectTitle.isAcceptableOrUnknown(
          data['project_title']!,
          _projectTitleMeta,
        ),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('category_title')) {
      context.handle(
        _categoryTitleMeta,
        categoryTitle.isAcceptableOrUnknown(
          data['category_title']!,
          _categoryTitleMeta,
        ),
      );
    }
    if (data.containsKey('tags_json')) {
      context.handle(
        _tagsJsonMeta,
        tagsJson.isAcceptableOrUnknown(data['tags_json']!, _tagsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_tagsJsonMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {segmentId, revision};
  @override
  TimeOrganizationAttribution map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TimeOrganizationAttribution(
      segmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}segment_id'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      capturedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}captured_at_ms'],
      )!,
      projectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project_id'],
      ),
      projectTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project_title'],
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      categoryTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_title'],
      ),
      tagsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags_json'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      ),
    );
  }

  @override
  TimeOrganizationAttributions createAlias(String alias) {
    return TimeOrganizationAttributions(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'CHECK((project_id IS NULL)=(project_title IS NULL))',
    'CHECK((category_id IS NULL)=(category_title IS NULL))',
    'CHECK((revision = 0 AND reason IS NULL)OR(revision > 0 AND length(trim(reason)) > 0 AND reason IS NOT NULL))',
    'PRIMARY KEY(segment_id, revision)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class TimeOrganizationAttribution extends DataClass
    implements Insertable<TimeOrganizationAttribution> {
  final String segmentId;
  final int revision;
  final int capturedAtMs;
  final String? projectId;
  final String? projectTitle;
  final String? categoryId;
  final String? categoryTitle;
  final String tagsJson;
  final String? reason;
  const TimeOrganizationAttribution({
    required this.segmentId,
    required this.revision,
    required this.capturedAtMs,
    this.projectId,
    this.projectTitle,
    this.categoryId,
    this.categoryTitle,
    required this.tagsJson,
    this.reason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['segment_id'] = Variable<String>(segmentId);
    map['revision'] = Variable<int>(revision);
    map['captured_at_ms'] = Variable<int>(capturedAtMs);
    if (!nullToAbsent || projectId != null) {
      map['project_id'] = Variable<String>(projectId);
    }
    if (!nullToAbsent || projectTitle != null) {
      map['project_title'] = Variable<String>(projectTitle);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || categoryTitle != null) {
      map['category_title'] = Variable<String>(categoryTitle);
    }
    map['tags_json'] = Variable<String>(tagsJson);
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    return map;
  }

  TimeOrganizationAttributionsCompanion toCompanion(bool nullToAbsent) {
    return TimeOrganizationAttributionsCompanion(
      segmentId: Value(segmentId),
      revision: Value(revision),
      capturedAtMs: Value(capturedAtMs),
      projectId: projectId == null && nullToAbsent
          ? const Value.absent()
          : Value(projectId),
      projectTitle: projectTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(projectTitle),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      categoryTitle: categoryTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryTitle),
      tagsJson: Value(tagsJson),
      reason: reason == null && nullToAbsent
          ? const Value.absent()
          : Value(reason),
    );
  }

  factory TimeOrganizationAttribution.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TimeOrganizationAttribution(
      segmentId: serializer.fromJson<String>(json['segment_id']),
      revision: serializer.fromJson<int>(json['revision']),
      capturedAtMs: serializer.fromJson<int>(json['captured_at_ms']),
      projectId: serializer.fromJson<String?>(json['project_id']),
      projectTitle: serializer.fromJson<String?>(json['project_title']),
      categoryId: serializer.fromJson<String?>(json['category_id']),
      categoryTitle: serializer.fromJson<String?>(json['category_title']),
      tagsJson: serializer.fromJson<String>(json['tags_json']),
      reason: serializer.fromJson<String?>(json['reason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'segment_id': serializer.toJson<String>(segmentId),
      'revision': serializer.toJson<int>(revision),
      'captured_at_ms': serializer.toJson<int>(capturedAtMs),
      'project_id': serializer.toJson<String?>(projectId),
      'project_title': serializer.toJson<String?>(projectTitle),
      'category_id': serializer.toJson<String?>(categoryId),
      'category_title': serializer.toJson<String?>(categoryTitle),
      'tags_json': serializer.toJson<String>(tagsJson),
      'reason': serializer.toJson<String?>(reason),
    };
  }

  TimeOrganizationAttribution copyWith({
    String? segmentId,
    int? revision,
    int? capturedAtMs,
    Value<String?> projectId = const Value.absent(),
    Value<String?> projectTitle = const Value.absent(),
    Value<String?> categoryId = const Value.absent(),
    Value<String?> categoryTitle = const Value.absent(),
    String? tagsJson,
    Value<String?> reason = const Value.absent(),
  }) => TimeOrganizationAttribution(
    segmentId: segmentId ?? this.segmentId,
    revision: revision ?? this.revision,
    capturedAtMs: capturedAtMs ?? this.capturedAtMs,
    projectId: projectId.present ? projectId.value : this.projectId,
    projectTitle: projectTitle.present ? projectTitle.value : this.projectTitle,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    categoryTitle: categoryTitle.present
        ? categoryTitle.value
        : this.categoryTitle,
    tagsJson: tagsJson ?? this.tagsJson,
    reason: reason.present ? reason.value : this.reason,
  );
  TimeOrganizationAttribution copyWithCompanion(
    TimeOrganizationAttributionsCompanion data,
  ) {
    return TimeOrganizationAttribution(
      segmentId: data.segmentId.present ? data.segmentId.value : this.segmentId,
      revision: data.revision.present ? data.revision.value : this.revision,
      capturedAtMs: data.capturedAtMs.present
          ? data.capturedAtMs.value
          : this.capturedAtMs,
      projectId: data.projectId.present ? data.projectId.value : this.projectId,
      projectTitle: data.projectTitle.present
          ? data.projectTitle.value
          : this.projectTitle,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      categoryTitle: data.categoryTitle.present
          ? data.categoryTitle.value
          : this.categoryTitle,
      tagsJson: data.tagsJson.present ? data.tagsJson.value : this.tagsJson,
      reason: data.reason.present ? data.reason.value : this.reason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TimeOrganizationAttribution(')
          ..write('segmentId: $segmentId, ')
          ..write('revision: $revision, ')
          ..write('capturedAtMs: $capturedAtMs, ')
          ..write('projectId: $projectId, ')
          ..write('projectTitle: $projectTitle, ')
          ..write('categoryId: $categoryId, ')
          ..write('categoryTitle: $categoryTitle, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('reason: $reason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    segmentId,
    revision,
    capturedAtMs,
    projectId,
    projectTitle,
    categoryId,
    categoryTitle,
    tagsJson,
    reason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TimeOrganizationAttribution &&
          other.segmentId == this.segmentId &&
          other.revision == this.revision &&
          other.capturedAtMs == this.capturedAtMs &&
          other.projectId == this.projectId &&
          other.projectTitle == this.projectTitle &&
          other.categoryId == this.categoryId &&
          other.categoryTitle == this.categoryTitle &&
          other.tagsJson == this.tagsJson &&
          other.reason == this.reason);
}

class TimeOrganizationAttributionsCompanion
    extends UpdateCompanion<TimeOrganizationAttribution> {
  final Value<String> segmentId;
  final Value<int> revision;
  final Value<int> capturedAtMs;
  final Value<String?> projectId;
  final Value<String?> projectTitle;
  final Value<String?> categoryId;
  final Value<String?> categoryTitle;
  final Value<String> tagsJson;
  final Value<String?> reason;
  final Value<int> rowid;
  const TimeOrganizationAttributionsCompanion({
    this.segmentId = const Value.absent(),
    this.revision = const Value.absent(),
    this.capturedAtMs = const Value.absent(),
    this.projectId = const Value.absent(),
    this.projectTitle = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.categoryTitle = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.reason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TimeOrganizationAttributionsCompanion.insert({
    required String segmentId,
    required int revision,
    required int capturedAtMs,
    this.projectId = const Value.absent(),
    this.projectTitle = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.categoryTitle = const Value.absent(),
    required String tagsJson,
    this.reason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : segmentId = Value(segmentId),
       revision = Value(revision),
       capturedAtMs = Value(capturedAtMs),
       tagsJson = Value(tagsJson);
  static Insertable<TimeOrganizationAttribution> custom({
    Expression<String>? segmentId,
    Expression<int>? revision,
    Expression<int>? capturedAtMs,
    Expression<String>? projectId,
    Expression<String>? projectTitle,
    Expression<String>? categoryId,
    Expression<String>? categoryTitle,
    Expression<String>? tagsJson,
    Expression<String>? reason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (segmentId != null) 'segment_id': segmentId,
      if (revision != null) 'revision': revision,
      if (capturedAtMs != null) 'captured_at_ms': capturedAtMs,
      if (projectId != null) 'project_id': projectId,
      if (projectTitle != null) 'project_title': projectTitle,
      if (categoryId != null) 'category_id': categoryId,
      if (categoryTitle != null) 'category_title': categoryTitle,
      if (tagsJson != null) 'tags_json': tagsJson,
      if (reason != null) 'reason': reason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TimeOrganizationAttributionsCompanion copyWith({
    Value<String>? segmentId,
    Value<int>? revision,
    Value<int>? capturedAtMs,
    Value<String?>? projectId,
    Value<String?>? projectTitle,
    Value<String?>? categoryId,
    Value<String?>? categoryTitle,
    Value<String>? tagsJson,
    Value<String?>? reason,
    Value<int>? rowid,
  }) {
    return TimeOrganizationAttributionsCompanion(
      segmentId: segmentId ?? this.segmentId,
      revision: revision ?? this.revision,
      capturedAtMs: capturedAtMs ?? this.capturedAtMs,
      projectId: projectId ?? this.projectId,
      projectTitle: projectTitle ?? this.projectTitle,
      categoryId: categoryId ?? this.categoryId,
      categoryTitle: categoryTitle ?? this.categoryTitle,
      tagsJson: tagsJson ?? this.tagsJson,
      reason: reason ?? this.reason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (segmentId.present) {
      map['segment_id'] = Variable<String>(segmentId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (capturedAtMs.present) {
      map['captured_at_ms'] = Variable<int>(capturedAtMs.value);
    }
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (projectTitle.present) {
      map['project_title'] = Variable<String>(projectTitle.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (categoryTitle.present) {
      map['category_title'] = Variable<String>(categoryTitle.value);
    }
    if (tagsJson.present) {
      map['tags_json'] = Variable<String>(tagsJson.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TimeOrganizationAttributionsCompanion(')
          ..write('segmentId: $segmentId, ')
          ..write('revision: $revision, ')
          ..write('capturedAtMs: $capturedAtMs, ')
          ..write('projectId: $projectId, ')
          ..write('projectTitle: $projectTitle, ')
          ..write('categoryId: $categoryId, ')
          ..write('categoryTitle: $categoryTitle, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('reason: $reason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class WorkEffortRevisions extends Table
    with TableInfo<WorkEffortRevisions, WorkEffortRevision> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorkEffortRevisions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _targetKeyMeta = const VerificationMeta(
    'targetKey',
  );
  late final GeneratedColumn<String> targetKey = GeneratedColumn<String>(
    'target_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _subtaskIdMeta = const VerificationMeta(
    'subtaskId',
  );
  late final GeneratedColumn<String> subtaskId = GeneratedColumn<String>(
    'subtask_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _scopeKeyMeta = const VerificationMeta(
    'scopeKey',
  );
  late final GeneratedColumn<String> scopeKey = GeneratedColumn<String>(
    'scope_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _civilDayMeta = const VerificationMeta(
    'civilDay',
  );
  late final GeneratedColumn<int> civilDay = GeneratedColumn<int>(
    'civil_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _occurrenceIdMeta = const VerificationMeta(
    'occurrenceId',
  );
  late final GeneratedColumn<String> occurrenceId = GeneratedColumn<String>(
    'occurrence_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (revision > 0)',
  );
  static const VerificationMeta _effectiveAtMsMeta = const VerificationMeta(
    'effectiveAtMs',
  );
  late final GeneratedColumn<int> effectiveAtMs = GeneratedColumn<int>(
    'effective_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (effective_at_ms BETWEEN -8640000000000000 AND 8640000000000000)',
  );
  static const VerificationMeta _previousMinutesMeta = const VerificationMeta(
    'previousMinutes',
  );
  late final GeneratedColumn<int> previousMinutes = GeneratedColumn<int>(
    'previous_minutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (previous_minutes BETWEEN 1 AND 525600)',
  );
  static const VerificationMeta _minutesMeta = const VerificationMeta(
    'minutes',
  );
  late final GeneratedColumn<int> minutes = GeneratedColumn<int>(
    'minutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (minutes BETWEEN 1 AND 525600)',
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerId,
    targetKey,
    taskId,
    subtaskId,
    scopeKey,
    civilDay,
    occurrenceId,
    revision,
    effectiveAtMs,
    previousMinutes,
    minutes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'work_effort_revisions';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkEffortRevision> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('target_key')) {
      context.handle(
        _targetKeyMeta,
        targetKey.isAcceptableOrUnknown(data['target_key']!, _targetKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_targetKeyMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    }
    if (data.containsKey('subtask_id')) {
      context.handle(
        _subtaskIdMeta,
        subtaskId.isAcceptableOrUnknown(data['subtask_id']!, _subtaskIdMeta),
      );
    }
    if (data.containsKey('scope_key')) {
      context.handle(
        _scopeKeyMeta,
        scopeKey.isAcceptableOrUnknown(data['scope_key']!, _scopeKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeKeyMeta);
    }
    if (data.containsKey('civil_day')) {
      context.handle(
        _civilDayMeta,
        civilDay.isAcceptableOrUnknown(data['civil_day']!, _civilDayMeta),
      );
    }
    if (data.containsKey('occurrence_id')) {
      context.handle(
        _occurrenceIdMeta,
        occurrenceId.isAcceptableOrUnknown(
          data['occurrence_id']!,
          _occurrenceIdMeta,
        ),
      );
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('effective_at_ms')) {
      context.handle(
        _effectiveAtMsMeta,
        effectiveAtMs.isAcceptableOrUnknown(
          data['effective_at_ms']!,
          _effectiveAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_effectiveAtMsMeta);
    }
    if (data.containsKey('previous_minutes')) {
      context.handle(
        _previousMinutesMeta,
        previousMinutes.isAcceptableOrUnknown(
          data['previous_minutes']!,
          _previousMinutesMeta,
        ),
      );
    }
    if (data.containsKey('minutes')) {
      context.handle(
        _minutesMeta,
        minutes.isAcceptableOrUnknown(data['minutes']!, _minutesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    ownerId,
    targetKey,
    scopeKey,
    revision,
  };
  @override
  WorkEffortRevision map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkEffortRevision(
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      targetKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_key'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      ),
      subtaskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtask_id'],
      ),
      scopeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope_key'],
      )!,
      civilDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}civil_day'],
      ),
      occurrenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}occurrence_id'],
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      effectiveAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}effective_at_ms'],
      )!,
      previousMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}previous_minutes'],
      ),
      minutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minutes'],
      ),
    );
  }

  @override
  WorkEffortRevisions createAlias(String alias) {
    return WorkEffortRevisions(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'CHECK(previous_minutes IS NOT minutes)',
    'CHECK((task_id IS NOT NULL AND subtask_id IS NULL AND target_key = \'task:\' || task_id)OR(task_id IS NULL AND subtask_id IS NOT NULL AND target_key = \'subtask:\' || subtask_id))',
    'CHECK((scope_key = \'lifetime\' AND civil_day IS NULL AND occurrence_id IS NULL)OR(civil_day IS NOT NULL AND civil_day BETWEEN -99999999 AND 99999999 AND occurrence_id IS NULL AND scope_key = \'day:\' || civil_day)OR(occurrence_id IS NOT NULL AND civil_day IS NULL AND scope_key = \'occurrence:\' || occurrence_id))',
    'PRIMARY KEY(owner_id, target_key, scope_key, revision)',
    'FOREIGN KEY(task_id, owner_id)REFERENCES tasks(id, owner_id)ON DELETE RESTRICT',
    'FOREIGN KEY(subtask_id, owner_id)REFERENCES subtasks(id, owner_id)ON DELETE RESTRICT',
    'FOREIGN KEY(occurrence_id, owner_id)REFERENCES scheduled_occurrences(id, owner_id)ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class WorkEffortRevision extends DataClass
    implements Insertable<WorkEffortRevision> {
  final String ownerId;
  final String targetKey;
  final String? taskId;
  final String? subtaskId;
  final String scopeKey;
  final int? civilDay;
  final String? occurrenceId;
  final int revision;
  final int effectiveAtMs;
  final int? previousMinutes;
  final int? minutes;
  const WorkEffortRevision({
    required this.ownerId,
    required this.targetKey,
    this.taskId,
    this.subtaskId,
    required this.scopeKey,
    this.civilDay,
    this.occurrenceId,
    required this.revision,
    required this.effectiveAtMs,
    this.previousMinutes,
    this.minutes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_id'] = Variable<String>(ownerId);
    map['target_key'] = Variable<String>(targetKey);
    if (!nullToAbsent || taskId != null) {
      map['task_id'] = Variable<String>(taskId);
    }
    if (!nullToAbsent || subtaskId != null) {
      map['subtask_id'] = Variable<String>(subtaskId);
    }
    map['scope_key'] = Variable<String>(scopeKey);
    if (!nullToAbsent || civilDay != null) {
      map['civil_day'] = Variable<int>(civilDay);
    }
    if (!nullToAbsent || occurrenceId != null) {
      map['occurrence_id'] = Variable<String>(occurrenceId);
    }
    map['revision'] = Variable<int>(revision);
    map['effective_at_ms'] = Variable<int>(effectiveAtMs);
    if (!nullToAbsent || previousMinutes != null) {
      map['previous_minutes'] = Variable<int>(previousMinutes);
    }
    if (!nullToAbsent || minutes != null) {
      map['minutes'] = Variable<int>(minutes);
    }
    return map;
  }

  WorkEffortRevisionsCompanion toCompanion(bool nullToAbsent) {
    return WorkEffortRevisionsCompanion(
      ownerId: Value(ownerId),
      targetKey: Value(targetKey),
      taskId: taskId == null && nullToAbsent
          ? const Value.absent()
          : Value(taskId),
      subtaskId: subtaskId == null && nullToAbsent
          ? const Value.absent()
          : Value(subtaskId),
      scopeKey: Value(scopeKey),
      civilDay: civilDay == null && nullToAbsent
          ? const Value.absent()
          : Value(civilDay),
      occurrenceId: occurrenceId == null && nullToAbsent
          ? const Value.absent()
          : Value(occurrenceId),
      revision: Value(revision),
      effectiveAtMs: Value(effectiveAtMs),
      previousMinutes: previousMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(previousMinutes),
      minutes: minutes == null && nullToAbsent
          ? const Value.absent()
          : Value(minutes),
    );
  }

  factory WorkEffortRevision.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkEffortRevision(
      ownerId: serializer.fromJson<String>(json['owner_id']),
      targetKey: serializer.fromJson<String>(json['target_key']),
      taskId: serializer.fromJson<String?>(json['task_id']),
      subtaskId: serializer.fromJson<String?>(json['subtask_id']),
      scopeKey: serializer.fromJson<String>(json['scope_key']),
      civilDay: serializer.fromJson<int?>(json['civil_day']),
      occurrenceId: serializer.fromJson<String?>(json['occurrence_id']),
      revision: serializer.fromJson<int>(json['revision']),
      effectiveAtMs: serializer.fromJson<int>(json['effective_at_ms']),
      previousMinutes: serializer.fromJson<int?>(json['previous_minutes']),
      minutes: serializer.fromJson<int?>(json['minutes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'owner_id': serializer.toJson<String>(ownerId),
      'target_key': serializer.toJson<String>(targetKey),
      'task_id': serializer.toJson<String?>(taskId),
      'subtask_id': serializer.toJson<String?>(subtaskId),
      'scope_key': serializer.toJson<String>(scopeKey),
      'civil_day': serializer.toJson<int?>(civilDay),
      'occurrence_id': serializer.toJson<String?>(occurrenceId),
      'revision': serializer.toJson<int>(revision),
      'effective_at_ms': serializer.toJson<int>(effectiveAtMs),
      'previous_minutes': serializer.toJson<int?>(previousMinutes),
      'minutes': serializer.toJson<int?>(minutes),
    };
  }

  WorkEffortRevision copyWith({
    String? ownerId,
    String? targetKey,
    Value<String?> taskId = const Value.absent(),
    Value<String?> subtaskId = const Value.absent(),
    String? scopeKey,
    Value<int?> civilDay = const Value.absent(),
    Value<String?> occurrenceId = const Value.absent(),
    int? revision,
    int? effectiveAtMs,
    Value<int?> previousMinutes = const Value.absent(),
    Value<int?> minutes = const Value.absent(),
  }) => WorkEffortRevision(
    ownerId: ownerId ?? this.ownerId,
    targetKey: targetKey ?? this.targetKey,
    taskId: taskId.present ? taskId.value : this.taskId,
    subtaskId: subtaskId.present ? subtaskId.value : this.subtaskId,
    scopeKey: scopeKey ?? this.scopeKey,
    civilDay: civilDay.present ? civilDay.value : this.civilDay,
    occurrenceId: occurrenceId.present ? occurrenceId.value : this.occurrenceId,
    revision: revision ?? this.revision,
    effectiveAtMs: effectiveAtMs ?? this.effectiveAtMs,
    previousMinutes: previousMinutes.present
        ? previousMinutes.value
        : this.previousMinutes,
    minutes: minutes.present ? minutes.value : this.minutes,
  );
  WorkEffortRevision copyWithCompanion(WorkEffortRevisionsCompanion data) {
    return WorkEffortRevision(
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      targetKey: data.targetKey.present ? data.targetKey.value : this.targetKey,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      subtaskId: data.subtaskId.present ? data.subtaskId.value : this.subtaskId,
      scopeKey: data.scopeKey.present ? data.scopeKey.value : this.scopeKey,
      civilDay: data.civilDay.present ? data.civilDay.value : this.civilDay,
      occurrenceId: data.occurrenceId.present
          ? data.occurrenceId.value
          : this.occurrenceId,
      revision: data.revision.present ? data.revision.value : this.revision,
      effectiveAtMs: data.effectiveAtMs.present
          ? data.effectiveAtMs.value
          : this.effectiveAtMs,
      previousMinutes: data.previousMinutes.present
          ? data.previousMinutes.value
          : this.previousMinutes,
      minutes: data.minutes.present ? data.minutes.value : this.minutes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkEffortRevision(')
          ..write('ownerId: $ownerId, ')
          ..write('targetKey: $targetKey, ')
          ..write('taskId: $taskId, ')
          ..write('subtaskId: $subtaskId, ')
          ..write('scopeKey: $scopeKey, ')
          ..write('civilDay: $civilDay, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('revision: $revision, ')
          ..write('effectiveAtMs: $effectiveAtMs, ')
          ..write('previousMinutes: $previousMinutes, ')
          ..write('minutes: $minutes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerId,
    targetKey,
    taskId,
    subtaskId,
    scopeKey,
    civilDay,
    occurrenceId,
    revision,
    effectiveAtMs,
    previousMinutes,
    minutes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkEffortRevision &&
          other.ownerId == this.ownerId &&
          other.targetKey == this.targetKey &&
          other.taskId == this.taskId &&
          other.subtaskId == this.subtaskId &&
          other.scopeKey == this.scopeKey &&
          other.civilDay == this.civilDay &&
          other.occurrenceId == this.occurrenceId &&
          other.revision == this.revision &&
          other.effectiveAtMs == this.effectiveAtMs &&
          other.previousMinutes == this.previousMinutes &&
          other.minutes == this.minutes);
}

class WorkEffortRevisionsCompanion extends UpdateCompanion<WorkEffortRevision> {
  final Value<String> ownerId;
  final Value<String> targetKey;
  final Value<String?> taskId;
  final Value<String?> subtaskId;
  final Value<String> scopeKey;
  final Value<int?> civilDay;
  final Value<String?> occurrenceId;
  final Value<int> revision;
  final Value<int> effectiveAtMs;
  final Value<int?> previousMinutes;
  final Value<int?> minutes;
  final Value<int> rowid;
  const WorkEffortRevisionsCompanion({
    this.ownerId = const Value.absent(),
    this.targetKey = const Value.absent(),
    this.taskId = const Value.absent(),
    this.subtaskId = const Value.absent(),
    this.scopeKey = const Value.absent(),
    this.civilDay = const Value.absent(),
    this.occurrenceId = const Value.absent(),
    this.revision = const Value.absent(),
    this.effectiveAtMs = const Value.absent(),
    this.previousMinutes = const Value.absent(),
    this.minutes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkEffortRevisionsCompanion.insert({
    required String ownerId,
    required String targetKey,
    this.taskId = const Value.absent(),
    this.subtaskId = const Value.absent(),
    required String scopeKey,
    this.civilDay = const Value.absent(),
    this.occurrenceId = const Value.absent(),
    required int revision,
    required int effectiveAtMs,
    this.previousMinutes = const Value.absent(),
    this.minutes = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : ownerId = Value(ownerId),
       targetKey = Value(targetKey),
       scopeKey = Value(scopeKey),
       revision = Value(revision),
       effectiveAtMs = Value(effectiveAtMs);
  static Insertable<WorkEffortRevision> custom({
    Expression<String>? ownerId,
    Expression<String>? targetKey,
    Expression<String>? taskId,
    Expression<String>? subtaskId,
    Expression<String>? scopeKey,
    Expression<int>? civilDay,
    Expression<String>? occurrenceId,
    Expression<int>? revision,
    Expression<int>? effectiveAtMs,
    Expression<int>? previousMinutes,
    Expression<int>? minutes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerId != null) 'owner_id': ownerId,
      if (targetKey != null) 'target_key': targetKey,
      if (taskId != null) 'task_id': taskId,
      if (subtaskId != null) 'subtask_id': subtaskId,
      if (scopeKey != null) 'scope_key': scopeKey,
      if (civilDay != null) 'civil_day': civilDay,
      if (occurrenceId != null) 'occurrence_id': occurrenceId,
      if (revision != null) 'revision': revision,
      if (effectiveAtMs != null) 'effective_at_ms': effectiveAtMs,
      if (previousMinutes != null) 'previous_minutes': previousMinutes,
      if (minutes != null) 'minutes': minutes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkEffortRevisionsCompanion copyWith({
    Value<String>? ownerId,
    Value<String>? targetKey,
    Value<String?>? taskId,
    Value<String?>? subtaskId,
    Value<String>? scopeKey,
    Value<int?>? civilDay,
    Value<String?>? occurrenceId,
    Value<int>? revision,
    Value<int>? effectiveAtMs,
    Value<int?>? previousMinutes,
    Value<int?>? minutes,
    Value<int>? rowid,
  }) {
    return WorkEffortRevisionsCompanion(
      ownerId: ownerId ?? this.ownerId,
      targetKey: targetKey ?? this.targetKey,
      taskId: taskId ?? this.taskId,
      subtaskId: subtaskId ?? this.subtaskId,
      scopeKey: scopeKey ?? this.scopeKey,
      civilDay: civilDay ?? this.civilDay,
      occurrenceId: occurrenceId ?? this.occurrenceId,
      revision: revision ?? this.revision,
      effectiveAtMs: effectiveAtMs ?? this.effectiveAtMs,
      previousMinutes: previousMinutes ?? this.previousMinutes,
      minutes: minutes ?? this.minutes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (targetKey.present) {
      map['target_key'] = Variable<String>(targetKey.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (subtaskId.present) {
      map['subtask_id'] = Variable<String>(subtaskId.value);
    }
    if (scopeKey.present) {
      map['scope_key'] = Variable<String>(scopeKey.value);
    }
    if (civilDay.present) {
      map['civil_day'] = Variable<int>(civilDay.value);
    }
    if (occurrenceId.present) {
      map['occurrence_id'] = Variable<String>(occurrenceId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (effectiveAtMs.present) {
      map['effective_at_ms'] = Variable<int>(effectiveAtMs.value);
    }
    if (previousMinutes.present) {
      map['previous_minutes'] = Variable<int>(previousMinutes.value);
    }
    if (minutes.present) {
      map['minutes'] = Variable<int>(minutes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkEffortRevisionsCompanion(')
          ..write('ownerId: $ownerId, ')
          ..write('targetKey: $targetKey, ')
          ..write('taskId: $taskId, ')
          ..write('subtaskId: $subtaskId, ')
          ..write('scopeKey: $scopeKey, ')
          ..write('civilDay: $civilDay, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('revision: $revision, ')
          ..write('effectiveAtMs: $effectiveAtMs, ')
          ..write('previousMinutes: $previousMinutes, ')
          ..write('minutes: $minutes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$ZamaanDatabase extends GeneratedDatabase {
  _$ZamaanDatabase(QueryExecutor e) : super(e);
  $ZamaanDatabaseManager get managers => $ZamaanDatabaseManager(this);
  late final LocalProfiles localProfiles = LocalProfiles(this);
  late final LocalProfileSelection localProfileSelection =
      LocalProfileSelection(this);
  late final Projects projects = Projects(this);
  late final Categories categories = Categories(this);
  late final Tags tags = Tags(this);
  late final Tasks tasks = Tasks(this);
  late final Index tasksOwnerProject = Index(
    'tasks_owner_project',
    'CREATE INDEX tasks_owner_project ON tasks (owner_id, project_id)',
  );
  late final Index tasksOwnerCategory = Index(
    'tasks_owner_category',
    'CREATE INDEX tasks_owner_category ON tasks (owner_id, category_id)',
  );
  late final Index tasksOwnerStatus = Index(
    'tasks_owner_status',
    'CREATE INDEX tasks_owner_status ON tasks (owner_id, status_code)',
  );
  late final Subtasks subtasks = Subtasks(this);
  late final Index subtasksOwnerParent = Index(
    'subtasks_owner_parent',
    'CREATE INDEX subtasks_owner_parent ON subtasks (owner_id, task_id)',
  );
  late final SubtaskArchives subtaskArchives = SubtaskArchives(this);
  late final TaskTags taskTags = TaskTags(this);
  late final Index taskTagsOwnerTag = Index(
    'task_tags_owner_tag',
    'CREATE INDEX task_tags_owner_tag ON task_tags (owner_id, tag_id)',
  );
  late final QuantityUnits quantityUnits = QuantityUnits(this);
  late final TaskGoals taskGoals = TaskGoals(this);
  late final Index taskGoalKind = Index(
    'task_goal_kind',
    'CREATE UNIQUE INDEX task_goal_kind ON task_goals (task_id, kind) WHERE task_id IS NOT NULL',
  );
  late final Index subtaskGoalKind = Index(
    'subtask_goal_kind',
    'CREATE UNIQUE INDEX subtask_goal_kind ON task_goals (subtask_id, kind) WHERE subtask_id IS NOT NULL',
  );
  late final GoalRevisions goalRevisions = GoalRevisions(this);
  late final Schedules schedules = Schedules(this);
  late final ScheduleRevisions scheduleRevisions = ScheduleRevisions(this);
  late final ScheduleSegments scheduleSegments = ScheduleSegments(this);
  late final ScheduledOccurrences scheduledOccurrences = ScheduledOccurrences(
    this,
  );
  late final Index occurrencesOwnerWindow = Index(
    'occurrences_owner_window',
    'CREATE INDEX occurrences_owner_window ON scheduled_occurrences (owner_id, start_ms)',
  );
  late final Index occurrencesOwnerCivil = Index(
    'occurrences_owner_civil',
    'CREATE INDEX occurrences_owner_civil ON scheduled_occurrences (owner_id, civil_day) WHERE shape = \'date\'',
  );
  late final ScheduleExceptions scheduleExceptions = ScheduleExceptions(this);
  late final TimeSessions timeSessions = TimeSessions(this);
  late final Index oneActiveTimer = Index(
    'one_active_timer',
    'CREATE UNIQUE INDEX one_active_timer ON time_sessions (owner_id) WHERE state = \'running\'',
  );
  late final TimeSegments timeSegments = TimeSegments(this);
  late final Index oneActiveSegment = Index(
    'one_active_segment',
    'CREATE UNIQUE INDEX one_active_segment ON time_segments (owner_id) WHERE ended_at_ms IS NULL',
  );
  late final Index timeHistoryWindow = Index(
    'time_history_window',
    'CREATE INDEX time_history_window ON time_segments (owner_id, started_at_ms, ended_at_ms)',
  );
  late final TimeCorrections timeCorrections = TimeCorrections(this);
  late final EffectiveTimeSegments effectiveTimeSegments =
      EffectiveTimeSegments(this);
  late final GoalProgress goalProgress = GoalProgress(this);
  late final Index progressOwnerScope = Index(
    'progress_owner_scope',
    'CREATE INDEX progress_owner_scope ON goal_progress (owner_id, goal_id, occurrence_id)',
  );
  late final Index progressOccurrenceHistory = Index(
    'progress_occurrence_history',
    'CREATE INDEX progress_occurrence_history ON goal_progress (owner_id, occurrence_id) WHERE occurrence_id IS NOT NULL',
  );
  late final Index sessionsOccurrenceHistory = Index(
    'sessions_occurrence_history',
    'CREATE INDEX sessions_occurrence_history ON time_sessions (owner_id, occurrence_id) WHERE occurrence_id IS NOT NULL',
  );
  late final OccurrenceGoalBindings occurrenceGoalBindings =
      OccurrenceGoalBindings(this);
  late final ReminderScheduleSettings reminderScheduleSettings =
      ReminderScheduleSettings(this);
  late final ReminderOccurrenceSettings reminderOccurrenceSettings =
      ReminderOccurrenceSettings(this);
  late final DeviceReminderRequests deviceReminderRequests =
      DeviceReminderRequests(this);
  late final Index deviceRemindersWithEffect = Index(
    'device_reminders_with_effect',
    'CREATE INDEX device_reminders_with_effect ON device_reminder_requests (id) WHERE fingerprint IS NOT NULL',
  );
  late final WorkDeadlines workDeadlines = WorkDeadlines(this);
  late final TimerClockEvents timerClockEvents = TimerClockEvents(this);
  late final Index onePendingClockReview = Index(
    'one_pending_clock_review',
    'CREATE UNIQUE INDEX one_pending_clock_review ON timer_clock_events (segment_id) WHERE kind = \'anomaly\' AND resolution IS NULL',
  );
  late final Index oneClockReconstruction = Index(
    'one_clock_reconstruction',
    'CREATE UNIQUE INDEX one_clock_reconstruction ON timer_clock_events (segment_id) WHERE kind = \'reconstructed\'',
  );
  late final Index clockEventsBySegment = Index(
    'clock_events_by_segment',
    'CREATE INDEX clock_events_by_segment ON timer_clock_events (segment_id)',
  );
  late final ScheduleLifecycleCutoffs scheduleLifecycleCutoffs =
      ScheduleLifecycleCutoffs(this);
  late final WorkEffortEstimates workEffortEstimates = WorkEffortEstimates(
    this,
  );
  late final TimeOrganizationAttributions timeOrganizationAttributions =
      TimeOrganizationAttributions(this);
  late final WorkEffortRevisions workEffortRevisions = WorkEffortRevisions(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    localProfiles,
    localProfileSelection,
    projects,
    categories,
    tags,
    tasks,
    tasksOwnerProject,
    tasksOwnerCategory,
    tasksOwnerStatus,
    subtasks,
    subtasksOwnerParent,
    subtaskArchives,
    taskTags,
    taskTagsOwnerTag,
    quantityUnits,
    taskGoals,
    taskGoalKind,
    subtaskGoalKind,
    goalRevisions,
    schedules,
    scheduleRevisions,
    scheduleSegments,
    scheduledOccurrences,
    occurrencesOwnerWindow,
    occurrencesOwnerCivil,
    scheduleExceptions,
    timeSessions,
    oneActiveTimer,
    timeSegments,
    oneActiveSegment,
    timeHistoryWindow,
    timeCorrections,
    effectiveTimeSegments,
    goalProgress,
    progressOwnerScope,
    progressOccurrenceHistory,
    sessionsOccurrenceHistory,
    occurrenceGoalBindings,
    reminderScheduleSettings,
    reminderOccurrenceSettings,
    deviceReminderRequests,
    deviceRemindersWithEffect,
    workDeadlines,
    timerClockEvents,
    onePendingClockReview,
    oneClockReconstruction,
    clockEventsBySegment,
    scheduleLifecycleCutoffs,
    workEffortEstimates,
    timeOrganizationAttributions,
    workEffortRevisions,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'tasks',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('work_deadlines', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'subtasks',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('work_deadlines', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'tasks',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('work_effort_estimates', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'subtasks',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('work_effort_estimates', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $LocalProfilesCreateCompanionBuilder = LocalProfilesCompanion Function({
  required String id,
  required String displayName,
  Value<String?> email,
  Value<String?> avatarPath,
  required int createdAtMs,
  Value<int?> updatedAtMs,
  Value<int> rowid,
});
typedef $LocalProfilesUpdateCompanionBuilder = LocalProfilesCompanion Function({
  Value<String> id,
  Value<String> displayName,
  Value<String?> email,
  Value<String?> avatarPath,
  Value<int> createdAtMs,
  Value<int?> updatedAtMs,
  Value<int> rowid,
});

final class $LocalProfilesReferences
    extends BaseReferences<_$ZamaanDatabase, LocalProfiles, LocalProfile> {
  $LocalProfilesReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<
    LocalProfileSelection,
    List<LocalProfileSelectionData>
  >
  _localProfileSelectionRefsTable(_$ZamaanDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.localProfileSelection,
        aliasName: 'local_profiles__id__local_profile_selection__profile_id',
      );

  $LocalProfileSelectionProcessedTableManager get localProfileSelectionRefs {
    final manager = $LocalProfileSelectionTableManager(
      $_db,
      $_db.localProfileSelection,
    ).filter((f) => f.profileId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _localProfileSelectionRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<Projects, List<Project>> _projectsRefsTable(
    _$ZamaanDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.projects,
    aliasName: 'local_profiles__id__projects__owner_id',
  );

  $ProjectsProcessedTableManager get projectsRefs {
    final manager = $ProjectsTableManager(
      $_db,
      $_db.projects,
    ).filter((f) => f.ownerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_projectsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<Categories, List<Category>> _categoriesRefsTable(
    _$ZamaanDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.categories,
    aliasName: 'local_profiles__id__categories__owner_id',
  );

  $CategoriesProcessedTableManager get categoriesRefs {
    final manager = $CategoriesTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.ownerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_categoriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<Tags, List<Tag>> _tagsRefsTable(
    _$ZamaanDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.tags,
    aliasName: 'local_profiles__id__tags__owner_id',
  );

  $TagsProcessedTableManager get tagsRefs {
    final manager = $TagsTableManager(
      $_db,
      $_db.tags,
    ).filter((f) => f.ownerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_tagsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<Tasks, List<Task>> _tasksRefsTable(
    _$ZamaanDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.tasks,
    aliasName: 'local_profiles__id__tasks__owner_id',
  );

  $TasksProcessedTableManager get tasksRefs {
    final manager = $TasksTableManager(
      $_db,
      $_db.tasks,
    ).filter((f) => f.ownerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_tasksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<Subtasks, List<Subtask>> _subtasksRefsTable(
    _$ZamaanDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.subtasks,
    aliasName: 'local_profiles__id__subtasks__owner_id',
  );

  $SubtasksProcessedTableManager get subtasksRefs {
    final manager = $SubtasksTableManager(
      $_db,
      $_db.subtasks,
    ).filter((f) => f.ownerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_subtasksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<QuantityUnits, List<QuantityUnit>>
  _quantityUnitsRefsTable(_$ZamaanDatabase db) => MultiTypedResultKey.fromTable(
    db.quantityUnits,
    aliasName: 'local_profiles__id__quantity_units__owner_id',
  );

  $QuantityUnitsProcessedTableManager get quantityUnitsRefs {
    final manager = $QuantityUnitsTableManager(
      $_db,
      $_db.quantityUnits,
    ).filter((f) => f.ownerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_quantityUnitsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<TaskGoals, List<TaskGoal>> _taskGoalsRefsTable(
    _$ZamaanDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.taskGoals,
    aliasName: 'local_profiles__id__task_goals__owner_id',
  );

  $TaskGoalsProcessedTableManager get taskGoalsRefs {
    final manager = $TaskGoalsTableManager(
      $_db,
      $_db.taskGoals,
    ).filter((f) => f.ownerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_taskGoalsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<Schedules, List<Schedule>> _schedulesRefsTable(
    _$ZamaanDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.schedules,
    aliasName: 'local_profiles__id__schedules__owner_id',
  );

  $SchedulesProcessedTableManager get schedulesRefs {
    final manager = $SchedulesTableManager(
      $_db,
      $_db.schedules,
    ).filter((f) => f.ownerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_schedulesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<TimeSessions, List<TimeSession>>
  _timeSessionsRefsTable(_$ZamaanDatabase db) => MultiTypedResultKey.fromTable(
    db.timeSessions,
    aliasName: 'local_profiles__id__time_sessions__owner_id',
  );

  $TimeSessionsProcessedTableManager get timeSessionsRefs {
    final manager = $TimeSessionsTableManager(
      $_db,
      $_db.timeSessions,
    ).filter((f) => f.ownerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_timeSessionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<WorkDeadlines, List<WorkDeadline>>
  _workDeadlinesRefsTable(_$ZamaanDatabase db) => MultiTypedResultKey.fromTable(
    db.workDeadlines,
    aliasName: 'local_profiles__id__work_deadlines__owner_id',
  );

  $WorkDeadlinesProcessedTableManager get workDeadlinesRefs {
    final manager = $WorkDeadlinesTableManager(
      $_db,
      $_db.workDeadlines,
    ).filter((f) => f.ownerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_workDeadlinesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $LocalProfilesFilterComposer
    extends Composer<_$ZamaanDatabase, LocalProfiles> {
  $LocalProfilesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get avatarPath => $composableBuilder(
    column: $table.avatarPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> localProfileSelectionRefs(
    Expression<bool> Function($LocalProfileSelectionFilterComposer f) f,
  ) {
    final $LocalProfileSelectionFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localProfileSelection,
      getReferencedColumn: (t) => t.profileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfileSelectionFilterComposer(
            $db: $db,
            $table: $db.localProfileSelection,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> projectsRefs(
    Expression<bool> Function($ProjectsFilterComposer f) f,
  ) {
    final $ProjectsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.projects,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ProjectsFilterComposer(
            $db: $db,
            $table: $db.projects,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> categoriesRefs(
    Expression<bool> Function($CategoriesFilterComposer f) f,
  ) {
    final $CategoriesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CategoriesFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> tagsRefs(
    Expression<bool> Function($TagsFilterComposer f) f,
  ) {
    final $TagsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TagsFilterComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> tasksRefs(
    Expression<bool> Function($TasksFilterComposer f) f,
  ) {
    final $TasksFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tasks,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TasksFilterComposer(
            $db: $db,
            $table: $db.tasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> subtasksRefs(
    Expression<bool> Function($SubtasksFilterComposer f) f,
  ) {
    final $SubtasksFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.subtasks,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SubtasksFilterComposer(
            $db: $db,
            $table: $db.subtasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> quantityUnitsRefs(
    Expression<bool> Function($QuantityUnitsFilterComposer f) f,
  ) {
    final $QuantityUnitsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.quantityUnits,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $QuantityUnitsFilterComposer(
            $db: $db,
            $table: $db.quantityUnits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> taskGoalsRefs(
    Expression<bool> Function($TaskGoalsFilterComposer f) f,
  ) {
    final $TaskGoalsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.taskGoals,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TaskGoalsFilterComposer(
            $db: $db,
            $table: $db.taskGoals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> schedulesRefs(
    Expression<bool> Function($SchedulesFilterComposer f) f,
  ) {
    final $SchedulesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.schedules,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SchedulesFilterComposer(
            $db: $db,
            $table: $db.schedules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> timeSessionsRefs(
    Expression<bool> Function($TimeSessionsFilterComposer f) f,
  ) {
    final $TimeSessionsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.timeSessions,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TimeSessionsFilterComposer(
            $db: $db,
            $table: $db.timeSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> workDeadlinesRefs(
    Expression<bool> Function($WorkDeadlinesFilterComposer f) f,
  ) {
    final $WorkDeadlinesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workDeadlines,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $WorkDeadlinesFilterComposer(
            $db: $db,
            $table: $db.workDeadlines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $LocalProfilesOrderingComposer
    extends Composer<_$ZamaanDatabase, LocalProfiles> {
  $LocalProfilesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get avatarPath => $composableBuilder(
    column: $table.avatarPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalProfilesAnnotationComposer
    extends Composer<_$ZamaanDatabase, LocalProfiles> {
  $LocalProfilesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get avatarPath => $composableBuilder(
    column: $table.avatarPath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  Expression<T> localProfileSelectionRefs<T extends Object>(
    Expression<T> Function($LocalProfileSelectionAnnotationComposer a) f,
  ) {
    final $LocalProfileSelectionAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localProfileSelection,
      getReferencedColumn: (t) => t.profileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfileSelectionAnnotationComposer(
            $db: $db,
            $table: $db.localProfileSelection,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> projectsRefs<T extends Object>(
    Expression<T> Function($ProjectsAnnotationComposer a) f,
  ) {
    final $ProjectsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.projects,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ProjectsAnnotationComposer(
            $db: $db,
            $table: $db.projects,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> categoriesRefs<T extends Object>(
    Expression<T> Function($CategoriesAnnotationComposer a) f,
  ) {
    final $CategoriesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CategoriesAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> tagsRefs<T extends Object>(
    Expression<T> Function($TagsAnnotationComposer a) f,
  ) {
    final $TagsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TagsAnnotationComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> tasksRefs<T extends Object>(
    Expression<T> Function($TasksAnnotationComposer a) f,
  ) {
    final $TasksAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tasks,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TasksAnnotationComposer(
            $db: $db,
            $table: $db.tasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> subtasksRefs<T extends Object>(
    Expression<T> Function($SubtasksAnnotationComposer a) f,
  ) {
    final $SubtasksAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.subtasks,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SubtasksAnnotationComposer(
            $db: $db,
            $table: $db.subtasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> quantityUnitsRefs<T extends Object>(
    Expression<T> Function($QuantityUnitsAnnotationComposer a) f,
  ) {
    final $QuantityUnitsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.quantityUnits,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $QuantityUnitsAnnotationComposer(
            $db: $db,
            $table: $db.quantityUnits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> taskGoalsRefs<T extends Object>(
    Expression<T> Function($TaskGoalsAnnotationComposer a) f,
  ) {
    final $TaskGoalsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.taskGoals,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TaskGoalsAnnotationComposer(
            $db: $db,
            $table: $db.taskGoals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> schedulesRefs<T extends Object>(
    Expression<T> Function($SchedulesAnnotationComposer a) f,
  ) {
    final $SchedulesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.schedules,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SchedulesAnnotationComposer(
            $db: $db,
            $table: $db.schedules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> timeSessionsRefs<T extends Object>(
    Expression<T> Function($TimeSessionsAnnotationComposer a) f,
  ) {
    final $TimeSessionsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.timeSessions,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TimeSessionsAnnotationComposer(
            $db: $db,
            $table: $db.timeSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> workDeadlinesRefs<T extends Object>(
    Expression<T> Function($WorkDeadlinesAnnotationComposer a) f,
  ) {
    final $WorkDeadlinesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workDeadlines,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $WorkDeadlinesAnnotationComposer(
            $db: $db,
            $table: $db.workDeadlines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $LocalProfilesTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          LocalProfiles,
          LocalProfile,
          $LocalProfilesFilterComposer,
          $LocalProfilesOrderingComposer,
          $LocalProfilesAnnotationComposer,
          $LocalProfilesCreateCompanionBuilder,
          $LocalProfilesUpdateCompanionBuilder,
          (LocalProfile, $LocalProfilesReferences),
          LocalProfile,
          PrefetchHooks Function({
            bool localProfileSelectionRefs,
            bool projectsRefs,
            bool categoriesRefs,
            bool tagsRefs,
            bool tasksRefs,
            bool subtasksRefs,
            bool quantityUnitsRefs,
            bool taskGoalsRefs,
            bool schedulesRefs,
            bool timeSessionsRefs,
            bool workDeadlinesRefs,
          })
        > {
  $LocalProfilesTableManager(_$ZamaanDatabase db, LocalProfiles table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalProfilesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalProfilesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalProfilesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String?> avatarPath = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int?> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalProfilesCompanion(
                id: id,
                displayName: displayName,
                email: email,
                avatarPath: avatarPath,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String displayName,
                Value<String?> email = const Value.absent(),
                Value<String?> avatarPath = const Value.absent(),
                required int createdAtMs,
                Value<int?> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalProfilesCompanion.insert(
                id: id,
                displayName: displayName,
                email: email,
                avatarPath: avatarPath,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalProfiles, LocalProfile>(table),
                  $LocalProfilesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                localProfileSelectionRefs = false,
                projectsRefs = false,
                categoriesRefs = false,
                tagsRefs = false,
                tasksRefs = false,
                subtasksRefs = false,
                quantityUnitsRefs = false,
                taskGoalsRefs = false,
                schedulesRefs = false,
                timeSessionsRefs = false,
                workDeadlinesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (localProfileSelectionRefs) db.localProfileSelection,
                    if (projectsRefs) db.projects,
                    if (categoriesRefs) db.categories,
                    if (tagsRefs) db.tags,
                    if (tasksRefs) db.tasks,
                    if (subtasksRefs) db.subtasks,
                    if (quantityUnitsRefs) db.quantityUnits,
                    if (taskGoalsRefs) db.taskGoals,
                    if (schedulesRefs) db.schedules,
                    if (timeSessionsRefs) db.timeSessions,
                    if (workDeadlinesRefs) db.workDeadlines,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (localProfileSelectionRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalProfile,
                          LocalProfiles,
                          LocalProfileSelectionData,
                          LocalProfileSelection
                        >(
                          currentTable: table,
                          referencedTable: $LocalProfilesReferences
                              ._localProfileSelectionRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalProfilesReferences(
                                db,
                                table,
                                p0,
                              ).localProfileSelectionRefs,
                          currentColumn: 'id',
                          referencedColumn: 'profile_id',
                          typedResults: items,
                        ),
                      if (projectsRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalProfile,
                          LocalProfiles,
                          Project,
                          Projects
                        >(
                          currentTable: table,
                          referencedTable: $LocalProfilesReferences
                              ._projectsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalProfilesReferences(
                                db,
                                table,
                                p0,
                              ).projectsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'owner_id',
                          typedResults: items,
                        ),
                      if (categoriesRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalProfile,
                          LocalProfiles,
                          Category,
                          Categories
                        >(
                          currentTable: table,
                          referencedTable: $LocalProfilesReferences
                              ._categoriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalProfilesReferences(
                                db,
                                table,
                                p0,
                              ).categoriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'owner_id',
                          typedResults: items,
                        ),
                      if (tagsRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalProfile,
                          LocalProfiles,
                          Tag,
                          Tags
                        >(
                          currentTable: table,
                          referencedTable: $LocalProfilesReferences
                              ._tagsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalProfilesReferences(db, table, p0).tagsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'owner_id',
                          typedResults: items,
                        ),
                      if (tasksRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalProfile,
                          LocalProfiles,
                          Task,
                          Tasks
                        >(
                          currentTable: table,
                          referencedTable: $LocalProfilesReferences
                              ._tasksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalProfilesReferences(db, table, p0).tasksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'owner_id',
                          typedResults: items,
                        ),
                      if (subtasksRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalProfile,
                          LocalProfiles,
                          Subtask,
                          Subtasks
                        >(
                          currentTable: table,
                          referencedTable: $LocalProfilesReferences
                              ._subtasksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalProfilesReferences(
                                db,
                                table,
                                p0,
                              ).subtasksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'owner_id',
                          typedResults: items,
                        ),
                      if (quantityUnitsRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalProfile,
                          LocalProfiles,
                          QuantityUnit,
                          QuantityUnits
                        >(
                          currentTable: table,
                          referencedTable: $LocalProfilesReferences
                              ._quantityUnitsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalProfilesReferences(
                                db,
                                table,
                                p0,
                              ).quantityUnitsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'owner_id',
                          typedResults: items,
                        ),
                      if (taskGoalsRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalProfile,
                          LocalProfiles,
                          TaskGoal,
                          TaskGoals
                        >(
                          currentTable: table,
                          referencedTable: $LocalProfilesReferences
                              ._taskGoalsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalProfilesReferences(
                                db,
                                table,
                                p0,
                              ).taskGoalsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'owner_id',
                          typedResults: items,
                        ),
                      if (schedulesRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalProfile,
                          LocalProfiles,
                          Schedule,
                          Schedules
                        >(
                          currentTable: table,
                          referencedTable: $LocalProfilesReferences
                              ._schedulesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalProfilesReferences(
                                db,
                                table,
                                p0,
                              ).schedulesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'owner_id',
                          typedResults: items,
                        ),
                      if (timeSessionsRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalProfile,
                          LocalProfiles,
                          TimeSession,
                          TimeSessions
                        >(
                          currentTable: table,
                          referencedTable: $LocalProfilesReferences
                              ._timeSessionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalProfilesReferences(
                                db,
                                table,
                                p0,
                              ).timeSessionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'owner_id',
                          typedResults: items,
                        ),
                      if (workDeadlinesRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalProfile,
                          LocalProfiles,
                          WorkDeadline,
                          WorkDeadlines
                        >(
                          currentTable: table,
                          referencedTable: $LocalProfilesReferences
                              ._workDeadlinesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalProfilesReferences(
                                db,
                                table,
                                p0,
                              ).workDeadlinesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'owner_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $LocalProfilesProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      LocalProfiles,
      LocalProfile,
      $LocalProfilesFilterComposer,
      $LocalProfilesOrderingComposer,
      $LocalProfilesAnnotationComposer,
      $LocalProfilesCreateCompanionBuilder,
      $LocalProfilesUpdateCompanionBuilder,
      (LocalProfile, $LocalProfilesReferences),
      LocalProfile,
      PrefetchHooks Function({
        bool localProfileSelectionRefs,
        bool projectsRefs,
        bool categoriesRefs,
        bool tagsRefs,
        bool tasksRefs,
        bool subtasksRefs,
        bool quantityUnitsRefs,
        bool taskGoalsRefs,
        bool schedulesRefs,
        bool timeSessionsRefs,
        bool workDeadlinesRefs,
      })
    >;
typedef $LocalProfileSelectionCreateCompanionBuilder =
    LocalProfileSelectionCompanion Function({
      Value<int> singletonId,
      required String profileId,
    });
typedef $LocalProfileSelectionUpdateCompanionBuilder =
    LocalProfileSelectionCompanion Function({
      Value<int> singletonId,
      Value<String> profileId,
    });

final class $LocalProfileSelectionReferences
    extends
        BaseReferences<
          _$ZamaanDatabase,
          LocalProfileSelection,
          LocalProfileSelectionData
        > {
  $LocalProfileSelectionReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static LocalProfiles _profileIdTable(_$ZamaanDatabase db) => db.localProfiles
      .createAlias('local_profile_selection__profile_id__local_profiles__id');

  $LocalProfilesProcessedTableManager get profileId {
    final $_column = $_itemColumn<String>('profile_id')!;

    final manager = $LocalProfilesTableManager(
      $_db,
      $_db.localProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_profileIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $LocalProfileSelectionFilterComposer
    extends Composer<_$ZamaanDatabase, LocalProfileSelection> {
  $LocalProfileSelectionFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get singletonId => $composableBuilder(
    column: $table.singletonId,
    builder: (column) => ColumnFilters(column),
  );

  $LocalProfilesFilterComposer get profileId {
    final $LocalProfilesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.profileId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesFilterComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalProfileSelectionOrderingComposer
    extends Composer<_$ZamaanDatabase, LocalProfileSelection> {
  $LocalProfileSelectionOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get singletonId => $composableBuilder(
    column: $table.singletonId,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalProfilesOrderingComposer get profileId {
    final $LocalProfilesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.profileId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesOrderingComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalProfileSelectionAnnotationComposer
    extends Composer<_$ZamaanDatabase, LocalProfileSelection> {
  $LocalProfileSelectionAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get singletonId => $composableBuilder(
    column: $table.singletonId,
    builder: (column) => column,
  );

  $LocalProfilesAnnotationComposer get profileId {
    final $LocalProfilesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.profileId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesAnnotationComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalProfileSelectionTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          LocalProfileSelection,
          LocalProfileSelectionData,
          $LocalProfileSelectionFilterComposer,
          $LocalProfileSelectionOrderingComposer,
          $LocalProfileSelectionAnnotationComposer,
          $LocalProfileSelectionCreateCompanionBuilder,
          $LocalProfileSelectionUpdateCompanionBuilder,
          (LocalProfileSelectionData, $LocalProfileSelectionReferences),
          LocalProfileSelectionData,
          PrefetchHooks Function({bool profileId})
        > {
  $LocalProfileSelectionTableManager(
    _$ZamaanDatabase db,
    LocalProfileSelection table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalProfileSelectionFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalProfileSelectionOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalProfileSelectionAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> singletonId = const Value.absent(),
                Value<String> profileId = const Value.absent(),
              }) => LocalProfileSelectionCompanion(
                singletonId: singletonId,
                profileId: profileId,
              ),
          createCompanionCallback:
              ({
                Value<int> singletonId = const Value.absent(),
                required String profileId,
              }) => LocalProfileSelectionCompanion.insert(
                singletonId: singletonId,
                profileId: profileId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalProfileSelection, LocalProfileSelectionData>(
                    table,
                  ),
                  $LocalProfileSelectionReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({profileId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (profileId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.profileId,
                        referencedTable: $LocalProfileSelectionReferences
                            ._profileIdTable(db),
                        referencedColumn: $LocalProfileSelectionReferences
                            ._profileIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $LocalProfileSelectionProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      LocalProfileSelection,
      LocalProfileSelectionData,
      $LocalProfileSelectionFilterComposer,
      $LocalProfileSelectionOrderingComposer,
      $LocalProfileSelectionAnnotationComposer,
      $LocalProfileSelectionCreateCompanionBuilder,
      $LocalProfileSelectionUpdateCompanionBuilder,
      (LocalProfileSelectionData, $LocalProfileSelectionReferences),
      LocalProfileSelectionData,
      PrefetchHooks Function({bool profileId})
    >;
typedef $ProjectsCreateCompanionBuilder = ProjectsCompanion Function({
  required String id,
  required String ownerId,
  required String title,
  Value<String?> description,
  required int colorCode,
  required int iconCode,
  Value<int> archived,
  Value<int?> sortOrder,
  required int createdAtMs,
  Value<int?> updatedAtMs,
  Value<int> rowid,
});
typedef $ProjectsUpdateCompanionBuilder = ProjectsCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String> title,
  Value<String?> description,
  Value<int> colorCode,
  Value<int> iconCode,
  Value<int> archived,
  Value<int?> sortOrder,
  Value<int> createdAtMs,
  Value<int?> updatedAtMs,
  Value<int> rowid,
});

final class $ProjectsReferences
    extends BaseReferences<_$ZamaanDatabase, Projects, Project> {
  $ProjectsReferences(super.$_db, super.$_table, super.$_typedResult);

  static LocalProfiles _ownerIdTable(_$ZamaanDatabase db) =>
      db.localProfiles.createAlias('projects__owner_id__local_profiles__id');

  $LocalProfilesProcessedTableManager get ownerId {
    final $_column = $_itemColumn<String>('owner_id')!;

    final manager = $LocalProfilesTableManager(
      $_db,
      $_db.localProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ownerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $ProjectsFilterComposer extends Composer<_$ZamaanDatabase, Projects> {
  $ProjectsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colorCode => $composableBuilder(
    column: $table.colorCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get iconCode => $composableBuilder(
    column: $table.iconCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  $LocalProfilesFilterComposer get ownerId {
    final $LocalProfilesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesFilterComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ProjectsOrderingComposer extends Composer<_$ZamaanDatabase, Projects> {
  $ProjectsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colorCode => $composableBuilder(
    column: $table.colorCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get iconCode => $composableBuilder(
    column: $table.iconCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalProfilesOrderingComposer get ownerId {
    final $LocalProfilesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesOrderingComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ProjectsAnnotationComposer extends Composer<_$ZamaanDatabase, Projects> {
  $ProjectsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<int> get colorCode =>
      $composableBuilder(column: $table.colorCode, builder: (column) => column);

  GeneratedColumn<int> get iconCode =>
      $composableBuilder(column: $table.iconCode, builder: (column) => column);

  GeneratedColumn<int> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  $LocalProfilesAnnotationComposer get ownerId {
    final $LocalProfilesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesAnnotationComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ProjectsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          Projects,
          Project,
          $ProjectsFilterComposer,
          $ProjectsOrderingComposer,
          $ProjectsAnnotationComposer,
          $ProjectsCreateCompanionBuilder,
          $ProjectsUpdateCompanionBuilder,
          (Project, $ProjectsReferences),
          Project,
          PrefetchHooks Function({bool ownerId})
        > {
  $ProjectsTableManager(_$ZamaanDatabase db, Projects table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ProjectsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ProjectsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ProjectsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<int> colorCode = const Value.absent(),
                Value<int> iconCode = const Value.absent(),
                Value<int> archived = const Value.absent(),
                Value<int?> sortOrder = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int?> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProjectsCompanion(
                id: id,
                ownerId: ownerId,
                title: title,
                description: description,
                colorCode: colorCode,
                iconCode: iconCode,
                archived: archived,
                sortOrder: sortOrder,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String title,
                Value<String?> description = const Value.absent(),
                required int colorCode,
                required int iconCode,
                Value<int> archived = const Value.absent(),
                Value<int?> sortOrder = const Value.absent(),
                required int createdAtMs,
                Value<int?> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProjectsCompanion.insert(
                id: id,
                ownerId: ownerId,
                title: title,
                description: description,
                colorCode: colorCode,
                iconCode: iconCode,
                archived: archived,
                sortOrder: sortOrder,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Projects, Project>(table),
                  $ProjectsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({ownerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (ownerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ownerId,
                        referencedTable: $ProjectsReferences._ownerIdTable(db),
                        referencedColumn: $ProjectsReferences
                            ._ownerIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $ProjectsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      Projects,
      Project,
      $ProjectsFilterComposer,
      $ProjectsOrderingComposer,
      $ProjectsAnnotationComposer,
      $ProjectsCreateCompanionBuilder,
      $ProjectsUpdateCompanionBuilder,
      (Project, $ProjectsReferences),
      Project,
      PrefetchHooks Function({bool ownerId})
    >;
typedef $CategoriesCreateCompanionBuilder = CategoriesCompanion Function({
  required String id,
  required String ownerId,
  required String title,
  Value<String?> description,
  required int colorCode,
  required int iconCode,
  Value<int?> sortOrder,
  required int createdAtMs,
  Value<int?> updatedAtMs,
  Value<int> rowid,
});
typedef $CategoriesUpdateCompanionBuilder = CategoriesCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String> title,
  Value<String?> description,
  Value<int> colorCode,
  Value<int> iconCode,
  Value<int?> sortOrder,
  Value<int> createdAtMs,
  Value<int?> updatedAtMs,
  Value<int> rowid,
});

final class $CategoriesReferences
    extends BaseReferences<_$ZamaanDatabase, Categories, Category> {
  $CategoriesReferences(super.$_db, super.$_table, super.$_typedResult);

  static LocalProfiles _ownerIdTable(_$ZamaanDatabase db) =>
      db.localProfiles.createAlias('categories__owner_id__local_profiles__id');

  $LocalProfilesProcessedTableManager get ownerId {
    final $_column = $_itemColumn<String>('owner_id')!;

    final manager = $LocalProfilesTableManager(
      $_db,
      $_db.localProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ownerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $CategoriesFilterComposer extends Composer<_$ZamaanDatabase, Categories> {
  $CategoriesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colorCode => $composableBuilder(
    column: $table.colorCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get iconCode => $composableBuilder(
    column: $table.iconCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  $LocalProfilesFilterComposer get ownerId {
    final $LocalProfilesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesFilterComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $CategoriesOrderingComposer
    extends Composer<_$ZamaanDatabase, Categories> {
  $CategoriesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colorCode => $composableBuilder(
    column: $table.colorCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get iconCode => $composableBuilder(
    column: $table.iconCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalProfilesOrderingComposer get ownerId {
    final $LocalProfilesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesOrderingComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $CategoriesAnnotationComposer
    extends Composer<_$ZamaanDatabase, Categories> {
  $CategoriesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<int> get colorCode =>
      $composableBuilder(column: $table.colorCode, builder: (column) => column);

  GeneratedColumn<int> get iconCode =>
      $composableBuilder(column: $table.iconCode, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  $LocalProfilesAnnotationComposer get ownerId {
    final $LocalProfilesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesAnnotationComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $CategoriesTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          Categories,
          Category,
          $CategoriesFilterComposer,
          $CategoriesOrderingComposer,
          $CategoriesAnnotationComposer,
          $CategoriesCreateCompanionBuilder,
          $CategoriesUpdateCompanionBuilder,
          (Category, $CategoriesReferences),
          Category,
          PrefetchHooks Function({bool ownerId})
        > {
  $CategoriesTableManager(_$ZamaanDatabase db, Categories table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $CategoriesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $CategoriesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $CategoriesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<int> colorCode = const Value.absent(),
                Value<int> iconCode = const Value.absent(),
                Value<int?> sortOrder = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int?> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion(
                id: id,
                ownerId: ownerId,
                title: title,
                description: description,
                colorCode: colorCode,
                iconCode: iconCode,
                sortOrder: sortOrder,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String title,
                Value<String?> description = const Value.absent(),
                required int colorCode,
                required int iconCode,
                Value<int?> sortOrder = const Value.absent(),
                required int createdAtMs,
                Value<int?> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion.insert(
                id: id,
                ownerId: ownerId,
                title: title,
                description: description,
                colorCode: colorCode,
                iconCode: iconCode,
                sortOrder: sortOrder,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Categories, Category>(table),
                  $CategoriesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({ownerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (ownerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ownerId,
                        referencedTable: $CategoriesReferences._ownerIdTable(
                          db,
                        ),
                        referencedColumn: $CategoriesReferences
                            ._ownerIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $CategoriesProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      Categories,
      Category,
      $CategoriesFilterComposer,
      $CategoriesOrderingComposer,
      $CategoriesAnnotationComposer,
      $CategoriesCreateCompanionBuilder,
      $CategoriesUpdateCompanionBuilder,
      (Category, $CategoriesReferences),
      Category,
      PrefetchHooks Function({bool ownerId})
    >;
typedef $TagsCreateCompanionBuilder = TagsCompanion Function({
  required String id,
  required String ownerId,
  required String title,
  Value<String?> description,
  required int colorCode,
  required int iconCode,
  Value<int?> sortOrder,
  required int createdAtMs,
  Value<int?> updatedAtMs,
  Value<int> rowid,
});
typedef $TagsUpdateCompanionBuilder = TagsCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String> title,
  Value<String?> description,
  Value<int> colorCode,
  Value<int> iconCode,
  Value<int?> sortOrder,
  Value<int> createdAtMs,
  Value<int?> updatedAtMs,
  Value<int> rowid,
});

final class $TagsReferences
    extends BaseReferences<_$ZamaanDatabase, Tags, Tag> {
  $TagsReferences(super.$_db, super.$_table, super.$_typedResult);

  static LocalProfiles _ownerIdTable(_$ZamaanDatabase db) =>
      db.localProfiles.createAlias('tags__owner_id__local_profiles__id');

  $LocalProfilesProcessedTableManager get ownerId {
    final $_column = $_itemColumn<String>('owner_id')!;

    final manager = $LocalProfilesTableManager(
      $_db,
      $_db.localProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ownerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $TagsFilterComposer extends Composer<_$ZamaanDatabase, Tags> {
  $TagsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colorCode => $composableBuilder(
    column: $table.colorCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get iconCode => $composableBuilder(
    column: $table.iconCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  $LocalProfilesFilterComposer get ownerId {
    final $LocalProfilesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesFilterComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TagsOrderingComposer extends Composer<_$ZamaanDatabase, Tags> {
  $TagsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colorCode => $composableBuilder(
    column: $table.colorCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get iconCode => $composableBuilder(
    column: $table.iconCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalProfilesOrderingComposer get ownerId {
    final $LocalProfilesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesOrderingComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TagsAnnotationComposer extends Composer<_$ZamaanDatabase, Tags> {
  $TagsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<int> get colorCode =>
      $composableBuilder(column: $table.colorCode, builder: (column) => column);

  GeneratedColumn<int> get iconCode =>
      $composableBuilder(column: $table.iconCode, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  $LocalProfilesAnnotationComposer get ownerId {
    final $LocalProfilesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesAnnotationComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TagsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          Tags,
          Tag,
          $TagsFilterComposer,
          $TagsOrderingComposer,
          $TagsAnnotationComposer,
          $TagsCreateCompanionBuilder,
          $TagsUpdateCompanionBuilder,
          (Tag, $TagsReferences),
          Tag,
          PrefetchHooks Function({bool ownerId})
        > {
  $TagsTableManager(_$ZamaanDatabase db, Tags table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $TagsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $TagsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $TagsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<int> colorCode = const Value.absent(),
                Value<int> iconCode = const Value.absent(),
                Value<int?> sortOrder = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int?> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TagsCompanion(
                id: id,
                ownerId: ownerId,
                title: title,
                description: description,
                colorCode: colorCode,
                iconCode: iconCode,
                sortOrder: sortOrder,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String title,
                Value<String?> description = const Value.absent(),
                required int colorCode,
                required int iconCode,
                Value<int?> sortOrder = const Value.absent(),
                required int createdAtMs,
                Value<int?> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TagsCompanion.insert(
                id: id,
                ownerId: ownerId,
                title: title,
                description: description,
                colorCode: colorCode,
                iconCode: iconCode,
                sortOrder: sortOrder,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Tags, Tag>(table),
                  $TagsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({ownerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (ownerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ownerId,
                        referencedTable: $TagsReferences._ownerIdTable(db),
                        referencedColumn: $TagsReferences._ownerIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $TagsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      Tags,
      Tag,
      $TagsFilterComposer,
      $TagsOrderingComposer,
      $TagsAnnotationComposer,
      $TagsCreateCompanionBuilder,
      $TagsUpdateCompanionBuilder,
      (Tag, $TagsReferences),
      Tag,
      PrefetchHooks Function({bool ownerId})
    >;
typedef $TasksCreateCompanionBuilder = TasksCompanion Function({
  required String id,
  required String ownerId,
  required String title,
  Value<String?> description,
  required int colorCode,
  required int iconCode,
  required String priorityCode,
  required String statusCode,
  Value<String?> projectId,
  Value<String?> categoryId,
  Value<int> archived,
  Value<int?> sortOrder,
  required int createdAtMs,
  Value<int?> updatedAtMs,
  Value<int> rowid,
});
typedef $TasksUpdateCompanionBuilder = TasksCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String> title,
  Value<String?> description,
  Value<int> colorCode,
  Value<int> iconCode,
  Value<String> priorityCode,
  Value<String> statusCode,
  Value<String?> projectId,
  Value<String?> categoryId,
  Value<int> archived,
  Value<int?> sortOrder,
  Value<int> createdAtMs,
  Value<int?> updatedAtMs,
  Value<int> rowid,
});

final class $TasksReferences
    extends BaseReferences<_$ZamaanDatabase, Tasks, Task> {
  $TasksReferences(super.$_db, super.$_table, super.$_typedResult);

  static LocalProfiles _ownerIdTable(_$ZamaanDatabase db) =>
      db.localProfiles.createAlias('tasks__owner_id__local_profiles__id');

  $LocalProfilesProcessedTableManager get ownerId {
    final $_column = $_itemColumn<String>('owner_id')!;

    final manager = $LocalProfilesTableManager(
      $_db,
      $_db.localProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ownerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $TasksFilterComposer extends Composer<_$ZamaanDatabase, Tasks> {
  $TasksFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colorCode => $composableBuilder(
    column: $table.colorCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get iconCode => $composableBuilder(
    column: $table.iconCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get priorityCode => $composableBuilder(
    column: $table.priorityCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get statusCode => $composableBuilder(
    column: $table.statusCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  $LocalProfilesFilterComposer get ownerId {
    final $LocalProfilesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesFilterComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TasksOrderingComposer extends Composer<_$ZamaanDatabase, Tasks> {
  $TasksOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colorCode => $composableBuilder(
    column: $table.colorCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get iconCode => $composableBuilder(
    column: $table.iconCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get priorityCode => $composableBuilder(
    column: $table.priorityCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get statusCode => $composableBuilder(
    column: $table.statusCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalProfilesOrderingComposer get ownerId {
    final $LocalProfilesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesOrderingComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TasksAnnotationComposer extends Composer<_$ZamaanDatabase, Tasks> {
  $TasksAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<int> get colorCode =>
      $composableBuilder(column: $table.colorCode, builder: (column) => column);

  GeneratedColumn<int> get iconCode =>
      $composableBuilder(column: $table.iconCode, builder: (column) => column);

  GeneratedColumn<String> get priorityCode => $composableBuilder(
    column: $table.priorityCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get statusCode => $composableBuilder(
    column: $table.statusCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get projectId =>
      $composableBuilder(column: $table.projectId, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  $LocalProfilesAnnotationComposer get ownerId {
    final $LocalProfilesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesAnnotationComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TasksTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          Tasks,
          Task,
          $TasksFilterComposer,
          $TasksOrderingComposer,
          $TasksAnnotationComposer,
          $TasksCreateCompanionBuilder,
          $TasksUpdateCompanionBuilder,
          (Task, $TasksReferences),
          Task,
          PrefetchHooks Function({bool ownerId})
        > {
  $TasksTableManager(_$ZamaanDatabase db, Tasks table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $TasksFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $TasksOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $TasksAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<int> colorCode = const Value.absent(),
                Value<int> iconCode = const Value.absent(),
                Value<String> priorityCode = const Value.absent(),
                Value<String> statusCode = const Value.absent(),
                Value<String?> projectId = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<int> archived = const Value.absent(),
                Value<int?> sortOrder = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int?> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TasksCompanion(
                id: id,
                ownerId: ownerId,
                title: title,
                description: description,
                colorCode: colorCode,
                iconCode: iconCode,
                priorityCode: priorityCode,
                statusCode: statusCode,
                projectId: projectId,
                categoryId: categoryId,
                archived: archived,
                sortOrder: sortOrder,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String title,
                Value<String?> description = const Value.absent(),
                required int colorCode,
                required int iconCode,
                required String priorityCode,
                required String statusCode,
                Value<String?> projectId = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<int> archived = const Value.absent(),
                Value<int?> sortOrder = const Value.absent(),
                required int createdAtMs,
                Value<int?> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TasksCompanion.insert(
                id: id,
                ownerId: ownerId,
                title: title,
                description: description,
                colorCode: colorCode,
                iconCode: iconCode,
                priorityCode: priorityCode,
                statusCode: statusCode,
                projectId: projectId,
                categoryId: categoryId,
                archived: archived,
                sortOrder: sortOrder,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Tasks, Task>(table),
                  $TasksReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({ownerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (ownerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ownerId,
                        referencedTable: $TasksReferences._ownerIdTable(db),
                        referencedColumn: $TasksReferences._ownerIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $TasksProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      Tasks,
      Task,
      $TasksFilterComposer,
      $TasksOrderingComposer,
      $TasksAnnotationComposer,
      $TasksCreateCompanionBuilder,
      $TasksUpdateCompanionBuilder,
      (Task, $TasksReferences),
      Task,
      PrefetchHooks Function({bool ownerId})
    >;
typedef $SubtasksCreateCompanionBuilder = SubtasksCompanion Function({
  required String id,
  required String ownerId,
  required String taskId,
  required String title,
  Value<String?> description,
  required String priorityCode,
  required String statusCode,
  Value<int?> sortOrder,
  required int createdAtMs,
  Value<int?> updatedAtMs,
  Value<int> rowid,
});
typedef $SubtasksUpdateCompanionBuilder = SubtasksCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String> taskId,
  Value<String> title,
  Value<String?> description,
  Value<String> priorityCode,
  Value<String> statusCode,
  Value<int?> sortOrder,
  Value<int> createdAtMs,
  Value<int?> updatedAtMs,
  Value<int> rowid,
});

final class $SubtasksReferences
    extends BaseReferences<_$ZamaanDatabase, Subtasks, Subtask> {
  $SubtasksReferences(super.$_db, super.$_table, super.$_typedResult);

  static LocalProfiles _ownerIdTable(_$ZamaanDatabase db) =>
      db.localProfiles.createAlias('subtasks__owner_id__local_profiles__id');

  $LocalProfilesProcessedTableManager get ownerId {
    final $_column = $_itemColumn<String>('owner_id')!;

    final manager = $LocalProfilesTableManager(
      $_db,
      $_db.localProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ownerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $SubtasksFilterComposer extends Composer<_$ZamaanDatabase, Subtasks> {
  $SubtasksFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get priorityCode => $composableBuilder(
    column: $table.priorityCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get statusCode => $composableBuilder(
    column: $table.statusCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  $LocalProfilesFilterComposer get ownerId {
    final $LocalProfilesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesFilterComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $SubtasksOrderingComposer extends Composer<_$ZamaanDatabase, Subtasks> {
  $SubtasksOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get priorityCode => $composableBuilder(
    column: $table.priorityCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get statusCode => $composableBuilder(
    column: $table.statusCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalProfilesOrderingComposer get ownerId {
    final $LocalProfilesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesOrderingComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $SubtasksAnnotationComposer extends Composer<_$ZamaanDatabase, Subtasks> {
  $SubtasksAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get priorityCode => $composableBuilder(
    column: $table.priorityCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get statusCode => $composableBuilder(
    column: $table.statusCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  $LocalProfilesAnnotationComposer get ownerId {
    final $LocalProfilesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesAnnotationComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $SubtasksTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          Subtasks,
          Subtask,
          $SubtasksFilterComposer,
          $SubtasksOrderingComposer,
          $SubtasksAnnotationComposer,
          $SubtasksCreateCompanionBuilder,
          $SubtasksUpdateCompanionBuilder,
          (Subtask, $SubtasksReferences),
          Subtask,
          PrefetchHooks Function({bool ownerId})
        > {
  $SubtasksTableManager(_$ZamaanDatabase db, Subtasks table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SubtasksFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SubtasksOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SubtasksAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> taskId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String> priorityCode = const Value.absent(),
                Value<String> statusCode = const Value.absent(),
                Value<int?> sortOrder = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int?> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SubtasksCompanion(
                id: id,
                ownerId: ownerId,
                taskId: taskId,
                title: title,
                description: description,
                priorityCode: priorityCode,
                statusCode: statusCode,
                sortOrder: sortOrder,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String taskId,
                required String title,
                Value<String?> description = const Value.absent(),
                required String priorityCode,
                required String statusCode,
                Value<int?> sortOrder = const Value.absent(),
                required int createdAtMs,
                Value<int?> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SubtasksCompanion.insert(
                id: id,
                ownerId: ownerId,
                taskId: taskId,
                title: title,
                description: description,
                priorityCode: priorityCode,
                statusCode: statusCode,
                sortOrder: sortOrder,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Subtasks, Subtask>(table),
                  $SubtasksReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({ownerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (ownerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ownerId,
                        referencedTable: $SubtasksReferences._ownerIdTable(db),
                        referencedColumn: $SubtasksReferences
                            ._ownerIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $SubtasksProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      Subtasks,
      Subtask,
      $SubtasksFilterComposer,
      $SubtasksOrderingComposer,
      $SubtasksAnnotationComposer,
      $SubtasksCreateCompanionBuilder,
      $SubtasksUpdateCompanionBuilder,
      (Subtask, $SubtasksReferences),
      Subtask,
      PrefetchHooks Function({bool ownerId})
    >;
typedef $SubtaskArchivesCreateCompanionBuilder =
    SubtaskArchivesCompanion Function({
      required String subtaskId,
      required String ownerId,
      Value<int> rowid,
    });
typedef $SubtaskArchivesUpdateCompanionBuilder =
    SubtaskArchivesCompanion Function({
      Value<String> subtaskId,
      Value<String> ownerId,
      Value<int> rowid,
    });

class $SubtaskArchivesFilterComposer
    extends Composer<_$ZamaanDatabase, SubtaskArchives> {
  $SubtaskArchivesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get subtaskId => $composableBuilder(
    column: $table.subtaskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );
}

class $SubtaskArchivesOrderingComposer
    extends Composer<_$ZamaanDatabase, SubtaskArchives> {
  $SubtaskArchivesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get subtaskId => $composableBuilder(
    column: $table.subtaskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $SubtaskArchivesAnnotationComposer
    extends Composer<_$ZamaanDatabase, SubtaskArchives> {
  $SubtaskArchivesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get subtaskId =>
      $composableBuilder(column: $table.subtaskId, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);
}

class $SubtaskArchivesTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          SubtaskArchives,
          SubtaskArchive,
          $SubtaskArchivesFilterComposer,
          $SubtaskArchivesOrderingComposer,
          $SubtaskArchivesAnnotationComposer,
          $SubtaskArchivesCreateCompanionBuilder,
          $SubtaskArchivesUpdateCompanionBuilder,
          (
            SubtaskArchive,
            BaseReferences<_$ZamaanDatabase, SubtaskArchives, SubtaskArchive>,
          ),
          SubtaskArchive,
          PrefetchHooks Function()
        > {
  $SubtaskArchivesTableManager(_$ZamaanDatabase db, SubtaskArchives table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SubtaskArchivesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SubtaskArchivesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SubtaskArchivesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> subtaskId = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SubtaskArchivesCompanion(
                subtaskId: subtaskId,
                ownerId: ownerId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String subtaskId,
                required String ownerId,
                Value<int> rowid = const Value.absent(),
              }) => SubtaskArchivesCompanion.insert(
                subtaskId: subtaskId,
                ownerId: ownerId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<SubtaskArchives, SubtaskArchive>(table),
                  BaseReferences<
                    _$ZamaanDatabase,
                    SubtaskArchives,
                    SubtaskArchive
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $SubtaskArchivesProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      SubtaskArchives,
      SubtaskArchive,
      $SubtaskArchivesFilterComposer,
      $SubtaskArchivesOrderingComposer,
      $SubtaskArchivesAnnotationComposer,
      $SubtaskArchivesCreateCompanionBuilder,
      $SubtaskArchivesUpdateCompanionBuilder,
      (
        SubtaskArchive,
        BaseReferences<_$ZamaanDatabase, SubtaskArchives, SubtaskArchive>,
      ),
      SubtaskArchive,
      PrefetchHooks Function()
    >;
typedef $TaskTagsCreateCompanionBuilder = TaskTagsCompanion Function({
  required String taskId,
  required String tagId,
  required String ownerId,
  Value<int> rowid,
});
typedef $TaskTagsUpdateCompanionBuilder = TaskTagsCompanion Function({
  Value<String> taskId,
  Value<String> tagId,
  Value<String> ownerId,
  Value<int> rowid,
});

class $TaskTagsFilterComposer extends Composer<_$ZamaanDatabase, TaskTags> {
  $TaskTagsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagId => $composableBuilder(
    column: $table.tagId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );
}

class $TaskTagsOrderingComposer extends Composer<_$ZamaanDatabase, TaskTags> {
  $TaskTagsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagId => $composableBuilder(
    column: $table.tagId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $TaskTagsAnnotationComposer extends Composer<_$ZamaanDatabase, TaskTags> {
  $TaskTagsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<String> get tagId =>
      $composableBuilder(column: $table.tagId, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);
}

class $TaskTagsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          TaskTags,
          TaskTag,
          $TaskTagsFilterComposer,
          $TaskTagsOrderingComposer,
          $TaskTagsAnnotationComposer,
          $TaskTagsCreateCompanionBuilder,
          $TaskTagsUpdateCompanionBuilder,
          (TaskTag, BaseReferences<_$ZamaanDatabase, TaskTags, TaskTag>),
          TaskTag,
          PrefetchHooks Function()
        > {
  $TaskTagsTableManager(_$ZamaanDatabase db, TaskTags table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $TaskTagsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $TaskTagsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $TaskTagsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> taskId = const Value.absent(),
                Value<String> tagId = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TaskTagsCompanion(
                taskId: taskId,
                tagId: tagId,
                ownerId: ownerId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String taskId,
                required String tagId,
                required String ownerId,
                Value<int> rowid = const Value.absent(),
              }) => TaskTagsCompanion.insert(
                taskId: taskId,
                tagId: tagId,
                ownerId: ownerId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<TaskTags, TaskTag>(table),
                  BaseReferences<_$ZamaanDatabase, TaskTags, TaskTag>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $TaskTagsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      TaskTags,
      TaskTag,
      $TaskTagsFilterComposer,
      $TaskTagsOrderingComposer,
      $TaskTagsAnnotationComposer,
      $TaskTagsCreateCompanionBuilder,
      $TaskTagsUpdateCompanionBuilder,
      (TaskTag, BaseReferences<_$ZamaanDatabase, TaskTags, TaskTag>),
      TaskTag,
      PrefetchHooks Function()
    >;
typedef $QuantityUnitsCreateCompanionBuilder = QuantityUnitsCompanion Function({
  required String id,
  required String ownerId,
  required String label,
  required int decimalPlaces,
  Value<int> rowid,
});
typedef $QuantityUnitsUpdateCompanionBuilder = QuantityUnitsCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String> label,
  Value<int> decimalPlaces,
  Value<int> rowid,
});

final class $QuantityUnitsReferences
    extends BaseReferences<_$ZamaanDatabase, QuantityUnits, QuantityUnit> {
  $QuantityUnitsReferences(super.$_db, super.$_table, super.$_typedResult);

  static LocalProfiles _ownerIdTable(_$ZamaanDatabase db) => db.localProfiles
      .createAlias('quantity_units__owner_id__local_profiles__id');

  $LocalProfilesProcessedTableManager get ownerId {
    final $_column = $_itemColumn<String>('owner_id')!;

    final manager = $LocalProfilesTableManager(
      $_db,
      $_db.localProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ownerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $QuantityUnitsFilterComposer
    extends Composer<_$ZamaanDatabase, QuantityUnits> {
  $QuantityUnitsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get decimalPlaces => $composableBuilder(
    column: $table.decimalPlaces,
    builder: (column) => ColumnFilters(column),
  );

  $LocalProfilesFilterComposer get ownerId {
    final $LocalProfilesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesFilterComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $QuantityUnitsOrderingComposer
    extends Composer<_$ZamaanDatabase, QuantityUnits> {
  $QuantityUnitsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get decimalPlaces => $composableBuilder(
    column: $table.decimalPlaces,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalProfilesOrderingComposer get ownerId {
    final $LocalProfilesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesOrderingComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $QuantityUnitsAnnotationComposer
    extends Composer<_$ZamaanDatabase, QuantityUnits> {
  $QuantityUnitsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<int> get decimalPlaces => $composableBuilder(
    column: $table.decimalPlaces,
    builder: (column) => column,
  );

  $LocalProfilesAnnotationComposer get ownerId {
    final $LocalProfilesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesAnnotationComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $QuantityUnitsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          QuantityUnits,
          QuantityUnit,
          $QuantityUnitsFilterComposer,
          $QuantityUnitsOrderingComposer,
          $QuantityUnitsAnnotationComposer,
          $QuantityUnitsCreateCompanionBuilder,
          $QuantityUnitsUpdateCompanionBuilder,
          (QuantityUnit, $QuantityUnitsReferences),
          QuantityUnit,
          PrefetchHooks Function({bool ownerId})
        > {
  $QuantityUnitsTableManager(_$ZamaanDatabase db, QuantityUnits table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $QuantityUnitsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $QuantityUnitsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $QuantityUnitsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<int> decimalPlaces = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => QuantityUnitsCompanion(
                id: id,
                ownerId: ownerId,
                label: label,
                decimalPlaces: decimalPlaces,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String label,
                required int decimalPlaces,
                Value<int> rowid = const Value.absent(),
              }) => QuantityUnitsCompanion.insert(
                id: id,
                ownerId: ownerId,
                label: label,
                decimalPlaces: decimalPlaces,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<QuantityUnits, QuantityUnit>(table),
                  $QuantityUnitsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({ownerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (ownerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ownerId,
                        referencedTable: $QuantityUnitsReferences._ownerIdTable(
                          db,
                        ),
                        referencedColumn: $QuantityUnitsReferences
                            ._ownerIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $QuantityUnitsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      QuantityUnits,
      QuantityUnit,
      $QuantityUnitsFilterComposer,
      $QuantityUnitsOrderingComposer,
      $QuantityUnitsAnnotationComposer,
      $QuantityUnitsCreateCompanionBuilder,
      $QuantityUnitsUpdateCompanionBuilder,
      (QuantityUnit, $QuantityUnitsReferences),
      QuantityUnit,
      PrefetchHooks Function({bool ownerId})
    >;
typedef $TaskGoalsCreateCompanionBuilder = TaskGoalsCompanion Function({
  required String id,
  required String ownerId,
  Value<String?> taskId,
  Value<String?> subtaskId,
  required String kind,
  required String scope,
  required int currentRevision,
  Value<int> rowid,
});
typedef $TaskGoalsUpdateCompanionBuilder = TaskGoalsCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String?> taskId,
  Value<String?> subtaskId,
  Value<String> kind,
  Value<String> scope,
  Value<int> currentRevision,
  Value<int> rowid,
});

final class $TaskGoalsReferences
    extends BaseReferences<_$ZamaanDatabase, TaskGoals, TaskGoal> {
  $TaskGoalsReferences(super.$_db, super.$_table, super.$_typedResult);

  static LocalProfiles _ownerIdTable(_$ZamaanDatabase db) =>
      db.localProfiles.createAlias('task_goals__owner_id__local_profiles__id');

  $LocalProfilesProcessedTableManager get ownerId {
    final $_column = $_itemColumn<String>('owner_id')!;

    final manager = $LocalProfilesTableManager(
      $_db,
      $_db.localProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ownerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $TaskGoalsFilterComposer extends Composer<_$ZamaanDatabase, TaskGoals> {
  $TaskGoalsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subtaskId => $composableBuilder(
    column: $table.subtaskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentRevision => $composableBuilder(
    column: $table.currentRevision,
    builder: (column) => ColumnFilters(column),
  );

  $LocalProfilesFilterComposer get ownerId {
    final $LocalProfilesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesFilterComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TaskGoalsOrderingComposer extends Composer<_$ZamaanDatabase, TaskGoals> {
  $TaskGoalsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subtaskId => $composableBuilder(
    column: $table.subtaskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentRevision => $composableBuilder(
    column: $table.currentRevision,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalProfilesOrderingComposer get ownerId {
    final $LocalProfilesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesOrderingComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TaskGoalsAnnotationComposer
    extends Composer<_$ZamaanDatabase, TaskGoals> {
  $TaskGoalsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<String> get subtaskId =>
      $composableBuilder(column: $table.subtaskId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<int> get currentRevision => $composableBuilder(
    column: $table.currentRevision,
    builder: (column) => column,
  );

  $LocalProfilesAnnotationComposer get ownerId {
    final $LocalProfilesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesAnnotationComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TaskGoalsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          TaskGoals,
          TaskGoal,
          $TaskGoalsFilterComposer,
          $TaskGoalsOrderingComposer,
          $TaskGoalsAnnotationComposer,
          $TaskGoalsCreateCompanionBuilder,
          $TaskGoalsUpdateCompanionBuilder,
          (TaskGoal, $TaskGoalsReferences),
          TaskGoal,
          PrefetchHooks Function({bool ownerId})
        > {
  $TaskGoalsTableManager(_$ZamaanDatabase db, TaskGoals table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $TaskGoalsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $TaskGoalsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $TaskGoalsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String?> taskId = const Value.absent(),
                Value<String?> subtaskId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> scope = const Value.absent(),
                Value<int> currentRevision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TaskGoalsCompanion(
                id: id,
                ownerId: ownerId,
                taskId: taskId,
                subtaskId: subtaskId,
                kind: kind,
                scope: scope,
                currentRevision: currentRevision,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                Value<String?> taskId = const Value.absent(),
                Value<String?> subtaskId = const Value.absent(),
                required String kind,
                required String scope,
                required int currentRevision,
                Value<int> rowid = const Value.absent(),
              }) => TaskGoalsCompanion.insert(
                id: id,
                ownerId: ownerId,
                taskId: taskId,
                subtaskId: subtaskId,
                kind: kind,
                scope: scope,
                currentRevision: currentRevision,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<TaskGoals, TaskGoal>(table),
                  $TaskGoalsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({ownerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (ownerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ownerId,
                        referencedTable: $TaskGoalsReferences._ownerIdTable(db),
                        referencedColumn: $TaskGoalsReferences
                            ._ownerIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $TaskGoalsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      TaskGoals,
      TaskGoal,
      $TaskGoalsFilterComposer,
      $TaskGoalsOrderingComposer,
      $TaskGoalsAnnotationComposer,
      $TaskGoalsCreateCompanionBuilder,
      $TaskGoalsUpdateCompanionBuilder,
      (TaskGoal, $TaskGoalsReferences),
      TaskGoal,
      PrefetchHooks Function({bool ownerId})
    >;
typedef $GoalRevisionsCreateCompanionBuilder = GoalRevisionsCompanion Function({
  required String goalId,
  required String ownerId,
  required int revision,
  required int targetValue,
  Value<String?> unitId,
  required int createdAtMs,
  Value<int> rowid,
});
typedef $GoalRevisionsUpdateCompanionBuilder = GoalRevisionsCompanion Function({
  Value<String> goalId,
  Value<String> ownerId,
  Value<int> revision,
  Value<int> targetValue,
  Value<String?> unitId,
  Value<int> createdAtMs,
  Value<int> rowid,
});

class $GoalRevisionsFilterComposer
    extends Composer<_$ZamaanDatabase, GoalRevisions> {
  $GoalRevisionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get goalId => $composableBuilder(
    column: $table.goalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get targetValue => $composableBuilder(
    column: $table.targetValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unitId => $composableBuilder(
    column: $table.unitId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $GoalRevisionsOrderingComposer
    extends Composer<_$ZamaanDatabase, GoalRevisions> {
  $GoalRevisionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get goalId => $composableBuilder(
    column: $table.goalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetValue => $composableBuilder(
    column: $table.targetValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unitId => $composableBuilder(
    column: $table.unitId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $GoalRevisionsAnnotationComposer
    extends Composer<_$ZamaanDatabase, GoalRevisions> {
  $GoalRevisionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get goalId =>
      $composableBuilder(column: $table.goalId, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<int> get targetValue => $composableBuilder(
    column: $table.targetValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unitId =>
      $composableBuilder(column: $table.unitId, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );
}

class $GoalRevisionsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          GoalRevisions,
          GoalRevision,
          $GoalRevisionsFilterComposer,
          $GoalRevisionsOrderingComposer,
          $GoalRevisionsAnnotationComposer,
          $GoalRevisionsCreateCompanionBuilder,
          $GoalRevisionsUpdateCompanionBuilder,
          (
            GoalRevision,
            BaseReferences<_$ZamaanDatabase, GoalRevisions, GoalRevision>,
          ),
          GoalRevision,
          PrefetchHooks Function()
        > {
  $GoalRevisionsTableManager(_$ZamaanDatabase db, GoalRevisions table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $GoalRevisionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $GoalRevisionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $GoalRevisionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> goalId = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int> targetValue = const Value.absent(),
                Value<String?> unitId = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GoalRevisionsCompanion(
                goalId: goalId,
                ownerId: ownerId,
                revision: revision,
                targetValue: targetValue,
                unitId: unitId,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String goalId,
                required String ownerId,
                required int revision,
                required int targetValue,
                Value<String?> unitId = const Value.absent(),
                required int createdAtMs,
                Value<int> rowid = const Value.absent(),
              }) => GoalRevisionsCompanion.insert(
                goalId: goalId,
                ownerId: ownerId,
                revision: revision,
                targetValue: targetValue,
                unitId: unitId,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<GoalRevisions, GoalRevision>(table),
                  BaseReferences<_$ZamaanDatabase, GoalRevisions, GoalRevision>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $GoalRevisionsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      GoalRevisions,
      GoalRevision,
      $GoalRevisionsFilterComposer,
      $GoalRevisionsOrderingComposer,
      $GoalRevisionsAnnotationComposer,
      $GoalRevisionsCreateCompanionBuilder,
      $GoalRevisionsUpdateCompanionBuilder,
      (
        GoalRevision,
        BaseReferences<_$ZamaanDatabase, GoalRevisions, GoalRevision>,
      ),
      GoalRevision,
      PrefetchHooks Function()
    >;
typedef $SchedulesCreateCompanionBuilder = SchedulesCompanion Function({
  required String id,
  required String ownerId,
  Value<String?> taskId,
  Value<String?> subtaskId,
  required int currentRevision,
  Value<int> rowid,
});
typedef $SchedulesUpdateCompanionBuilder = SchedulesCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String?> taskId,
  Value<String?> subtaskId,
  Value<int> currentRevision,
  Value<int> rowid,
});

final class $SchedulesReferences
    extends BaseReferences<_$ZamaanDatabase, Schedules, Schedule> {
  $SchedulesReferences(super.$_db, super.$_table, super.$_typedResult);

  static LocalProfiles _ownerIdTable(_$ZamaanDatabase db) =>
      db.localProfiles.createAlias('schedules__owner_id__local_profiles__id');

  $LocalProfilesProcessedTableManager get ownerId {
    final $_column = $_itemColumn<String>('owner_id')!;

    final manager = $LocalProfilesTableManager(
      $_db,
      $_db.localProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ownerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $SchedulesFilterComposer extends Composer<_$ZamaanDatabase, Schedules> {
  $SchedulesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subtaskId => $composableBuilder(
    column: $table.subtaskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentRevision => $composableBuilder(
    column: $table.currentRevision,
    builder: (column) => ColumnFilters(column),
  );

  $LocalProfilesFilterComposer get ownerId {
    final $LocalProfilesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesFilterComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $SchedulesOrderingComposer extends Composer<_$ZamaanDatabase, Schedules> {
  $SchedulesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subtaskId => $composableBuilder(
    column: $table.subtaskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentRevision => $composableBuilder(
    column: $table.currentRevision,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalProfilesOrderingComposer get ownerId {
    final $LocalProfilesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesOrderingComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $SchedulesAnnotationComposer
    extends Composer<_$ZamaanDatabase, Schedules> {
  $SchedulesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<String> get subtaskId =>
      $composableBuilder(column: $table.subtaskId, builder: (column) => column);

  GeneratedColumn<int> get currentRevision => $composableBuilder(
    column: $table.currentRevision,
    builder: (column) => column,
  );

  $LocalProfilesAnnotationComposer get ownerId {
    final $LocalProfilesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesAnnotationComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $SchedulesTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          Schedules,
          Schedule,
          $SchedulesFilterComposer,
          $SchedulesOrderingComposer,
          $SchedulesAnnotationComposer,
          $SchedulesCreateCompanionBuilder,
          $SchedulesUpdateCompanionBuilder,
          (Schedule, $SchedulesReferences),
          Schedule,
          PrefetchHooks Function({bool ownerId})
        > {
  $SchedulesTableManager(_$ZamaanDatabase db, Schedules table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SchedulesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SchedulesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SchedulesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String?> taskId = const Value.absent(),
                Value<String?> subtaskId = const Value.absent(),
                Value<int> currentRevision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SchedulesCompanion(
                id: id,
                ownerId: ownerId,
                taskId: taskId,
                subtaskId: subtaskId,
                currentRevision: currentRevision,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                Value<String?> taskId = const Value.absent(),
                Value<String?> subtaskId = const Value.absent(),
                required int currentRevision,
                Value<int> rowid = const Value.absent(),
              }) => SchedulesCompanion.insert(
                id: id,
                ownerId: ownerId,
                taskId: taskId,
                subtaskId: subtaskId,
                currentRevision: currentRevision,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Schedules, Schedule>(table),
                  $SchedulesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({ownerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (ownerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ownerId,
                        referencedTable: $SchedulesReferences._ownerIdTable(db),
                        referencedColumn: $SchedulesReferences
                            ._ownerIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $SchedulesProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      Schedules,
      Schedule,
      $SchedulesFilterComposer,
      $SchedulesOrderingComposer,
      $SchedulesAnnotationComposer,
      $SchedulesCreateCompanionBuilder,
      $SchedulesUpdateCompanionBuilder,
      (Schedule, $SchedulesReferences),
      Schedule,
      PrefetchHooks Function({bool ownerId})
    >;
typedef $ScheduleRevisionsCreateCompanionBuilder =
    ScheduleRevisionsCompanion Function({
      required String scheduleId,
      required String ownerId,
      required int revision,
      required String calendarCode,
      Value<String?> frequencyCode,
      Value<int?> intervalCount,
      Value<String?> intervalUnit,
      required String anchorDate,
      Value<String> shape,
      Value<int?> minuteOfDay,
      Value<int?> endMinute,
      Value<int?> endDayOffset,
      required int weekdaysMask,
      Value<String?> timezoneMode,
      Value<String?> timezoneId,
      Value<String?> invalidDatePolicy,
      Value<int?> occurrenceLimit,
      Value<String?> inclusiveEndDate,
      required int createdAtMs,
      Value<int> rowid,
    });
typedef $ScheduleRevisionsUpdateCompanionBuilder =
    ScheduleRevisionsCompanion Function({
      Value<String> scheduleId,
      Value<String> ownerId,
      Value<int> revision,
      Value<String> calendarCode,
      Value<String?> frequencyCode,
      Value<int?> intervalCount,
      Value<String?> intervalUnit,
      Value<String> anchorDate,
      Value<String> shape,
      Value<int?> minuteOfDay,
      Value<int?> endMinute,
      Value<int?> endDayOffset,
      Value<int> weekdaysMask,
      Value<String?> timezoneMode,
      Value<String?> timezoneId,
      Value<String?> invalidDatePolicy,
      Value<int?> occurrenceLimit,
      Value<String?> inclusiveEndDate,
      Value<int> createdAtMs,
      Value<int> rowid,
    });

class $ScheduleRevisionsFilterComposer
    extends Composer<_$ZamaanDatabase, ScheduleRevisions> {
  $ScheduleRevisionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get calendarCode => $composableBuilder(
    column: $table.calendarCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get frequencyCode => $composableBuilder(
    column: $table.frequencyCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get intervalCount => $composableBuilder(
    column: $table.intervalCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get intervalUnit => $composableBuilder(
    column: $table.intervalUnit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get anchorDate => $composableBuilder(
    column: $table.anchorDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shape => $composableBuilder(
    column: $table.shape,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minuteOfDay => $composableBuilder(
    column: $table.minuteOfDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMinute => $composableBuilder(
    column: $table.endMinute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endDayOffset => $composableBuilder(
    column: $table.endDayOffset,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get weekdaysMask => $composableBuilder(
    column: $table.weekdaysMask,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timezoneMode => $composableBuilder(
    column: $table.timezoneMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timezoneId => $composableBuilder(
    column: $table.timezoneId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get invalidDatePolicy => $composableBuilder(
    column: $table.invalidDatePolicy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get occurrenceLimit => $composableBuilder(
    column: $table.occurrenceLimit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inclusiveEndDate => $composableBuilder(
    column: $table.inclusiveEndDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $ScheduleRevisionsOrderingComposer
    extends Composer<_$ZamaanDatabase, ScheduleRevisions> {
  $ScheduleRevisionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get calendarCode => $composableBuilder(
    column: $table.calendarCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get frequencyCode => $composableBuilder(
    column: $table.frequencyCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intervalCount => $composableBuilder(
    column: $table.intervalCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get intervalUnit => $composableBuilder(
    column: $table.intervalUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get anchorDate => $composableBuilder(
    column: $table.anchorDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shape => $composableBuilder(
    column: $table.shape,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minuteOfDay => $composableBuilder(
    column: $table.minuteOfDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMinute => $composableBuilder(
    column: $table.endMinute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endDayOffset => $composableBuilder(
    column: $table.endDayOffset,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get weekdaysMask => $composableBuilder(
    column: $table.weekdaysMask,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timezoneMode => $composableBuilder(
    column: $table.timezoneMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timezoneId => $composableBuilder(
    column: $table.timezoneId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get invalidDatePolicy => $composableBuilder(
    column: $table.invalidDatePolicy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get occurrenceLimit => $composableBuilder(
    column: $table.occurrenceLimit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inclusiveEndDate => $composableBuilder(
    column: $table.inclusiveEndDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ScheduleRevisionsAnnotationComposer
    extends Composer<_$ZamaanDatabase, ScheduleRevisions> {
  $ScheduleRevisionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<String> get calendarCode => $composableBuilder(
    column: $table.calendarCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get frequencyCode => $composableBuilder(
    column: $table.frequencyCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get intervalCount => $composableBuilder(
    column: $table.intervalCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get intervalUnit => $composableBuilder(
    column: $table.intervalUnit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get anchorDate => $composableBuilder(
    column: $table.anchorDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get shape =>
      $composableBuilder(column: $table.shape, builder: (column) => column);

  GeneratedColumn<int> get minuteOfDay => $composableBuilder(
    column: $table.minuteOfDay,
    builder: (column) => column,
  );

  GeneratedColumn<int> get endMinute =>
      $composableBuilder(column: $table.endMinute, builder: (column) => column);

  GeneratedColumn<int> get endDayOffset => $composableBuilder(
    column: $table.endDayOffset,
    builder: (column) => column,
  );

  GeneratedColumn<int> get weekdaysMask => $composableBuilder(
    column: $table.weekdaysMask,
    builder: (column) => column,
  );

  GeneratedColumn<String> get timezoneMode => $composableBuilder(
    column: $table.timezoneMode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get timezoneId => $composableBuilder(
    column: $table.timezoneId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get invalidDatePolicy => $composableBuilder(
    column: $table.invalidDatePolicy,
    builder: (column) => column,
  );

  GeneratedColumn<int> get occurrenceLimit => $composableBuilder(
    column: $table.occurrenceLimit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get inclusiveEndDate => $composableBuilder(
    column: $table.inclusiveEndDate,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );
}

class $ScheduleRevisionsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          ScheduleRevisions,
          ScheduleRevision,
          $ScheduleRevisionsFilterComposer,
          $ScheduleRevisionsOrderingComposer,
          $ScheduleRevisionsAnnotationComposer,
          $ScheduleRevisionsCreateCompanionBuilder,
          $ScheduleRevisionsUpdateCompanionBuilder,
          (
            ScheduleRevision,
            BaseReferences<
              _$ZamaanDatabase,
              ScheduleRevisions,
              ScheduleRevision
            >,
          ),
          ScheduleRevision,
          PrefetchHooks Function()
        > {
  $ScheduleRevisionsTableManager(_$ZamaanDatabase db, ScheduleRevisions table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ScheduleRevisionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ScheduleRevisionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ScheduleRevisionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> scheduleId = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String> calendarCode = const Value.absent(),
                Value<String?> frequencyCode = const Value.absent(),
                Value<int?> intervalCount = const Value.absent(),
                Value<String?> intervalUnit = const Value.absent(),
                Value<String> anchorDate = const Value.absent(),
                Value<String> shape = const Value.absent(),
                Value<int?> minuteOfDay = const Value.absent(),
                Value<int?> endMinute = const Value.absent(),
                Value<int?> endDayOffset = const Value.absent(),
                Value<int> weekdaysMask = const Value.absent(),
                Value<String?> timezoneMode = const Value.absent(),
                Value<String?> timezoneId = const Value.absent(),
                Value<String?> invalidDatePolicy = const Value.absent(),
                Value<int?> occurrenceLimit = const Value.absent(),
                Value<String?> inclusiveEndDate = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScheduleRevisionsCompanion(
                scheduleId: scheduleId,
                ownerId: ownerId,
                revision: revision,
                calendarCode: calendarCode,
                frequencyCode: frequencyCode,
                intervalCount: intervalCount,
                intervalUnit: intervalUnit,
                anchorDate: anchorDate,
                shape: shape,
                minuteOfDay: minuteOfDay,
                endMinute: endMinute,
                endDayOffset: endDayOffset,
                weekdaysMask: weekdaysMask,
                timezoneMode: timezoneMode,
                timezoneId: timezoneId,
                invalidDatePolicy: invalidDatePolicy,
                occurrenceLimit: occurrenceLimit,
                inclusiveEndDate: inclusiveEndDate,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String scheduleId,
                required String ownerId,
                required int revision,
                required String calendarCode,
                Value<String?> frequencyCode = const Value.absent(),
                Value<int?> intervalCount = const Value.absent(),
                Value<String?> intervalUnit = const Value.absent(),
                required String anchorDate,
                Value<String> shape = const Value.absent(),
                Value<int?> minuteOfDay = const Value.absent(),
                Value<int?> endMinute = const Value.absent(),
                Value<int?> endDayOffset = const Value.absent(),
                required int weekdaysMask,
                Value<String?> timezoneMode = const Value.absent(),
                Value<String?> timezoneId = const Value.absent(),
                Value<String?> invalidDatePolicy = const Value.absent(),
                Value<int?> occurrenceLimit = const Value.absent(),
                Value<String?> inclusiveEndDate = const Value.absent(),
                required int createdAtMs,
                Value<int> rowid = const Value.absent(),
              }) => ScheduleRevisionsCompanion.insert(
                scheduleId: scheduleId,
                ownerId: ownerId,
                revision: revision,
                calendarCode: calendarCode,
                frequencyCode: frequencyCode,
                intervalCount: intervalCount,
                intervalUnit: intervalUnit,
                anchorDate: anchorDate,
                shape: shape,
                minuteOfDay: minuteOfDay,
                endMinute: endMinute,
                endDayOffset: endDayOffset,
                weekdaysMask: weekdaysMask,
                timezoneMode: timezoneMode,
                timezoneId: timezoneId,
                invalidDatePolicy: invalidDatePolicy,
                occurrenceLimit: occurrenceLimit,
                inclusiveEndDate: inclusiveEndDate,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<ScheduleRevisions, ScheduleRevision>(table),
                  BaseReferences<
                    _$ZamaanDatabase,
                    ScheduleRevisions,
                    ScheduleRevision
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ScheduleRevisionsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      ScheduleRevisions,
      ScheduleRevision,
      $ScheduleRevisionsFilterComposer,
      $ScheduleRevisionsOrderingComposer,
      $ScheduleRevisionsAnnotationComposer,
      $ScheduleRevisionsCreateCompanionBuilder,
      $ScheduleRevisionsUpdateCompanionBuilder,
      (
        ScheduleRevision,
        BaseReferences<_$ZamaanDatabase, ScheduleRevisions, ScheduleRevision>,
      ),
      ScheduleRevision,
      PrefetchHooks Function()
    >;
typedef $ScheduleSegmentsCreateCompanionBuilder =
    ScheduleSegmentsCompanion Function({
      required String scheduleId,
      required int revision,
      required String ownerId,
      required int originRevision,
      Value<int?> replacesRevision,
      Value<String?> lowerSlot,
      Value<String?> upperSlot,
      required int active,
      Value<int> historical,
      Value<String?> historicalDeviceZone,
      Value<int> rowid,
    });
typedef $ScheduleSegmentsUpdateCompanionBuilder =
    ScheduleSegmentsCompanion Function({
      Value<String> scheduleId,
      Value<int> revision,
      Value<String> ownerId,
      Value<int> originRevision,
      Value<int?> replacesRevision,
      Value<String?> lowerSlot,
      Value<String?> upperSlot,
      Value<int> active,
      Value<int> historical,
      Value<String?> historicalDeviceZone,
      Value<int> rowid,
    });

class $ScheduleSegmentsFilterComposer
    extends Composer<_$ZamaanDatabase, ScheduleSegments> {
  $ScheduleSegmentsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get originRevision => $composableBuilder(
    column: $table.originRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get replacesRevision => $composableBuilder(
    column: $table.replacesRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lowerSlot => $composableBuilder(
    column: $table.lowerSlot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get upperSlot => $composableBuilder(
    column: $table.upperSlot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get active => $composableBuilder(
    column: $table.active,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get historical => $composableBuilder(
    column: $table.historical,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get historicalDeviceZone => $composableBuilder(
    column: $table.historicalDeviceZone,
    builder: (column) => ColumnFilters(column),
  );
}

class $ScheduleSegmentsOrderingComposer
    extends Composer<_$ZamaanDatabase, ScheduleSegments> {
  $ScheduleSegmentsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get originRevision => $composableBuilder(
    column: $table.originRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get replacesRevision => $composableBuilder(
    column: $table.replacesRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lowerSlot => $composableBuilder(
    column: $table.lowerSlot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get upperSlot => $composableBuilder(
    column: $table.upperSlot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get active => $composableBuilder(
    column: $table.active,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get historical => $composableBuilder(
    column: $table.historical,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get historicalDeviceZone => $composableBuilder(
    column: $table.historicalDeviceZone,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ScheduleSegmentsAnnotationComposer
    extends Composer<_$ZamaanDatabase, ScheduleSegments> {
  $ScheduleSegmentsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<int> get originRevision => $composableBuilder(
    column: $table.originRevision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get replacesRevision => $composableBuilder(
    column: $table.replacesRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lowerSlot =>
      $composableBuilder(column: $table.lowerSlot, builder: (column) => column);

  GeneratedColumn<String> get upperSlot =>
      $composableBuilder(column: $table.upperSlot, builder: (column) => column);

  GeneratedColumn<int> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get historical => $composableBuilder(
    column: $table.historical,
    builder: (column) => column,
  );

  GeneratedColumn<String> get historicalDeviceZone => $composableBuilder(
    column: $table.historicalDeviceZone,
    builder: (column) => column,
  );
}

class $ScheduleSegmentsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          ScheduleSegments,
          ScheduleSegment,
          $ScheduleSegmentsFilterComposer,
          $ScheduleSegmentsOrderingComposer,
          $ScheduleSegmentsAnnotationComposer,
          $ScheduleSegmentsCreateCompanionBuilder,
          $ScheduleSegmentsUpdateCompanionBuilder,
          (
            ScheduleSegment,
            BaseReferences<_$ZamaanDatabase, ScheduleSegments, ScheduleSegment>,
          ),
          ScheduleSegment,
          PrefetchHooks Function()
        > {
  $ScheduleSegmentsTableManager(_$ZamaanDatabase db, ScheduleSegments table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ScheduleSegmentsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ScheduleSegmentsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ScheduleSegmentsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> scheduleId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<int> originRevision = const Value.absent(),
                Value<int?> replacesRevision = const Value.absent(),
                Value<String?> lowerSlot = const Value.absent(),
                Value<String?> upperSlot = const Value.absent(),
                Value<int> active = const Value.absent(),
                Value<int> historical = const Value.absent(),
                Value<String?> historicalDeviceZone = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScheduleSegmentsCompanion(
                scheduleId: scheduleId,
                revision: revision,
                ownerId: ownerId,
                originRevision: originRevision,
                replacesRevision: replacesRevision,
                lowerSlot: lowerSlot,
                upperSlot: upperSlot,
                active: active,
                historical: historical,
                historicalDeviceZone: historicalDeviceZone,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String scheduleId,
                required int revision,
                required String ownerId,
                required int originRevision,
                Value<int?> replacesRevision = const Value.absent(),
                Value<String?> lowerSlot = const Value.absent(),
                Value<String?> upperSlot = const Value.absent(),
                required int active,
                Value<int> historical = const Value.absent(),
                Value<String?> historicalDeviceZone = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScheduleSegmentsCompanion.insert(
                scheduleId: scheduleId,
                revision: revision,
                ownerId: ownerId,
                originRevision: originRevision,
                replacesRevision: replacesRevision,
                lowerSlot: lowerSlot,
                upperSlot: upperSlot,
                active: active,
                historical: historical,
                historicalDeviceZone: historicalDeviceZone,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<ScheduleSegments, ScheduleSegment>(table),
                  BaseReferences<
                    _$ZamaanDatabase,
                    ScheduleSegments,
                    ScheduleSegment
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ScheduleSegmentsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      ScheduleSegments,
      ScheduleSegment,
      $ScheduleSegmentsFilterComposer,
      $ScheduleSegmentsOrderingComposer,
      $ScheduleSegmentsAnnotationComposer,
      $ScheduleSegmentsCreateCompanionBuilder,
      $ScheduleSegmentsUpdateCompanionBuilder,
      (
        ScheduleSegment,
        BaseReferences<_$ZamaanDatabase, ScheduleSegments, ScheduleSegment>,
      ),
      ScheduleSegment,
      PrefetchHooks Function()
    >;
typedef $ScheduledOccurrencesCreateCompanionBuilder =
    ScheduledOccurrencesCompanion Function({
      required String id,
      required String ownerId,
      required String scheduleId,
      required int scheduleRevision,
      required String nominalKey,
      Value<int?> originRevision,
      Value<String?> originalSlot,
      Value<String> shape,
      Value<int?> civilDay,
      Value<int?> startMs,
      Value<int?> endMs,
      Value<String?> resolvedTimezone,
      required String status,
      Value<int> retired,
      Value<int> retained,
      Value<int> restoredExceptionVersion,
      Value<int> rowid,
    });
typedef $ScheduledOccurrencesUpdateCompanionBuilder =
    ScheduledOccurrencesCompanion Function({
      Value<String> id,
      Value<String> ownerId,
      Value<String> scheduleId,
      Value<int> scheduleRevision,
      Value<String> nominalKey,
      Value<int?> originRevision,
      Value<String?> originalSlot,
      Value<String> shape,
      Value<int?> civilDay,
      Value<int?> startMs,
      Value<int?> endMs,
      Value<String?> resolvedTimezone,
      Value<String> status,
      Value<int> retired,
      Value<int> retained,
      Value<int> restoredExceptionVersion,
      Value<int> rowid,
    });

class $ScheduledOccurrencesFilterComposer
    extends Composer<_$ZamaanDatabase, ScheduledOccurrences> {
  $ScheduledOccurrencesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scheduleRevision => $composableBuilder(
    column: $table.scheduleRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nominalKey => $composableBuilder(
    column: $table.nominalKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get originRevision => $composableBuilder(
    column: $table.originRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get originalSlot => $composableBuilder(
    column: $table.originalSlot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shape => $composableBuilder(
    column: $table.shape,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get civilDay => $composableBuilder(
    column: $table.civilDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resolvedTimezone => $composableBuilder(
    column: $table.resolvedTimezone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retired => $composableBuilder(
    column: $table.retired,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retained => $composableBuilder(
    column: $table.retained,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get restoredExceptionVersion => $composableBuilder(
    column: $table.restoredExceptionVersion,
    builder: (column) => ColumnFilters(column),
  );
}

class $ScheduledOccurrencesOrderingComposer
    extends Composer<_$ZamaanDatabase, ScheduledOccurrences> {
  $ScheduledOccurrencesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scheduleRevision => $composableBuilder(
    column: $table.scheduleRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nominalKey => $composableBuilder(
    column: $table.nominalKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get originRevision => $composableBuilder(
    column: $table.originRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originalSlot => $composableBuilder(
    column: $table.originalSlot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shape => $composableBuilder(
    column: $table.shape,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get civilDay => $composableBuilder(
    column: $table.civilDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resolvedTimezone => $composableBuilder(
    column: $table.resolvedTimezone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retired => $composableBuilder(
    column: $table.retired,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retained => $composableBuilder(
    column: $table.retained,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get restoredExceptionVersion => $composableBuilder(
    column: $table.restoredExceptionVersion,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ScheduledOccurrencesAnnotationComposer
    extends Composer<_$ZamaanDatabase, ScheduledOccurrences> {
  $ScheduledOccurrencesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get scheduleRevision => $composableBuilder(
    column: $table.scheduleRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nominalKey => $composableBuilder(
    column: $table.nominalKey,
    builder: (column) => column,
  );

  GeneratedColumn<int> get originRevision => $composableBuilder(
    column: $table.originRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get originalSlot => $composableBuilder(
    column: $table.originalSlot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get shape =>
      $composableBuilder(column: $table.shape, builder: (column) => column);

  GeneratedColumn<int> get civilDay =>
      $composableBuilder(column: $table.civilDay, builder: (column) => column);

  GeneratedColumn<int> get startMs =>
      $composableBuilder(column: $table.startMs, builder: (column) => column);

  GeneratedColumn<int> get endMs =>
      $composableBuilder(column: $table.endMs, builder: (column) => column);

  GeneratedColumn<String> get resolvedTimezone => $composableBuilder(
    column: $table.resolvedTimezone,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get retired =>
      $composableBuilder(column: $table.retired, builder: (column) => column);

  GeneratedColumn<int> get retained =>
      $composableBuilder(column: $table.retained, builder: (column) => column);

  GeneratedColumn<int> get restoredExceptionVersion => $composableBuilder(
    column: $table.restoredExceptionVersion,
    builder: (column) => column,
  );
}

class $ScheduledOccurrencesTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          ScheduledOccurrences,
          ScheduledOccurrence,
          $ScheduledOccurrencesFilterComposer,
          $ScheduledOccurrencesOrderingComposer,
          $ScheduledOccurrencesAnnotationComposer,
          $ScheduledOccurrencesCreateCompanionBuilder,
          $ScheduledOccurrencesUpdateCompanionBuilder,
          (
            ScheduledOccurrence,
            BaseReferences<
              _$ZamaanDatabase,
              ScheduledOccurrences,
              ScheduledOccurrence
            >,
          ),
          ScheduledOccurrence,
          PrefetchHooks Function()
        > {
  $ScheduledOccurrencesTableManager(
    _$ZamaanDatabase db,
    ScheduledOccurrences table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ScheduledOccurrencesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ScheduledOccurrencesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ScheduledOccurrencesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> scheduleId = const Value.absent(),
                Value<int> scheduleRevision = const Value.absent(),
                Value<String> nominalKey = const Value.absent(),
                Value<int?> originRevision = const Value.absent(),
                Value<String?> originalSlot = const Value.absent(),
                Value<String> shape = const Value.absent(),
                Value<int?> civilDay = const Value.absent(),
                Value<int?> startMs = const Value.absent(),
                Value<int?> endMs = const Value.absent(),
                Value<String?> resolvedTimezone = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> retired = const Value.absent(),
                Value<int> retained = const Value.absent(),
                Value<int> restoredExceptionVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScheduledOccurrencesCompanion(
                id: id,
                ownerId: ownerId,
                scheduleId: scheduleId,
                scheduleRevision: scheduleRevision,
                nominalKey: nominalKey,
                originRevision: originRevision,
                originalSlot: originalSlot,
                shape: shape,
                civilDay: civilDay,
                startMs: startMs,
                endMs: endMs,
                resolvedTimezone: resolvedTimezone,
                status: status,
                retired: retired,
                retained: retained,
                restoredExceptionVersion: restoredExceptionVersion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String scheduleId,
                required int scheduleRevision,
                required String nominalKey,
                Value<int?> originRevision = const Value.absent(),
                Value<String?> originalSlot = const Value.absent(),
                Value<String> shape = const Value.absent(),
                Value<int?> civilDay = const Value.absent(),
                Value<int?> startMs = const Value.absent(),
                Value<int?> endMs = const Value.absent(),
                Value<String?> resolvedTimezone = const Value.absent(),
                required String status,
                Value<int> retired = const Value.absent(),
                Value<int> retained = const Value.absent(),
                Value<int> restoredExceptionVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScheduledOccurrencesCompanion.insert(
                id: id,
                ownerId: ownerId,
                scheduleId: scheduleId,
                scheduleRevision: scheduleRevision,
                nominalKey: nominalKey,
                originRevision: originRevision,
                originalSlot: originalSlot,
                shape: shape,
                civilDay: civilDay,
                startMs: startMs,
                endMs: endMs,
                resolvedTimezone: resolvedTimezone,
                status: status,
                retired: retired,
                retained: retained,
                restoredExceptionVersion: restoredExceptionVersion,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<ScheduledOccurrences, ScheduledOccurrence>(table),
                  BaseReferences<
                    _$ZamaanDatabase,
                    ScheduledOccurrences,
                    ScheduledOccurrence
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ScheduledOccurrencesProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      ScheduledOccurrences,
      ScheduledOccurrence,
      $ScheduledOccurrencesFilterComposer,
      $ScheduledOccurrencesOrderingComposer,
      $ScheduledOccurrencesAnnotationComposer,
      $ScheduledOccurrencesCreateCompanionBuilder,
      $ScheduledOccurrencesUpdateCompanionBuilder,
      (
        ScheduledOccurrence,
        BaseReferences<
          _$ZamaanDatabase,
          ScheduledOccurrences,
          ScheduledOccurrence
        >,
      ),
      ScheduledOccurrence,
      PrefetchHooks Function()
    >;
typedef $ScheduleExceptionsCreateCompanionBuilder =
    ScheduleExceptionsCompanion Function({
      required String scheduleId,
      required String nominalKey,
      required String ownerId,
      required int version,
      required String kind,
      Value<String?> replacementDate,
      Value<String?> replacementCalendar,
      Value<int?> minuteOfDay,
      Value<int?> endMinute,
      Value<int?> endDayOffset,
      Value<String?> timezoneMode,
      Value<String?> timezoneId,
      Value<int> rowid,
    });
typedef $ScheduleExceptionsUpdateCompanionBuilder =
    ScheduleExceptionsCompanion Function({
      Value<String> scheduleId,
      Value<String> nominalKey,
      Value<String> ownerId,
      Value<int> version,
      Value<String> kind,
      Value<String?> replacementDate,
      Value<String?> replacementCalendar,
      Value<int?> minuteOfDay,
      Value<int?> endMinute,
      Value<int?> endDayOffset,
      Value<String?> timezoneMode,
      Value<String?> timezoneId,
      Value<int> rowid,
    });

class $ScheduleExceptionsFilterComposer
    extends Composer<_$ZamaanDatabase, ScheduleExceptions> {
  $ScheduleExceptionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nominalKey => $composableBuilder(
    column: $table.nominalKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get replacementDate => $composableBuilder(
    column: $table.replacementDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get replacementCalendar => $composableBuilder(
    column: $table.replacementCalendar,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minuteOfDay => $composableBuilder(
    column: $table.minuteOfDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMinute => $composableBuilder(
    column: $table.endMinute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endDayOffset => $composableBuilder(
    column: $table.endDayOffset,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timezoneMode => $composableBuilder(
    column: $table.timezoneMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timezoneId => $composableBuilder(
    column: $table.timezoneId,
    builder: (column) => ColumnFilters(column),
  );
}

class $ScheduleExceptionsOrderingComposer
    extends Composer<_$ZamaanDatabase, ScheduleExceptions> {
  $ScheduleExceptionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nominalKey => $composableBuilder(
    column: $table.nominalKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get replacementDate => $composableBuilder(
    column: $table.replacementDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get replacementCalendar => $composableBuilder(
    column: $table.replacementCalendar,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minuteOfDay => $composableBuilder(
    column: $table.minuteOfDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMinute => $composableBuilder(
    column: $table.endMinute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endDayOffset => $composableBuilder(
    column: $table.endDayOffset,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timezoneMode => $composableBuilder(
    column: $table.timezoneMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timezoneId => $composableBuilder(
    column: $table.timezoneId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ScheduleExceptionsAnnotationComposer
    extends Composer<_$ZamaanDatabase, ScheduleExceptions> {
  $ScheduleExceptionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nominalKey => $composableBuilder(
    column: $table.nominalKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get replacementDate => $composableBuilder(
    column: $table.replacementDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get replacementCalendar => $composableBuilder(
    column: $table.replacementCalendar,
    builder: (column) => column,
  );

  GeneratedColumn<int> get minuteOfDay => $composableBuilder(
    column: $table.minuteOfDay,
    builder: (column) => column,
  );

  GeneratedColumn<int> get endMinute =>
      $composableBuilder(column: $table.endMinute, builder: (column) => column);

  GeneratedColumn<int> get endDayOffset => $composableBuilder(
    column: $table.endDayOffset,
    builder: (column) => column,
  );

  GeneratedColumn<String> get timezoneMode => $composableBuilder(
    column: $table.timezoneMode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get timezoneId => $composableBuilder(
    column: $table.timezoneId,
    builder: (column) => column,
  );
}

class $ScheduleExceptionsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          ScheduleExceptions,
          ScheduleException,
          $ScheduleExceptionsFilterComposer,
          $ScheduleExceptionsOrderingComposer,
          $ScheduleExceptionsAnnotationComposer,
          $ScheduleExceptionsCreateCompanionBuilder,
          $ScheduleExceptionsUpdateCompanionBuilder,
          (
            ScheduleException,
            BaseReferences<
              _$ZamaanDatabase,
              ScheduleExceptions,
              ScheduleException
            >,
          ),
          ScheduleException,
          PrefetchHooks Function()
        > {
  $ScheduleExceptionsTableManager(_$ZamaanDatabase db, ScheduleExceptions table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ScheduleExceptionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ScheduleExceptionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ScheduleExceptionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> scheduleId = const Value.absent(),
                Value<String> nominalKey = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> replacementDate = const Value.absent(),
                Value<String?> replacementCalendar = const Value.absent(),
                Value<int?> minuteOfDay = const Value.absent(),
                Value<int?> endMinute = const Value.absent(),
                Value<int?> endDayOffset = const Value.absent(),
                Value<String?> timezoneMode = const Value.absent(),
                Value<String?> timezoneId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScheduleExceptionsCompanion(
                scheduleId: scheduleId,
                nominalKey: nominalKey,
                ownerId: ownerId,
                version: version,
                kind: kind,
                replacementDate: replacementDate,
                replacementCalendar: replacementCalendar,
                minuteOfDay: minuteOfDay,
                endMinute: endMinute,
                endDayOffset: endDayOffset,
                timezoneMode: timezoneMode,
                timezoneId: timezoneId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String scheduleId,
                required String nominalKey,
                required String ownerId,
                required int version,
                required String kind,
                Value<String?> replacementDate = const Value.absent(),
                Value<String?> replacementCalendar = const Value.absent(),
                Value<int?> minuteOfDay = const Value.absent(),
                Value<int?> endMinute = const Value.absent(),
                Value<int?> endDayOffset = const Value.absent(),
                Value<String?> timezoneMode = const Value.absent(),
                Value<String?> timezoneId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScheduleExceptionsCompanion.insert(
                scheduleId: scheduleId,
                nominalKey: nominalKey,
                ownerId: ownerId,
                version: version,
                kind: kind,
                replacementDate: replacementDate,
                replacementCalendar: replacementCalendar,
                minuteOfDay: minuteOfDay,
                endMinute: endMinute,
                endDayOffset: endDayOffset,
                timezoneMode: timezoneMode,
                timezoneId: timezoneId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<ScheduleExceptions, ScheduleException>(table),
                  BaseReferences<
                    _$ZamaanDatabase,
                    ScheduleExceptions,
                    ScheduleException
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ScheduleExceptionsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      ScheduleExceptions,
      ScheduleException,
      $ScheduleExceptionsFilterComposer,
      $ScheduleExceptionsOrderingComposer,
      $ScheduleExceptionsAnnotationComposer,
      $ScheduleExceptionsCreateCompanionBuilder,
      $ScheduleExceptionsUpdateCompanionBuilder,
      (
        ScheduleException,
        BaseReferences<_$ZamaanDatabase, ScheduleExceptions, ScheduleException>,
      ),
      ScheduleException,
      PrefetchHooks Function()
    >;
typedef $TimeSessionsCreateCompanionBuilder = TimeSessionsCompanion Function({
  required String id,
  required String ownerId,
  Value<String?> taskId,
  Value<String?> subtaskId,
  Value<String?> occurrenceId,
  required String state,
  required String source,
  required int createdAtMs,
  Value<int> rowid,
});
typedef $TimeSessionsUpdateCompanionBuilder = TimeSessionsCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String?> taskId,
  Value<String?> subtaskId,
  Value<String?> occurrenceId,
  Value<String> state,
  Value<String> source,
  Value<int> createdAtMs,
  Value<int> rowid,
});

final class $TimeSessionsReferences
    extends BaseReferences<_$ZamaanDatabase, TimeSessions, TimeSession> {
  $TimeSessionsReferences(super.$_db, super.$_table, super.$_typedResult);

  static LocalProfiles _ownerIdTable(_$ZamaanDatabase db) => db.localProfiles
      .createAlias('time_sessions__owner_id__local_profiles__id');

  $LocalProfilesProcessedTableManager get ownerId {
    final $_column = $_itemColumn<String>('owner_id')!;

    final manager = $LocalProfilesTableManager(
      $_db,
      $_db.localProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ownerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $TimeSessionsFilterComposer
    extends Composer<_$ZamaanDatabase, TimeSessions> {
  $TimeSessionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subtaskId => $composableBuilder(
    column: $table.subtaskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  $LocalProfilesFilterComposer get ownerId {
    final $LocalProfilesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesFilterComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TimeSessionsOrderingComposer
    extends Composer<_$ZamaanDatabase, TimeSessions> {
  $TimeSessionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subtaskId => $composableBuilder(
    column: $table.subtaskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalProfilesOrderingComposer get ownerId {
    final $LocalProfilesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesOrderingComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TimeSessionsAnnotationComposer
    extends Composer<_$ZamaanDatabase, TimeSessions> {
  $TimeSessionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<String> get subtaskId =>
      $composableBuilder(column: $table.subtaskId, builder: (column) => column);

  GeneratedColumn<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  $LocalProfilesAnnotationComposer get ownerId {
    final $LocalProfilesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesAnnotationComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TimeSessionsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          TimeSessions,
          TimeSession,
          $TimeSessionsFilterComposer,
          $TimeSessionsOrderingComposer,
          $TimeSessionsAnnotationComposer,
          $TimeSessionsCreateCompanionBuilder,
          $TimeSessionsUpdateCompanionBuilder,
          (TimeSession, $TimeSessionsReferences),
          TimeSession,
          PrefetchHooks Function({bool ownerId})
        > {
  $TimeSessionsTableManager(_$ZamaanDatabase db, TimeSessions table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $TimeSessionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $TimeSessionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $TimeSessionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String?> taskId = const Value.absent(),
                Value<String?> subtaskId = const Value.absent(),
                Value<String?> occurrenceId = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TimeSessionsCompanion(
                id: id,
                ownerId: ownerId,
                taskId: taskId,
                subtaskId: subtaskId,
                occurrenceId: occurrenceId,
                state: state,
                source: source,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                Value<String?> taskId = const Value.absent(),
                Value<String?> subtaskId = const Value.absent(),
                Value<String?> occurrenceId = const Value.absent(),
                required String state,
                required String source,
                required int createdAtMs,
                Value<int> rowid = const Value.absent(),
              }) => TimeSessionsCompanion.insert(
                id: id,
                ownerId: ownerId,
                taskId: taskId,
                subtaskId: subtaskId,
                occurrenceId: occurrenceId,
                state: state,
                source: source,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<TimeSessions, TimeSession>(table),
                  $TimeSessionsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({ownerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (ownerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ownerId,
                        referencedTable: $TimeSessionsReferences._ownerIdTable(
                          db,
                        ),
                        referencedColumn: $TimeSessionsReferences
                            ._ownerIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $TimeSessionsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      TimeSessions,
      TimeSession,
      $TimeSessionsFilterComposer,
      $TimeSessionsOrderingComposer,
      $TimeSessionsAnnotationComposer,
      $TimeSessionsCreateCompanionBuilder,
      $TimeSessionsUpdateCompanionBuilder,
      (TimeSession, $TimeSessionsReferences),
      TimeSession,
      PrefetchHooks Function({bool ownerId})
    >;
typedef $TimeSegmentsCreateCompanionBuilder = TimeSegmentsCompanion Function({
  required String id,
  required String ownerId,
  required String sessionId,
  required int startedAtMs,
  Value<int?> endedAtMs,
  Value<int> rowid,
});
typedef $TimeSegmentsUpdateCompanionBuilder = TimeSegmentsCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String> sessionId,
  Value<int> startedAtMs,
  Value<int?> endedAtMs,
  Value<int> rowid,
});

final class $TimeSegmentsReferences
    extends BaseReferences<_$ZamaanDatabase, TimeSegments, TimeSegment> {
  $TimeSegmentsReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<TimeCorrections, List<TimeCorrection>>
  _timeCorrectionsRefsTable(_$ZamaanDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.timeCorrections,
        aliasName: 'time_segments__id__time_corrections__segment_id',
      );

  $TimeCorrectionsProcessedTableManager get timeCorrectionsRefs {
    final manager = $TimeCorrectionsTableManager(
      $_db,
      $_db.timeCorrections,
    ).filter((f) => f.segmentId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _timeCorrectionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<TimerClockEvents, List<TimerClockEvent>>
  _timerClockEventsRefsTable(_$ZamaanDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.timerClockEvents,
        aliasName: 'time_segments__id__timer_clock_events__segment_id',
      );

  $TimerClockEventsProcessedTableManager get timerClockEventsRefs {
    final manager = $TimerClockEventsTableManager(
      $_db,
      $_db.timerClockEvents,
    ).filter((f) => f.segmentId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _timerClockEventsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    TimeOrganizationAttributions,
    List<TimeOrganizationAttribution>
  >
  _timeOrganizationAttributionsRefsTable(_$ZamaanDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.timeOrganizationAttributions,
        aliasName:
            'time_segments__id__time_organization_attributions__segment_id',
      );

  $TimeOrganizationAttributionsProcessedTableManager
  get timeOrganizationAttributionsRefs {
    final manager = $TimeOrganizationAttributionsTableManager(
      $_db,
      $_db.timeOrganizationAttributions,
    ).filter((f) => f.segmentId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _timeOrganizationAttributionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $TimeSegmentsFilterComposer
    extends Composer<_$ZamaanDatabase, TimeSegments> {
  $TimeSegmentsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endedAtMs => $composableBuilder(
    column: $table.endedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> timeCorrectionsRefs(
    Expression<bool> Function($TimeCorrectionsFilterComposer f) f,
  ) {
    final $TimeCorrectionsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.timeCorrections,
      getReferencedColumn: (t) => t.segmentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TimeCorrectionsFilterComposer(
            $db: $db,
            $table: $db.timeCorrections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> timerClockEventsRefs(
    Expression<bool> Function($TimerClockEventsFilterComposer f) f,
  ) {
    final $TimerClockEventsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.timerClockEvents,
      getReferencedColumn: (t) => t.segmentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TimerClockEventsFilterComposer(
            $db: $db,
            $table: $db.timerClockEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> timeOrganizationAttributionsRefs(
    Expression<bool> Function($TimeOrganizationAttributionsFilterComposer f) f,
  ) {
    final $TimeOrganizationAttributionsFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.timeOrganizationAttributions,
          getReferencedColumn: (t) => t.segmentId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $TimeOrganizationAttributionsFilterComposer(
                $db: $db,
                $table: $db.timeOrganizationAttributions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $TimeSegmentsOrderingComposer
    extends Composer<_$ZamaanDatabase, TimeSegments> {
  $TimeSegmentsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endedAtMs => $composableBuilder(
    column: $table.endedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $TimeSegmentsAnnotationComposer
    extends Composer<_$ZamaanDatabase, TimeSegments> {
  $TimeSegmentsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get endedAtMs =>
      $composableBuilder(column: $table.endedAtMs, builder: (column) => column);

  Expression<T> timeCorrectionsRefs<T extends Object>(
    Expression<T> Function($TimeCorrectionsAnnotationComposer a) f,
  ) {
    final $TimeCorrectionsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.timeCorrections,
      getReferencedColumn: (t) => t.segmentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TimeCorrectionsAnnotationComposer(
            $db: $db,
            $table: $db.timeCorrections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> timerClockEventsRefs<T extends Object>(
    Expression<T> Function($TimerClockEventsAnnotationComposer a) f,
  ) {
    final $TimerClockEventsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.timerClockEvents,
      getReferencedColumn: (t) => t.segmentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TimerClockEventsAnnotationComposer(
            $db: $db,
            $table: $db.timerClockEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> timeOrganizationAttributionsRefs<T extends Object>(
    Expression<T> Function($TimeOrganizationAttributionsAnnotationComposer a) f,
  ) {
    final $TimeOrganizationAttributionsAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.timeOrganizationAttributions,
          getReferencedColumn: (t) => t.segmentId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $TimeOrganizationAttributionsAnnotationComposer(
                $db: $db,
                $table: $db.timeOrganizationAttributions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $TimeSegmentsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          TimeSegments,
          TimeSegment,
          $TimeSegmentsFilterComposer,
          $TimeSegmentsOrderingComposer,
          $TimeSegmentsAnnotationComposer,
          $TimeSegmentsCreateCompanionBuilder,
          $TimeSegmentsUpdateCompanionBuilder,
          (TimeSegment, $TimeSegmentsReferences),
          TimeSegment,
          PrefetchHooks Function({
            bool timeCorrectionsRefs,
            bool timerClockEventsRefs,
            bool timeOrganizationAttributionsRefs,
          })
        > {
  $TimeSegmentsTableManager(_$ZamaanDatabase db, TimeSegments table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $TimeSegmentsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $TimeSegmentsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $TimeSegmentsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<int> startedAtMs = const Value.absent(),
                Value<int?> endedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TimeSegmentsCompanion(
                id: id,
                ownerId: ownerId,
                sessionId: sessionId,
                startedAtMs: startedAtMs,
                endedAtMs: endedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String sessionId,
                required int startedAtMs,
                Value<int?> endedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TimeSegmentsCompanion.insert(
                id: id,
                ownerId: ownerId,
                sessionId: sessionId,
                startedAtMs: startedAtMs,
                endedAtMs: endedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<TimeSegments, TimeSegment>(table),
                  $TimeSegmentsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                timeCorrectionsRefs = false,
                timerClockEventsRefs = false,
                timeOrganizationAttributionsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (timeCorrectionsRefs) db.timeCorrections,
                    if (timerClockEventsRefs) db.timerClockEvents,
                    if (timeOrganizationAttributionsRefs)
                      db.timeOrganizationAttributions,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (timeCorrectionsRefs)
                        await $_getPrefetchedDataByColumns<
                          TimeSegment,
                          TimeSegments,
                          TimeCorrection,
                          TimeCorrections
                        >(
                          currentTable: table,
                          referencedTable: $TimeSegmentsReferences
                              ._timeCorrectionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $TimeSegmentsReferences(
                                db,
                                table,
                                p0,
                              ).timeCorrectionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'segment_id',
                          typedResults: items,
                        ),
                      if (timerClockEventsRefs)
                        await $_getPrefetchedDataByColumns<
                          TimeSegment,
                          TimeSegments,
                          TimerClockEvent,
                          TimerClockEvents
                        >(
                          currentTable: table,
                          referencedTable: $TimeSegmentsReferences
                              ._timerClockEventsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $TimeSegmentsReferences(
                                db,
                                table,
                                p0,
                              ).timerClockEventsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'segment_id',
                          typedResults: items,
                        ),
                      if (timeOrganizationAttributionsRefs)
                        await $_getPrefetchedDataByColumns<
                          TimeSegment,
                          TimeSegments,
                          TimeOrganizationAttribution,
                          TimeOrganizationAttributions
                        >(
                          currentTable: table,
                          referencedTable: $TimeSegmentsReferences
                              ._timeOrganizationAttributionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $TimeSegmentsReferences(
                                db,
                                table,
                                p0,
                              ).timeOrganizationAttributionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'segment_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $TimeSegmentsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      TimeSegments,
      TimeSegment,
      $TimeSegmentsFilterComposer,
      $TimeSegmentsOrderingComposer,
      $TimeSegmentsAnnotationComposer,
      $TimeSegmentsCreateCompanionBuilder,
      $TimeSegmentsUpdateCompanionBuilder,
      (TimeSegment, $TimeSegmentsReferences),
      TimeSegment,
      PrefetchHooks Function({
        bool timeCorrectionsRefs,
        bool timerClockEventsRefs,
        bool timeOrganizationAttributionsRefs,
      })
    >;
typedef $TimeCorrectionsCreateCompanionBuilder =
    TimeCorrectionsCompanion Function({
      required String segmentId,
      required int revision,
      required int startedAtMs,
      required int endedAtMs,
      required String reason,
      required int createdAtMs,
      Value<int> rowid,
    });
typedef $TimeCorrectionsUpdateCompanionBuilder =
    TimeCorrectionsCompanion Function({
      Value<String> segmentId,
      Value<int> revision,
      Value<int> startedAtMs,
      Value<int> endedAtMs,
      Value<String> reason,
      Value<int> createdAtMs,
      Value<int> rowid,
    });

final class $TimeCorrectionsReferences
    extends BaseReferences<_$ZamaanDatabase, TimeCorrections, TimeCorrection> {
  $TimeCorrectionsReferences(super.$_db, super.$_table, super.$_typedResult);

  static TimeSegments _segmentIdTable(_$ZamaanDatabase db) => db.timeSegments
      .createAlias('time_corrections__segment_id__time_segments__id');

  $TimeSegmentsProcessedTableManager get segmentId {
    final $_column = $_itemColumn<String>('segment_id')!;

    final manager = $TimeSegmentsTableManager(
      $_db,
      $_db.timeSegments,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_segmentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $TimeCorrectionsFilterComposer
    extends Composer<_$ZamaanDatabase, TimeCorrections> {
  $TimeCorrectionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endedAtMs => $composableBuilder(
    column: $table.endedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  $TimeSegmentsFilterComposer get segmentId {
    final $TimeSegmentsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.segmentId,
      referencedTable: $db.timeSegments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TimeSegmentsFilterComposer(
            $db: $db,
            $table: $db.timeSegments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TimeCorrectionsOrderingComposer
    extends Composer<_$ZamaanDatabase, TimeCorrections> {
  $TimeCorrectionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endedAtMs => $composableBuilder(
    column: $table.endedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  $TimeSegmentsOrderingComposer get segmentId {
    final $TimeSegmentsOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.segmentId,
      referencedTable: $db.timeSegments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TimeSegmentsOrderingComposer(
            $db: $db,
            $table: $db.timeSegments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TimeCorrectionsAnnotationComposer
    extends Composer<_$ZamaanDatabase, TimeCorrections> {
  $TimeCorrectionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get endedAtMs =>
      $composableBuilder(column: $table.endedAtMs, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  $TimeSegmentsAnnotationComposer get segmentId {
    final $TimeSegmentsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.segmentId,
      referencedTable: $db.timeSegments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TimeSegmentsAnnotationComposer(
            $db: $db,
            $table: $db.timeSegments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TimeCorrectionsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          TimeCorrections,
          TimeCorrection,
          $TimeCorrectionsFilterComposer,
          $TimeCorrectionsOrderingComposer,
          $TimeCorrectionsAnnotationComposer,
          $TimeCorrectionsCreateCompanionBuilder,
          $TimeCorrectionsUpdateCompanionBuilder,
          (TimeCorrection, $TimeCorrectionsReferences),
          TimeCorrection,
          PrefetchHooks Function({bool segmentId})
        > {
  $TimeCorrectionsTableManager(_$ZamaanDatabase db, TimeCorrections table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $TimeCorrectionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $TimeCorrectionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $TimeCorrectionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> segmentId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int> startedAtMs = const Value.absent(),
                Value<int> endedAtMs = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TimeCorrectionsCompanion(
                segmentId: segmentId,
                revision: revision,
                startedAtMs: startedAtMs,
                endedAtMs: endedAtMs,
                reason: reason,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String segmentId,
                required int revision,
                required int startedAtMs,
                required int endedAtMs,
                required String reason,
                required int createdAtMs,
                Value<int> rowid = const Value.absent(),
              }) => TimeCorrectionsCompanion.insert(
                segmentId: segmentId,
                revision: revision,
                startedAtMs: startedAtMs,
                endedAtMs: endedAtMs,
                reason: reason,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<TimeCorrections, TimeCorrection>(table),
                  $TimeCorrectionsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({segmentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (segmentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.segmentId,
                        referencedTable: $TimeCorrectionsReferences
                            ._segmentIdTable(db),
                        referencedColumn: $TimeCorrectionsReferences
                            ._segmentIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $TimeCorrectionsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      TimeCorrections,
      TimeCorrection,
      $TimeCorrectionsFilterComposer,
      $TimeCorrectionsOrderingComposer,
      $TimeCorrectionsAnnotationComposer,
      $TimeCorrectionsCreateCompanionBuilder,
      $TimeCorrectionsUpdateCompanionBuilder,
      (TimeCorrection, $TimeCorrectionsReferences),
      TimeCorrection,
      PrefetchHooks Function({bool segmentId})
    >;
typedef $GoalProgressCreateCompanionBuilder = GoalProgressCompanion Function({
  required String id,
  required String ownerId,
  required String goalId,
  required int goalRevision,
  Value<String?> occurrenceId,
  required int deltaValue,
  Value<String?> correctionOf,
  required int recordedAtMs,
  Value<int> rowid,
});
typedef $GoalProgressUpdateCompanionBuilder = GoalProgressCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String> goalId,
  Value<int> goalRevision,
  Value<String?> occurrenceId,
  Value<int> deltaValue,
  Value<String?> correctionOf,
  Value<int> recordedAtMs,
  Value<int> rowid,
});

final class $GoalProgressReferences
    extends BaseReferences<_$ZamaanDatabase, GoalProgress, GoalProgressData> {
  $GoalProgressReferences(super.$_db, super.$_table, super.$_typedResult);

  static GoalProgress _correctionOfTable(_$ZamaanDatabase db) => db.goalProgress
      .createAlias('goal_progress__correction_of__goal_progress__id');

  $GoalProgressProcessedTableManager? get correctionOf {
    final $_column = $_itemColumn<String>('correction_of');
    if ($_column == null) return null;
    final manager = $GoalProgressTableManager(
      $_db,
      $_db.goalProgress,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_correctionOfTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $GoalProgressFilterComposer
    extends Composer<_$ZamaanDatabase, GoalProgress> {
  $GoalProgressFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get goalId => $composableBuilder(
    column: $table.goalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get goalRevision => $composableBuilder(
    column: $table.goalRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deltaValue => $composableBuilder(
    column: $table.deltaValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedAtMs => $composableBuilder(
    column: $table.recordedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  $GoalProgressFilterComposer get correctionOf {
    final $GoalProgressFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.correctionOf,
      referencedTable: $db.goalProgress,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $GoalProgressFilterComposer(
            $db: $db,
            $table: $db.goalProgress,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $GoalProgressOrderingComposer
    extends Composer<_$ZamaanDatabase, GoalProgress> {
  $GoalProgressOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get goalId => $composableBuilder(
    column: $table.goalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get goalRevision => $composableBuilder(
    column: $table.goalRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deltaValue => $composableBuilder(
    column: $table.deltaValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedAtMs => $composableBuilder(
    column: $table.recordedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  $GoalProgressOrderingComposer get correctionOf {
    final $GoalProgressOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.correctionOf,
      referencedTable: $db.goalProgress,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $GoalProgressOrderingComposer(
            $db: $db,
            $table: $db.goalProgress,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $GoalProgressAnnotationComposer
    extends Composer<_$ZamaanDatabase, GoalProgress> {
  $GoalProgressAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get goalId =>
      $composableBuilder(column: $table.goalId, builder: (column) => column);

  GeneratedColumn<int> get goalRevision => $composableBuilder(
    column: $table.goalRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get deltaValue => $composableBuilder(
    column: $table.deltaValue,
    builder: (column) => column,
  );

  GeneratedColumn<int> get recordedAtMs => $composableBuilder(
    column: $table.recordedAtMs,
    builder: (column) => column,
  );

  $GoalProgressAnnotationComposer get correctionOf {
    final $GoalProgressAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.correctionOf,
      referencedTable: $db.goalProgress,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $GoalProgressAnnotationComposer(
            $db: $db,
            $table: $db.goalProgress,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $GoalProgressTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          GoalProgress,
          GoalProgressData,
          $GoalProgressFilterComposer,
          $GoalProgressOrderingComposer,
          $GoalProgressAnnotationComposer,
          $GoalProgressCreateCompanionBuilder,
          $GoalProgressUpdateCompanionBuilder,
          (GoalProgressData, $GoalProgressReferences),
          GoalProgressData,
          PrefetchHooks Function({bool correctionOf})
        > {
  $GoalProgressTableManager(_$ZamaanDatabase db, GoalProgress table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $GoalProgressFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $GoalProgressOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $GoalProgressAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> goalId = const Value.absent(),
                Value<int> goalRevision = const Value.absent(),
                Value<String?> occurrenceId = const Value.absent(),
                Value<int> deltaValue = const Value.absent(),
                Value<String?> correctionOf = const Value.absent(),
                Value<int> recordedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GoalProgressCompanion(
                id: id,
                ownerId: ownerId,
                goalId: goalId,
                goalRevision: goalRevision,
                occurrenceId: occurrenceId,
                deltaValue: deltaValue,
                correctionOf: correctionOf,
                recordedAtMs: recordedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String goalId,
                required int goalRevision,
                Value<String?> occurrenceId = const Value.absent(),
                required int deltaValue,
                Value<String?> correctionOf = const Value.absent(),
                required int recordedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => GoalProgressCompanion.insert(
                id: id,
                ownerId: ownerId,
                goalId: goalId,
                goalRevision: goalRevision,
                occurrenceId: occurrenceId,
                deltaValue: deltaValue,
                correctionOf: correctionOf,
                recordedAtMs: recordedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<GoalProgress, GoalProgressData>(table),
                  $GoalProgressReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({correctionOf = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (correctionOf) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.correctionOf,
                        referencedTable: $GoalProgressReferences
                            ._correctionOfTable(db),
                        referencedColumn: $GoalProgressReferences
                            ._correctionOfTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $GoalProgressProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      GoalProgress,
      GoalProgressData,
      $GoalProgressFilterComposer,
      $GoalProgressOrderingComposer,
      $GoalProgressAnnotationComposer,
      $GoalProgressCreateCompanionBuilder,
      $GoalProgressUpdateCompanionBuilder,
      (GoalProgressData, $GoalProgressReferences),
      GoalProgressData,
      PrefetchHooks Function({bool correctionOf})
    >;
typedef $OccurrenceGoalBindingsCreateCompanionBuilder =
    OccurrenceGoalBindingsCompanion Function({
      required String ownerId,
      required String goalId,
      required String occurrenceId,
      required int goalRevision,
      required int boundAtMs,
      required String bindingSource,
      Value<int> rowid,
    });
typedef $OccurrenceGoalBindingsUpdateCompanionBuilder =
    OccurrenceGoalBindingsCompanion Function({
      Value<String> ownerId,
      Value<String> goalId,
      Value<String> occurrenceId,
      Value<int> goalRevision,
      Value<int> boundAtMs,
      Value<String> bindingSource,
      Value<int> rowid,
    });

class $OccurrenceGoalBindingsFilterComposer
    extends Composer<_$ZamaanDatabase, OccurrenceGoalBindings> {
  $OccurrenceGoalBindingsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get goalId => $composableBuilder(
    column: $table.goalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get goalRevision => $composableBuilder(
    column: $table.goalRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get boundAtMs => $composableBuilder(
    column: $table.boundAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bindingSource => $composableBuilder(
    column: $table.bindingSource,
    builder: (column) => ColumnFilters(column),
  );
}

class $OccurrenceGoalBindingsOrderingComposer
    extends Composer<_$ZamaanDatabase, OccurrenceGoalBindings> {
  $OccurrenceGoalBindingsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get goalId => $composableBuilder(
    column: $table.goalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get goalRevision => $composableBuilder(
    column: $table.goalRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get boundAtMs => $composableBuilder(
    column: $table.boundAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bindingSource => $composableBuilder(
    column: $table.bindingSource,
    builder: (column) => ColumnOrderings(column),
  );
}

class $OccurrenceGoalBindingsAnnotationComposer
    extends Composer<_$ZamaanDatabase, OccurrenceGoalBindings> {
  $OccurrenceGoalBindingsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get goalId =>
      $composableBuilder(column: $table.goalId, builder: (column) => column);

  GeneratedColumn<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get goalRevision => $composableBuilder(
    column: $table.goalRevision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get boundAtMs =>
      $composableBuilder(column: $table.boundAtMs, builder: (column) => column);

  GeneratedColumn<String> get bindingSource => $composableBuilder(
    column: $table.bindingSource,
    builder: (column) => column,
  );
}

class $OccurrenceGoalBindingsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          OccurrenceGoalBindings,
          OccurrenceGoalBinding,
          $OccurrenceGoalBindingsFilterComposer,
          $OccurrenceGoalBindingsOrderingComposer,
          $OccurrenceGoalBindingsAnnotationComposer,
          $OccurrenceGoalBindingsCreateCompanionBuilder,
          $OccurrenceGoalBindingsUpdateCompanionBuilder,
          (
            OccurrenceGoalBinding,
            BaseReferences<
              _$ZamaanDatabase,
              OccurrenceGoalBindings,
              OccurrenceGoalBinding
            >,
          ),
          OccurrenceGoalBinding,
          PrefetchHooks Function()
        > {
  $OccurrenceGoalBindingsTableManager(
    _$ZamaanDatabase db,
    OccurrenceGoalBindings table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $OccurrenceGoalBindingsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $OccurrenceGoalBindingsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $OccurrenceGoalBindingsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ownerId = const Value.absent(),
                Value<String> goalId = const Value.absent(),
                Value<String> occurrenceId = const Value.absent(),
                Value<int> goalRevision = const Value.absent(),
                Value<int> boundAtMs = const Value.absent(),
                Value<String> bindingSource = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OccurrenceGoalBindingsCompanion(
                ownerId: ownerId,
                goalId: goalId,
                occurrenceId: occurrenceId,
                goalRevision: goalRevision,
                boundAtMs: boundAtMs,
                bindingSource: bindingSource,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerId,
                required String goalId,
                required String occurrenceId,
                required int goalRevision,
                required int boundAtMs,
                required String bindingSource,
                Value<int> rowid = const Value.absent(),
              }) => OccurrenceGoalBindingsCompanion.insert(
                ownerId: ownerId,
                goalId: goalId,
                occurrenceId: occurrenceId,
                goalRevision: goalRevision,
                boundAtMs: boundAtMs,
                bindingSource: bindingSource,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<OccurrenceGoalBindings, OccurrenceGoalBinding>(
                    table,
                  ),
                  BaseReferences<
                    _$ZamaanDatabase,
                    OccurrenceGoalBindings,
                    OccurrenceGoalBinding
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $OccurrenceGoalBindingsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      OccurrenceGoalBindings,
      OccurrenceGoalBinding,
      $OccurrenceGoalBindingsFilterComposer,
      $OccurrenceGoalBindingsOrderingComposer,
      $OccurrenceGoalBindingsAnnotationComposer,
      $OccurrenceGoalBindingsCreateCompanionBuilder,
      $OccurrenceGoalBindingsUpdateCompanionBuilder,
      (
        OccurrenceGoalBinding,
        BaseReferences<
          _$ZamaanDatabase,
          OccurrenceGoalBindings,
          OccurrenceGoalBinding
        >,
      ),
      OccurrenceGoalBinding,
      PrefetchHooks Function()
    >;
typedef $ReminderScheduleSettingsCreateCompanionBuilder =
    ReminderScheduleSettingsCompanion Function({
      required String scheduleId,
      required String ownerId,
      required String configuration,
      Value<int> rowid,
    });
typedef $ReminderScheduleSettingsUpdateCompanionBuilder =
    ReminderScheduleSettingsCompanion Function({
      Value<String> scheduleId,
      Value<String> ownerId,
      Value<String> configuration,
      Value<int> rowid,
    });

class $ReminderScheduleSettingsFilterComposer
    extends Composer<_$ZamaanDatabase, ReminderScheduleSettings> {
  $ReminderScheduleSettingsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get configuration => $composableBuilder(
    column: $table.configuration,
    builder: (column) => ColumnFilters(column),
  );
}

class $ReminderScheduleSettingsOrderingComposer
    extends Composer<_$ZamaanDatabase, ReminderScheduleSettings> {
  $ReminderScheduleSettingsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get configuration => $composableBuilder(
    column: $table.configuration,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ReminderScheduleSettingsAnnotationComposer
    extends Composer<_$ZamaanDatabase, ReminderScheduleSettings> {
  $ReminderScheduleSettingsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get configuration => $composableBuilder(
    column: $table.configuration,
    builder: (column) => column,
  );
}

class $ReminderScheduleSettingsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          ReminderScheduleSettings,
          ReminderScheduleSetting,
          $ReminderScheduleSettingsFilterComposer,
          $ReminderScheduleSettingsOrderingComposer,
          $ReminderScheduleSettingsAnnotationComposer,
          $ReminderScheduleSettingsCreateCompanionBuilder,
          $ReminderScheduleSettingsUpdateCompanionBuilder,
          (
            ReminderScheduleSetting,
            BaseReferences<
              _$ZamaanDatabase,
              ReminderScheduleSettings,
              ReminderScheduleSetting
            >,
          ),
          ReminderScheduleSetting,
          PrefetchHooks Function()
        > {
  $ReminderScheduleSettingsTableManager(
    _$ZamaanDatabase db,
    ReminderScheduleSettings table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ReminderScheduleSettingsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ReminderScheduleSettingsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ReminderScheduleSettingsAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> scheduleId = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> configuration = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReminderScheduleSettingsCompanion(
                scheduleId: scheduleId,
                ownerId: ownerId,
                configuration: configuration,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String scheduleId,
                required String ownerId,
                required String configuration,
                Value<int> rowid = const Value.absent(),
              }) => ReminderScheduleSettingsCompanion.insert(
                scheduleId: scheduleId,
                ownerId: ownerId,
                configuration: configuration,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    ReminderScheduleSettings,
                    ReminderScheduleSetting
                  >(table),
                  BaseReferences<
                    _$ZamaanDatabase,
                    ReminderScheduleSettings,
                    ReminderScheduleSetting
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ReminderScheduleSettingsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      ReminderScheduleSettings,
      ReminderScheduleSetting,
      $ReminderScheduleSettingsFilterComposer,
      $ReminderScheduleSettingsOrderingComposer,
      $ReminderScheduleSettingsAnnotationComposer,
      $ReminderScheduleSettingsCreateCompanionBuilder,
      $ReminderScheduleSettingsUpdateCompanionBuilder,
      (
        ReminderScheduleSetting,
        BaseReferences<
          _$ZamaanDatabase,
          ReminderScheduleSettings,
          ReminderScheduleSetting
        >,
      ),
      ReminderScheduleSetting,
      PrefetchHooks Function()
    >;
typedef $ReminderOccurrenceSettingsCreateCompanionBuilder =
    ReminderOccurrenceSettingsCompanion Function({
      required String occurrenceId,
      required String ownerId,
      required String mode,
      required String configuration,
      Value<int> rowid,
    });
typedef $ReminderOccurrenceSettingsUpdateCompanionBuilder =
    ReminderOccurrenceSettingsCompanion Function({
      Value<String> occurrenceId,
      Value<String> ownerId,
      Value<String> mode,
      Value<String> configuration,
      Value<int> rowid,
    });

class $ReminderOccurrenceSettingsFilterComposer
    extends Composer<_$ZamaanDatabase, ReminderOccurrenceSettings> {
  $ReminderOccurrenceSettingsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get configuration => $composableBuilder(
    column: $table.configuration,
    builder: (column) => ColumnFilters(column),
  );
}

class $ReminderOccurrenceSettingsOrderingComposer
    extends Composer<_$ZamaanDatabase, ReminderOccurrenceSettings> {
  $ReminderOccurrenceSettingsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get configuration => $composableBuilder(
    column: $table.configuration,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ReminderOccurrenceSettingsAnnotationComposer
    extends Composer<_$ZamaanDatabase, ReminderOccurrenceSettings> {
  $ReminderOccurrenceSettingsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<String> get configuration => $composableBuilder(
    column: $table.configuration,
    builder: (column) => column,
  );
}

class $ReminderOccurrenceSettingsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          ReminderOccurrenceSettings,
          ReminderOccurrenceSetting,
          $ReminderOccurrenceSettingsFilterComposer,
          $ReminderOccurrenceSettingsOrderingComposer,
          $ReminderOccurrenceSettingsAnnotationComposer,
          $ReminderOccurrenceSettingsCreateCompanionBuilder,
          $ReminderOccurrenceSettingsUpdateCompanionBuilder,
          (
            ReminderOccurrenceSetting,
            BaseReferences<
              _$ZamaanDatabase,
              ReminderOccurrenceSettings,
              ReminderOccurrenceSetting
            >,
          ),
          ReminderOccurrenceSetting,
          PrefetchHooks Function()
        > {
  $ReminderOccurrenceSettingsTableManager(
    _$ZamaanDatabase db,
    ReminderOccurrenceSettings table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ReminderOccurrenceSettingsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ReminderOccurrenceSettingsOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $ReminderOccurrenceSettingsAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> occurrenceId = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<String> configuration = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReminderOccurrenceSettingsCompanion(
                occurrenceId: occurrenceId,
                ownerId: ownerId,
                mode: mode,
                configuration: configuration,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String occurrenceId,
                required String ownerId,
                required String mode,
                required String configuration,
                Value<int> rowid = const Value.absent(),
              }) => ReminderOccurrenceSettingsCompanion.insert(
                occurrenceId: occurrenceId,
                ownerId: ownerId,
                mode: mode,
                configuration: configuration,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    ReminderOccurrenceSettings,
                    ReminderOccurrenceSetting
                  >(table),
                  BaseReferences<
                    _$ZamaanDatabase,
                    ReminderOccurrenceSettings,
                    ReminderOccurrenceSetting
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ReminderOccurrenceSettingsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      ReminderOccurrenceSettings,
      ReminderOccurrenceSetting,
      $ReminderOccurrenceSettingsFilterComposer,
      $ReminderOccurrenceSettingsOrderingComposer,
      $ReminderOccurrenceSettingsAnnotationComposer,
      $ReminderOccurrenceSettingsCreateCompanionBuilder,
      $ReminderOccurrenceSettingsUpdateCompanionBuilder,
      (
        ReminderOccurrenceSetting,
        BaseReferences<
          _$ZamaanDatabase,
          ReminderOccurrenceSettings,
          ReminderOccurrenceSetting
        >,
      ),
      ReminderOccurrenceSetting,
      PrefetchHooks Function()
    >;
typedef $DeviceReminderRequestsCreateCompanionBuilder =
    DeviceReminderRequestsCompanion Function({
      Value<int> id,
      required String ownerId,
      required String occurrenceId,
      required String triggerKey,
      Value<String?> fingerprint,
      Value<int> acknowledged,
    });
typedef $DeviceReminderRequestsUpdateCompanionBuilder =
    DeviceReminderRequestsCompanion Function({
      Value<int> id,
      Value<String> ownerId,
      Value<String> occurrenceId,
      Value<String> triggerKey,
      Value<String?> fingerprint,
      Value<int> acknowledged,
    });

class $DeviceReminderRequestsFilterComposer
    extends Composer<_$ZamaanDatabase, DeviceReminderRequests> {
  $DeviceReminderRequestsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get triggerKey => $composableBuilder(
    column: $table.triggerKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get acknowledged => $composableBuilder(
    column: $table.acknowledged,
    builder: (column) => ColumnFilters(column),
  );
}

class $DeviceReminderRequestsOrderingComposer
    extends Composer<_$ZamaanDatabase, DeviceReminderRequests> {
  $DeviceReminderRequestsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get triggerKey => $composableBuilder(
    column: $table.triggerKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get acknowledged => $composableBuilder(
    column: $table.acknowledged,
    builder: (column) => ColumnOrderings(column),
  );
}

class $DeviceReminderRequestsAnnotationComposer
    extends Composer<_$ZamaanDatabase, DeviceReminderRequests> {
  $DeviceReminderRequestsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get triggerKey => $composableBuilder(
    column: $table.triggerKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => column,
  );

  GeneratedColumn<int> get acknowledged => $composableBuilder(
    column: $table.acknowledged,
    builder: (column) => column,
  );
}

class $DeviceReminderRequestsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          DeviceReminderRequests,
          DeviceReminderRequest,
          $DeviceReminderRequestsFilterComposer,
          $DeviceReminderRequestsOrderingComposer,
          $DeviceReminderRequestsAnnotationComposer,
          $DeviceReminderRequestsCreateCompanionBuilder,
          $DeviceReminderRequestsUpdateCompanionBuilder,
          (
            DeviceReminderRequest,
            BaseReferences<
              _$ZamaanDatabase,
              DeviceReminderRequests,
              DeviceReminderRequest
            >,
          ),
          DeviceReminderRequest,
          PrefetchHooks Function()
        > {
  $DeviceReminderRequestsTableManager(
    _$ZamaanDatabase db,
    DeviceReminderRequests table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $DeviceReminderRequestsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $DeviceReminderRequestsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $DeviceReminderRequestsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> occurrenceId = const Value.absent(),
                Value<String> triggerKey = const Value.absent(),
                Value<String?> fingerprint = const Value.absent(),
                Value<int> acknowledged = const Value.absent(),
              }) => DeviceReminderRequestsCompanion(
                id: id,
                ownerId: ownerId,
                occurrenceId: occurrenceId,
                triggerKey: triggerKey,
                fingerprint: fingerprint,
                acknowledged: acknowledged,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String ownerId,
                required String occurrenceId,
                required String triggerKey,
                Value<String?> fingerprint = const Value.absent(),
                Value<int> acknowledged = const Value.absent(),
              }) => DeviceReminderRequestsCompanion.insert(
                id: id,
                ownerId: ownerId,
                occurrenceId: occurrenceId,
                triggerKey: triggerKey,
                fingerprint: fingerprint,
                acknowledged: acknowledged,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<DeviceReminderRequests, DeviceReminderRequest>(
                    table,
                  ),
                  BaseReferences<
                    _$ZamaanDatabase,
                    DeviceReminderRequests,
                    DeviceReminderRequest
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $DeviceReminderRequestsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      DeviceReminderRequests,
      DeviceReminderRequest,
      $DeviceReminderRequestsFilterComposer,
      $DeviceReminderRequestsOrderingComposer,
      $DeviceReminderRequestsAnnotationComposer,
      $DeviceReminderRequestsCreateCompanionBuilder,
      $DeviceReminderRequestsUpdateCompanionBuilder,
      (
        DeviceReminderRequest,
        BaseReferences<
          _$ZamaanDatabase,
          DeviceReminderRequests,
          DeviceReminderRequest
        >,
      ),
      DeviceReminderRequest,
      PrefetchHooks Function()
    >;
typedef $WorkDeadlinesCreateCompanionBuilder = WorkDeadlinesCompanion Function({
  required String id,
  required String ownerId,
  Value<String?> taskId,
  Value<String?> subtaskId,
  required int civilDay,
  Value<int?> minuteOfDay,
  Value<String?> timezoneId,
  Value<int?> dueMs,
  Value<int> rowid,
});
typedef $WorkDeadlinesUpdateCompanionBuilder = WorkDeadlinesCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String?> taskId,
  Value<String?> subtaskId,
  Value<int> civilDay,
  Value<int?> minuteOfDay,
  Value<String?> timezoneId,
  Value<int?> dueMs,
  Value<int> rowid,
});

final class $WorkDeadlinesReferences
    extends BaseReferences<_$ZamaanDatabase, WorkDeadlines, WorkDeadline> {
  $WorkDeadlinesReferences(super.$_db, super.$_table, super.$_typedResult);

  static LocalProfiles _ownerIdTable(_$ZamaanDatabase db) => db.localProfiles
      .createAlias('work_deadlines__owner_id__local_profiles__id');

  $LocalProfilesProcessedTableManager get ownerId {
    final $_column = $_itemColumn<String>('owner_id')!;

    final manager = $LocalProfilesTableManager(
      $_db,
      $_db.localProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ownerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $WorkDeadlinesFilterComposer
    extends Composer<_$ZamaanDatabase, WorkDeadlines> {
  $WorkDeadlinesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subtaskId => $composableBuilder(
    column: $table.subtaskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get civilDay => $composableBuilder(
    column: $table.civilDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minuteOfDay => $composableBuilder(
    column: $table.minuteOfDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timezoneId => $composableBuilder(
    column: $table.timezoneId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dueMs => $composableBuilder(
    column: $table.dueMs,
    builder: (column) => ColumnFilters(column),
  );

  $LocalProfilesFilterComposer get ownerId {
    final $LocalProfilesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesFilterComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $WorkDeadlinesOrderingComposer
    extends Composer<_$ZamaanDatabase, WorkDeadlines> {
  $WorkDeadlinesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subtaskId => $composableBuilder(
    column: $table.subtaskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get civilDay => $composableBuilder(
    column: $table.civilDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minuteOfDay => $composableBuilder(
    column: $table.minuteOfDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timezoneId => $composableBuilder(
    column: $table.timezoneId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dueMs => $composableBuilder(
    column: $table.dueMs,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalProfilesOrderingComposer get ownerId {
    final $LocalProfilesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesOrderingComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $WorkDeadlinesAnnotationComposer
    extends Composer<_$ZamaanDatabase, WorkDeadlines> {
  $WorkDeadlinesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<String> get subtaskId =>
      $composableBuilder(column: $table.subtaskId, builder: (column) => column);

  GeneratedColumn<int> get civilDay =>
      $composableBuilder(column: $table.civilDay, builder: (column) => column);

  GeneratedColumn<int> get minuteOfDay => $composableBuilder(
    column: $table.minuteOfDay,
    builder: (column) => column,
  );

  GeneratedColumn<String> get timezoneId => $composableBuilder(
    column: $table.timezoneId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dueMs =>
      $composableBuilder(column: $table.dueMs, builder: (column) => column);

  $LocalProfilesAnnotationComposer get ownerId {
    final $LocalProfilesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesAnnotationComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $WorkDeadlinesTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          WorkDeadlines,
          WorkDeadline,
          $WorkDeadlinesFilterComposer,
          $WorkDeadlinesOrderingComposer,
          $WorkDeadlinesAnnotationComposer,
          $WorkDeadlinesCreateCompanionBuilder,
          $WorkDeadlinesUpdateCompanionBuilder,
          (WorkDeadline, $WorkDeadlinesReferences),
          WorkDeadline,
          PrefetchHooks Function({bool ownerId})
        > {
  $WorkDeadlinesTableManager(_$ZamaanDatabase db, WorkDeadlines table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WorkDeadlinesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WorkDeadlinesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WorkDeadlinesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String?> taskId = const Value.absent(),
                Value<String?> subtaskId = const Value.absent(),
                Value<int> civilDay = const Value.absent(),
                Value<int?> minuteOfDay = const Value.absent(),
                Value<String?> timezoneId = const Value.absent(),
                Value<int?> dueMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkDeadlinesCompanion(
                id: id,
                ownerId: ownerId,
                taskId: taskId,
                subtaskId: subtaskId,
                civilDay: civilDay,
                minuteOfDay: minuteOfDay,
                timezoneId: timezoneId,
                dueMs: dueMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                Value<String?> taskId = const Value.absent(),
                Value<String?> subtaskId = const Value.absent(),
                required int civilDay,
                Value<int?> minuteOfDay = const Value.absent(),
                Value<String?> timezoneId = const Value.absent(),
                Value<int?> dueMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkDeadlinesCompanion.insert(
                id: id,
                ownerId: ownerId,
                taskId: taskId,
                subtaskId: subtaskId,
                civilDay: civilDay,
                minuteOfDay: minuteOfDay,
                timezoneId: timezoneId,
                dueMs: dueMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<WorkDeadlines, WorkDeadline>(table),
                  $WorkDeadlinesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({ownerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (ownerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ownerId,
                        referencedTable: $WorkDeadlinesReferences._ownerIdTable(
                          db,
                        ),
                        referencedColumn: $WorkDeadlinesReferences
                            ._ownerIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $WorkDeadlinesProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      WorkDeadlines,
      WorkDeadline,
      $WorkDeadlinesFilterComposer,
      $WorkDeadlinesOrderingComposer,
      $WorkDeadlinesAnnotationComposer,
      $WorkDeadlinesCreateCompanionBuilder,
      $WorkDeadlinesUpdateCompanionBuilder,
      (WorkDeadline, $WorkDeadlinesReferences),
      WorkDeadline,
      PrefetchHooks Function({bool ownerId})
    >;
typedef $TimerClockEventsCreateCompanionBuilder =
    TimerClockEventsCompanion Function({
      required String id,
      required String segmentId,
      required String kind,
      required int observedAtMs,
      Value<int?> expectedAtMs,
      Value<String?> resolution,
      Value<int?> resolvedAtMs,
      Value<int?> creditedEndMs,
      Value<String?> reason,
      Value<int> rowid,
    });
typedef $TimerClockEventsUpdateCompanionBuilder =
    TimerClockEventsCompanion Function({
      Value<String> id,
      Value<String> segmentId,
      Value<String> kind,
      Value<int> observedAtMs,
      Value<int?> expectedAtMs,
      Value<String?> resolution,
      Value<int?> resolvedAtMs,
      Value<int?> creditedEndMs,
      Value<String?> reason,
      Value<int> rowid,
    });

final class $TimerClockEventsReferences
    extends
        BaseReferences<_$ZamaanDatabase, TimerClockEvents, TimerClockEvent> {
  $TimerClockEventsReferences(super.$_db, super.$_table, super.$_typedResult);

  static TimeSegments _segmentIdTable(_$ZamaanDatabase db) => db.timeSegments
      .createAlias('timer_clock_events__segment_id__time_segments__id');

  $TimeSegmentsProcessedTableManager get segmentId {
    final $_column = $_itemColumn<String>('segment_id')!;

    final manager = $TimeSegmentsTableManager(
      $_db,
      $_db.timeSegments,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_segmentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $TimerClockEventsFilterComposer
    extends Composer<_$ZamaanDatabase, TimerClockEvents> {
  $TimerClockEventsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get observedAtMs => $composableBuilder(
    column: $table.observedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expectedAtMs => $composableBuilder(
    column: $table.expectedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resolution => $composableBuilder(
    column: $table.resolution,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get resolvedAtMs => $composableBuilder(
    column: $table.resolvedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get creditedEndMs => $composableBuilder(
    column: $table.creditedEndMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  $TimeSegmentsFilterComposer get segmentId {
    final $TimeSegmentsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.segmentId,
      referencedTable: $db.timeSegments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TimeSegmentsFilterComposer(
            $db: $db,
            $table: $db.timeSegments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TimerClockEventsOrderingComposer
    extends Composer<_$ZamaanDatabase, TimerClockEvents> {
  $TimerClockEventsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get observedAtMs => $composableBuilder(
    column: $table.observedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expectedAtMs => $composableBuilder(
    column: $table.expectedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resolution => $composableBuilder(
    column: $table.resolution,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get resolvedAtMs => $composableBuilder(
    column: $table.resolvedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get creditedEndMs => $composableBuilder(
    column: $table.creditedEndMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  $TimeSegmentsOrderingComposer get segmentId {
    final $TimeSegmentsOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.segmentId,
      referencedTable: $db.timeSegments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TimeSegmentsOrderingComposer(
            $db: $db,
            $table: $db.timeSegments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TimerClockEventsAnnotationComposer
    extends Composer<_$ZamaanDatabase, TimerClockEvents> {
  $TimerClockEventsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get observedAtMs => $composableBuilder(
    column: $table.observedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get expectedAtMs => $composableBuilder(
    column: $table.expectedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get resolution => $composableBuilder(
    column: $table.resolution,
    builder: (column) => column,
  );

  GeneratedColumn<int> get resolvedAtMs => $composableBuilder(
    column: $table.resolvedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get creditedEndMs => $composableBuilder(
    column: $table.creditedEndMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  $TimeSegmentsAnnotationComposer get segmentId {
    final $TimeSegmentsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.segmentId,
      referencedTable: $db.timeSegments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TimeSegmentsAnnotationComposer(
            $db: $db,
            $table: $db.timeSegments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TimerClockEventsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          TimerClockEvents,
          TimerClockEvent,
          $TimerClockEventsFilterComposer,
          $TimerClockEventsOrderingComposer,
          $TimerClockEventsAnnotationComposer,
          $TimerClockEventsCreateCompanionBuilder,
          $TimerClockEventsUpdateCompanionBuilder,
          (TimerClockEvent, $TimerClockEventsReferences),
          TimerClockEvent,
          PrefetchHooks Function({bool segmentId})
        > {
  $TimerClockEventsTableManager(_$ZamaanDatabase db, TimerClockEvents table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $TimerClockEventsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $TimerClockEventsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $TimerClockEventsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> segmentId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> observedAtMs = const Value.absent(),
                Value<int?> expectedAtMs = const Value.absent(),
                Value<String?> resolution = const Value.absent(),
                Value<int?> resolvedAtMs = const Value.absent(),
                Value<int?> creditedEndMs = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TimerClockEventsCompanion(
                id: id,
                segmentId: segmentId,
                kind: kind,
                observedAtMs: observedAtMs,
                expectedAtMs: expectedAtMs,
                resolution: resolution,
                resolvedAtMs: resolvedAtMs,
                creditedEndMs: creditedEndMs,
                reason: reason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String segmentId,
                required String kind,
                required int observedAtMs,
                Value<int?> expectedAtMs = const Value.absent(),
                Value<String?> resolution = const Value.absent(),
                Value<int?> resolvedAtMs = const Value.absent(),
                Value<int?> creditedEndMs = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TimerClockEventsCompanion.insert(
                id: id,
                segmentId: segmentId,
                kind: kind,
                observedAtMs: observedAtMs,
                expectedAtMs: expectedAtMs,
                resolution: resolution,
                resolvedAtMs: resolvedAtMs,
                creditedEndMs: creditedEndMs,
                reason: reason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<TimerClockEvents, TimerClockEvent>(table),
                  $TimerClockEventsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({segmentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (segmentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.segmentId,
                        referencedTable: $TimerClockEventsReferences
                            ._segmentIdTable(db),
                        referencedColumn: $TimerClockEventsReferences
                            ._segmentIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $TimerClockEventsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      TimerClockEvents,
      TimerClockEvent,
      $TimerClockEventsFilterComposer,
      $TimerClockEventsOrderingComposer,
      $TimerClockEventsAnnotationComposer,
      $TimerClockEventsCreateCompanionBuilder,
      $TimerClockEventsUpdateCompanionBuilder,
      (TimerClockEvent, $TimerClockEventsReferences),
      TimerClockEvent,
      PrefetchHooks Function({bool segmentId})
    >;
typedef $ScheduleLifecycleCutoffsCreateCompanionBuilder =
    ScheduleLifecycleCutoffsCompanion Function({
      required String scheduleId,
      required String ownerId,
      required int cutoffMs,
      required int cutoffDay,
      Value<int> rowid,
    });
typedef $ScheduleLifecycleCutoffsUpdateCompanionBuilder =
    ScheduleLifecycleCutoffsCompanion Function({
      Value<String> scheduleId,
      Value<String> ownerId,
      Value<int> cutoffMs,
      Value<int> cutoffDay,
      Value<int> rowid,
    });

class $ScheduleLifecycleCutoffsFilterComposer
    extends Composer<_$ZamaanDatabase, ScheduleLifecycleCutoffs> {
  $ScheduleLifecycleCutoffsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cutoffMs => $composableBuilder(
    column: $table.cutoffMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cutoffDay => $composableBuilder(
    column: $table.cutoffDay,
    builder: (column) => ColumnFilters(column),
  );
}

class $ScheduleLifecycleCutoffsOrderingComposer
    extends Composer<_$ZamaanDatabase, ScheduleLifecycleCutoffs> {
  $ScheduleLifecycleCutoffsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cutoffMs => $composableBuilder(
    column: $table.cutoffMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cutoffDay => $composableBuilder(
    column: $table.cutoffDay,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ScheduleLifecycleCutoffsAnnotationComposer
    extends Composer<_$ZamaanDatabase, ScheduleLifecycleCutoffs> {
  $ScheduleLifecycleCutoffsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<int> get cutoffMs =>
      $composableBuilder(column: $table.cutoffMs, builder: (column) => column);

  GeneratedColumn<int> get cutoffDay =>
      $composableBuilder(column: $table.cutoffDay, builder: (column) => column);
}

class $ScheduleLifecycleCutoffsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          ScheduleLifecycleCutoffs,
          ScheduleLifecycleCutoff,
          $ScheduleLifecycleCutoffsFilterComposer,
          $ScheduleLifecycleCutoffsOrderingComposer,
          $ScheduleLifecycleCutoffsAnnotationComposer,
          $ScheduleLifecycleCutoffsCreateCompanionBuilder,
          $ScheduleLifecycleCutoffsUpdateCompanionBuilder,
          (
            ScheduleLifecycleCutoff,
            BaseReferences<
              _$ZamaanDatabase,
              ScheduleLifecycleCutoffs,
              ScheduleLifecycleCutoff
            >,
          ),
          ScheduleLifecycleCutoff,
          PrefetchHooks Function()
        > {
  $ScheduleLifecycleCutoffsTableManager(
    _$ZamaanDatabase db,
    ScheduleLifecycleCutoffs table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ScheduleLifecycleCutoffsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ScheduleLifecycleCutoffsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ScheduleLifecycleCutoffsAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> scheduleId = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<int> cutoffMs = const Value.absent(),
                Value<int> cutoffDay = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScheduleLifecycleCutoffsCompanion(
                scheduleId: scheduleId,
                ownerId: ownerId,
                cutoffMs: cutoffMs,
                cutoffDay: cutoffDay,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String scheduleId,
                required String ownerId,
                required int cutoffMs,
                required int cutoffDay,
                Value<int> rowid = const Value.absent(),
              }) => ScheduleLifecycleCutoffsCompanion.insert(
                scheduleId: scheduleId,
                ownerId: ownerId,
                cutoffMs: cutoffMs,
                cutoffDay: cutoffDay,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    ScheduleLifecycleCutoffs,
                    ScheduleLifecycleCutoff
                  >(table),
                  BaseReferences<
                    _$ZamaanDatabase,
                    ScheduleLifecycleCutoffs,
                    ScheduleLifecycleCutoff
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ScheduleLifecycleCutoffsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      ScheduleLifecycleCutoffs,
      ScheduleLifecycleCutoff,
      $ScheduleLifecycleCutoffsFilterComposer,
      $ScheduleLifecycleCutoffsOrderingComposer,
      $ScheduleLifecycleCutoffsAnnotationComposer,
      $ScheduleLifecycleCutoffsCreateCompanionBuilder,
      $ScheduleLifecycleCutoffsUpdateCompanionBuilder,
      (
        ScheduleLifecycleCutoff,
        BaseReferences<
          _$ZamaanDatabase,
          ScheduleLifecycleCutoffs,
          ScheduleLifecycleCutoff
        >,
      ),
      ScheduleLifecycleCutoff,
      PrefetchHooks Function()
    >;
typedef $WorkEffortEstimatesCreateCompanionBuilder =
    WorkEffortEstimatesCompanion Function({
      required String id,
      required String ownerId,
      Value<String?> taskId,
      Value<String?> subtaskId,
      required int minutes,
      Value<int> rowid,
    });
typedef $WorkEffortEstimatesUpdateCompanionBuilder =
    WorkEffortEstimatesCompanion Function({
      Value<String> id,
      Value<String> ownerId,
      Value<String?> taskId,
      Value<String?> subtaskId,
      Value<int> minutes,
      Value<int> rowid,
    });

class $WorkEffortEstimatesFilterComposer
    extends Composer<_$ZamaanDatabase, WorkEffortEstimates> {
  $WorkEffortEstimatesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subtaskId => $composableBuilder(
    column: $table.subtaskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minutes => $composableBuilder(
    column: $table.minutes,
    builder: (column) => ColumnFilters(column),
  );
}

class $WorkEffortEstimatesOrderingComposer
    extends Composer<_$ZamaanDatabase, WorkEffortEstimates> {
  $WorkEffortEstimatesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subtaskId => $composableBuilder(
    column: $table.subtaskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minutes => $composableBuilder(
    column: $table.minutes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $WorkEffortEstimatesAnnotationComposer
    extends Composer<_$ZamaanDatabase, WorkEffortEstimates> {
  $WorkEffortEstimatesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<String> get subtaskId =>
      $composableBuilder(column: $table.subtaskId, builder: (column) => column);

  GeneratedColumn<int> get minutes =>
      $composableBuilder(column: $table.minutes, builder: (column) => column);
}

class $WorkEffortEstimatesTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          WorkEffortEstimates,
          WorkEffortEstimate,
          $WorkEffortEstimatesFilterComposer,
          $WorkEffortEstimatesOrderingComposer,
          $WorkEffortEstimatesAnnotationComposer,
          $WorkEffortEstimatesCreateCompanionBuilder,
          $WorkEffortEstimatesUpdateCompanionBuilder,
          (
            WorkEffortEstimate,
            BaseReferences<
              _$ZamaanDatabase,
              WorkEffortEstimates,
              WorkEffortEstimate
            >,
          ),
          WorkEffortEstimate,
          PrefetchHooks Function()
        > {
  $WorkEffortEstimatesTableManager(
    _$ZamaanDatabase db,
    WorkEffortEstimates table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WorkEffortEstimatesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WorkEffortEstimatesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WorkEffortEstimatesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String?> taskId = const Value.absent(),
                Value<String?> subtaskId = const Value.absent(),
                Value<int> minutes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkEffortEstimatesCompanion(
                id: id,
                ownerId: ownerId,
                taskId: taskId,
                subtaskId: subtaskId,
                minutes: minutes,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                Value<String?> taskId = const Value.absent(),
                Value<String?> subtaskId = const Value.absent(),
                required int minutes,
                Value<int> rowid = const Value.absent(),
              }) => WorkEffortEstimatesCompanion.insert(
                id: id,
                ownerId: ownerId,
                taskId: taskId,
                subtaskId: subtaskId,
                minutes: minutes,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<WorkEffortEstimates, WorkEffortEstimate>(table),
                  BaseReferences<
                    _$ZamaanDatabase,
                    WorkEffortEstimates,
                    WorkEffortEstimate
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $WorkEffortEstimatesProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      WorkEffortEstimates,
      WorkEffortEstimate,
      $WorkEffortEstimatesFilterComposer,
      $WorkEffortEstimatesOrderingComposer,
      $WorkEffortEstimatesAnnotationComposer,
      $WorkEffortEstimatesCreateCompanionBuilder,
      $WorkEffortEstimatesUpdateCompanionBuilder,
      (
        WorkEffortEstimate,
        BaseReferences<
          _$ZamaanDatabase,
          WorkEffortEstimates,
          WorkEffortEstimate
        >,
      ),
      WorkEffortEstimate,
      PrefetchHooks Function()
    >;
typedef $TimeOrganizationAttributionsCreateCompanionBuilder =
    TimeOrganizationAttributionsCompanion Function({
      required String segmentId,
      required int revision,
      required int capturedAtMs,
      Value<String?> projectId,
      Value<String?> projectTitle,
      Value<String?> categoryId,
      Value<String?> categoryTitle,
      required String tagsJson,
      Value<String?> reason,
      Value<int> rowid,
    });
typedef $TimeOrganizationAttributionsUpdateCompanionBuilder =
    TimeOrganizationAttributionsCompanion Function({
      Value<String> segmentId,
      Value<int> revision,
      Value<int> capturedAtMs,
      Value<String?> projectId,
      Value<String?> projectTitle,
      Value<String?> categoryId,
      Value<String?> categoryTitle,
      Value<String> tagsJson,
      Value<String?> reason,
      Value<int> rowid,
    });

final class $TimeOrganizationAttributionsReferences
    extends
        BaseReferences<
          _$ZamaanDatabase,
          TimeOrganizationAttributions,
          TimeOrganizationAttribution
        > {
  $TimeOrganizationAttributionsReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static TimeSegments _segmentIdTable(_$ZamaanDatabase db) =>
      db.timeSegments.createAlias(
        'time_organization_attributions__segment_id__time_segments__id',
      );

  $TimeSegmentsProcessedTableManager get segmentId {
    final $_column = $_itemColumn<String>('segment_id')!;

    final manager = $TimeSegmentsTableManager(
      $_db,
      $_db.timeSegments,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_segmentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $TimeOrganizationAttributionsFilterComposer
    extends Composer<_$ZamaanDatabase, TimeOrganizationAttributions> {
  $TimeOrganizationAttributionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get capturedAtMs => $composableBuilder(
    column: $table.capturedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get projectTitle => $composableBuilder(
    column: $table.projectTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryTitle => $composableBuilder(
    column: $table.categoryTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  $TimeSegmentsFilterComposer get segmentId {
    final $TimeSegmentsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.segmentId,
      referencedTable: $db.timeSegments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TimeSegmentsFilterComposer(
            $db: $db,
            $table: $db.timeSegments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TimeOrganizationAttributionsOrderingComposer
    extends Composer<_$ZamaanDatabase, TimeOrganizationAttributions> {
  $TimeOrganizationAttributionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get capturedAtMs => $composableBuilder(
    column: $table.capturedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get projectTitle => $composableBuilder(
    column: $table.projectTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryTitle => $composableBuilder(
    column: $table.categoryTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  $TimeSegmentsOrderingComposer get segmentId {
    final $TimeSegmentsOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.segmentId,
      referencedTable: $db.timeSegments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TimeSegmentsOrderingComposer(
            $db: $db,
            $table: $db.timeSegments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TimeOrganizationAttributionsAnnotationComposer
    extends Composer<_$ZamaanDatabase, TimeOrganizationAttributions> {
  $TimeOrganizationAttributionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<int> get capturedAtMs => $composableBuilder(
    column: $table.capturedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get projectId =>
      $composableBuilder(column: $table.projectId, builder: (column) => column);

  GeneratedColumn<String> get projectTitle => $composableBuilder(
    column: $table.projectTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoryTitle => $composableBuilder(
    column: $table.categoryTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tagsJson =>
      $composableBuilder(column: $table.tagsJson, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  $TimeSegmentsAnnotationComposer get segmentId {
    final $TimeSegmentsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.segmentId,
      referencedTable: $db.timeSegments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TimeSegmentsAnnotationComposer(
            $db: $db,
            $table: $db.timeSegments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TimeOrganizationAttributionsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          TimeOrganizationAttributions,
          TimeOrganizationAttribution,
          $TimeOrganizationAttributionsFilterComposer,
          $TimeOrganizationAttributionsOrderingComposer,
          $TimeOrganizationAttributionsAnnotationComposer,
          $TimeOrganizationAttributionsCreateCompanionBuilder,
          $TimeOrganizationAttributionsUpdateCompanionBuilder,
          (
            TimeOrganizationAttribution,
            $TimeOrganizationAttributionsReferences,
          ),
          TimeOrganizationAttribution,
          PrefetchHooks Function({bool segmentId})
        > {
  $TimeOrganizationAttributionsTableManager(
    _$ZamaanDatabase db,
    TimeOrganizationAttributions table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $TimeOrganizationAttributionsFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $TimeOrganizationAttributionsOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $TimeOrganizationAttributionsAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> segmentId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int> capturedAtMs = const Value.absent(),
                Value<String?> projectId = const Value.absent(),
                Value<String?> projectTitle = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> categoryTitle = const Value.absent(),
                Value<String> tagsJson = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TimeOrganizationAttributionsCompanion(
                segmentId: segmentId,
                revision: revision,
                capturedAtMs: capturedAtMs,
                projectId: projectId,
                projectTitle: projectTitle,
                categoryId: categoryId,
                categoryTitle: categoryTitle,
                tagsJson: tagsJson,
                reason: reason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String segmentId,
                required int revision,
                required int capturedAtMs,
                Value<String?> projectId = const Value.absent(),
                Value<String?> projectTitle = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> categoryTitle = const Value.absent(),
                required String tagsJson,
                Value<String?> reason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TimeOrganizationAttributionsCompanion.insert(
                segmentId: segmentId,
                revision: revision,
                capturedAtMs: capturedAtMs,
                projectId: projectId,
                projectTitle: projectTitle,
                categoryId: categoryId,
                categoryTitle: categoryTitle,
                tagsJson: tagsJson,
                reason: reason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    TimeOrganizationAttributions,
                    TimeOrganizationAttribution
                  >(table),
                  $TimeOrganizationAttributionsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({segmentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (segmentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.segmentId,
                        referencedTable: $TimeOrganizationAttributionsReferences
                            ._segmentIdTable(db),
                        referencedColumn:
                            $TimeOrganizationAttributionsReferences
                                ._segmentIdTable(db)
                                .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $TimeOrganizationAttributionsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      TimeOrganizationAttributions,
      TimeOrganizationAttribution,
      $TimeOrganizationAttributionsFilterComposer,
      $TimeOrganizationAttributionsOrderingComposer,
      $TimeOrganizationAttributionsAnnotationComposer,
      $TimeOrganizationAttributionsCreateCompanionBuilder,
      $TimeOrganizationAttributionsUpdateCompanionBuilder,
      (TimeOrganizationAttribution, $TimeOrganizationAttributionsReferences),
      TimeOrganizationAttribution,
      PrefetchHooks Function({bool segmentId})
    >;
typedef $WorkEffortRevisionsCreateCompanionBuilder =
    WorkEffortRevisionsCompanion Function({
      required String ownerId,
      required String targetKey,
      Value<String?> taskId,
      Value<String?> subtaskId,
      required String scopeKey,
      Value<int?> civilDay,
      Value<String?> occurrenceId,
      required int revision,
      required int effectiveAtMs,
      Value<int?> previousMinutes,
      Value<int?> minutes,
      Value<int> rowid,
    });
typedef $WorkEffortRevisionsUpdateCompanionBuilder =
    WorkEffortRevisionsCompanion Function({
      Value<String> ownerId,
      Value<String> targetKey,
      Value<String?> taskId,
      Value<String?> subtaskId,
      Value<String> scopeKey,
      Value<int?> civilDay,
      Value<String?> occurrenceId,
      Value<int> revision,
      Value<int> effectiveAtMs,
      Value<int?> previousMinutes,
      Value<int?> minutes,
      Value<int> rowid,
    });

class $WorkEffortRevisionsFilterComposer
    extends Composer<_$ZamaanDatabase, WorkEffortRevisions> {
  $WorkEffortRevisionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetKey => $composableBuilder(
    column: $table.targetKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subtaskId => $composableBuilder(
    column: $table.subtaskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scopeKey => $composableBuilder(
    column: $table.scopeKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get civilDay => $composableBuilder(
    column: $table.civilDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get effectiveAtMs => $composableBuilder(
    column: $table.effectiveAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get previousMinutes => $composableBuilder(
    column: $table.previousMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minutes => $composableBuilder(
    column: $table.minutes,
    builder: (column) => ColumnFilters(column),
  );
}

class $WorkEffortRevisionsOrderingComposer
    extends Composer<_$ZamaanDatabase, WorkEffortRevisions> {
  $WorkEffortRevisionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetKey => $composableBuilder(
    column: $table.targetKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subtaskId => $composableBuilder(
    column: $table.subtaskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scopeKey => $composableBuilder(
    column: $table.scopeKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get civilDay => $composableBuilder(
    column: $table.civilDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get effectiveAtMs => $composableBuilder(
    column: $table.effectiveAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get previousMinutes => $composableBuilder(
    column: $table.previousMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minutes => $composableBuilder(
    column: $table.minutes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $WorkEffortRevisionsAnnotationComposer
    extends Composer<_$ZamaanDatabase, WorkEffortRevisions> {
  $WorkEffortRevisionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get targetKey =>
      $composableBuilder(column: $table.targetKey, builder: (column) => column);

  GeneratedColumn<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<String> get subtaskId =>
      $composableBuilder(column: $table.subtaskId, builder: (column) => column);

  GeneratedColumn<String> get scopeKey =>
      $composableBuilder(column: $table.scopeKey, builder: (column) => column);

  GeneratedColumn<int> get civilDay =>
      $composableBuilder(column: $table.civilDay, builder: (column) => column);

  GeneratedColumn<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<int> get effectiveAtMs => $composableBuilder(
    column: $table.effectiveAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get previousMinutes => $composableBuilder(
    column: $table.previousMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get minutes =>
      $composableBuilder(column: $table.minutes, builder: (column) => column);
}

class $WorkEffortRevisionsTableManager
    extends
        RootTableManager<
          _$ZamaanDatabase,
          WorkEffortRevisions,
          WorkEffortRevision,
          $WorkEffortRevisionsFilterComposer,
          $WorkEffortRevisionsOrderingComposer,
          $WorkEffortRevisionsAnnotationComposer,
          $WorkEffortRevisionsCreateCompanionBuilder,
          $WorkEffortRevisionsUpdateCompanionBuilder,
          (
            WorkEffortRevision,
            BaseReferences<
              _$ZamaanDatabase,
              WorkEffortRevisions,
              WorkEffortRevision
            >,
          ),
          WorkEffortRevision,
          PrefetchHooks Function()
        > {
  $WorkEffortRevisionsTableManager(
    _$ZamaanDatabase db,
    WorkEffortRevisions table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WorkEffortRevisionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WorkEffortRevisionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WorkEffortRevisionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ownerId = const Value.absent(),
                Value<String> targetKey = const Value.absent(),
                Value<String?> taskId = const Value.absent(),
                Value<String?> subtaskId = const Value.absent(),
                Value<String> scopeKey = const Value.absent(),
                Value<int?> civilDay = const Value.absent(),
                Value<String?> occurrenceId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int> effectiveAtMs = const Value.absent(),
                Value<int?> previousMinutes = const Value.absent(),
                Value<int?> minutes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkEffortRevisionsCompanion(
                ownerId: ownerId,
                targetKey: targetKey,
                taskId: taskId,
                subtaskId: subtaskId,
                scopeKey: scopeKey,
                civilDay: civilDay,
                occurrenceId: occurrenceId,
                revision: revision,
                effectiveAtMs: effectiveAtMs,
                previousMinutes: previousMinutes,
                minutes: minutes,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerId,
                required String targetKey,
                Value<String?> taskId = const Value.absent(),
                Value<String?> subtaskId = const Value.absent(),
                required String scopeKey,
                Value<int?> civilDay = const Value.absent(),
                Value<String?> occurrenceId = const Value.absent(),
                required int revision,
                required int effectiveAtMs,
                Value<int?> previousMinutes = const Value.absent(),
                Value<int?> minutes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkEffortRevisionsCompanion.insert(
                ownerId: ownerId,
                targetKey: targetKey,
                taskId: taskId,
                subtaskId: subtaskId,
                scopeKey: scopeKey,
                civilDay: civilDay,
                occurrenceId: occurrenceId,
                revision: revision,
                effectiveAtMs: effectiveAtMs,
                previousMinutes: previousMinutes,
                minutes: minutes,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<WorkEffortRevisions, WorkEffortRevision>(table),
                  BaseReferences<
                    _$ZamaanDatabase,
                    WorkEffortRevisions,
                    WorkEffortRevision
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $WorkEffortRevisionsProcessedTableManager =
    ProcessedTableManager<
      _$ZamaanDatabase,
      WorkEffortRevisions,
      WorkEffortRevision,
      $WorkEffortRevisionsFilterComposer,
      $WorkEffortRevisionsOrderingComposer,
      $WorkEffortRevisionsAnnotationComposer,
      $WorkEffortRevisionsCreateCompanionBuilder,
      $WorkEffortRevisionsUpdateCompanionBuilder,
      (
        WorkEffortRevision,
        BaseReferences<
          _$ZamaanDatabase,
          WorkEffortRevisions,
          WorkEffortRevision
        >,
      ),
      WorkEffortRevision,
      PrefetchHooks Function()
    >;

class $ZamaanDatabaseManager {
  final _$ZamaanDatabase _db;
  $ZamaanDatabaseManager(this._db);
  $LocalProfilesTableManager get localProfiles =>
      $LocalProfilesTableManager(_db, _db.localProfiles);
  $LocalProfileSelectionTableManager get localProfileSelection =>
      $LocalProfileSelectionTableManager(_db, _db.localProfileSelection);
  $ProjectsTableManager get projects =>
      $ProjectsTableManager(_db, _db.projects);
  $CategoriesTableManager get categories =>
      $CategoriesTableManager(_db, _db.categories);
  $TagsTableManager get tags => $TagsTableManager(_db, _db.tags);
  $TasksTableManager get tasks => $TasksTableManager(_db, _db.tasks);
  $SubtasksTableManager get subtasks =>
      $SubtasksTableManager(_db, _db.subtasks);
  $SubtaskArchivesTableManager get subtaskArchives =>
      $SubtaskArchivesTableManager(_db, _db.subtaskArchives);
  $TaskTagsTableManager get taskTags =>
      $TaskTagsTableManager(_db, _db.taskTags);
  $QuantityUnitsTableManager get quantityUnits =>
      $QuantityUnitsTableManager(_db, _db.quantityUnits);
  $TaskGoalsTableManager get taskGoals =>
      $TaskGoalsTableManager(_db, _db.taskGoals);
  $GoalRevisionsTableManager get goalRevisions =>
      $GoalRevisionsTableManager(_db, _db.goalRevisions);
  $SchedulesTableManager get schedules =>
      $SchedulesTableManager(_db, _db.schedules);
  $ScheduleRevisionsTableManager get scheduleRevisions =>
      $ScheduleRevisionsTableManager(_db, _db.scheduleRevisions);
  $ScheduleSegmentsTableManager get scheduleSegments =>
      $ScheduleSegmentsTableManager(_db, _db.scheduleSegments);
  $ScheduledOccurrencesTableManager get scheduledOccurrences =>
      $ScheduledOccurrencesTableManager(_db, _db.scheduledOccurrences);
  $ScheduleExceptionsTableManager get scheduleExceptions =>
      $ScheduleExceptionsTableManager(_db, _db.scheduleExceptions);
  $TimeSessionsTableManager get timeSessions =>
      $TimeSessionsTableManager(_db, _db.timeSessions);
  $TimeSegmentsTableManager get timeSegments =>
      $TimeSegmentsTableManager(_db, _db.timeSegments);
  $TimeCorrectionsTableManager get timeCorrections =>
      $TimeCorrectionsTableManager(_db, _db.timeCorrections);
  $GoalProgressTableManager get goalProgress =>
      $GoalProgressTableManager(_db, _db.goalProgress);
  $OccurrenceGoalBindingsTableManager get occurrenceGoalBindings =>
      $OccurrenceGoalBindingsTableManager(_db, _db.occurrenceGoalBindings);
  $ReminderScheduleSettingsTableManager get reminderScheduleSettings =>
      $ReminderScheduleSettingsTableManager(_db, _db.reminderScheduleSettings);
  $ReminderOccurrenceSettingsTableManager get reminderOccurrenceSettings =>
      $ReminderOccurrenceSettingsTableManager(
        _db,
        _db.reminderOccurrenceSettings,
      );
  $DeviceReminderRequestsTableManager get deviceReminderRequests =>
      $DeviceReminderRequestsTableManager(_db, _db.deviceReminderRequests);
  $WorkDeadlinesTableManager get workDeadlines =>
      $WorkDeadlinesTableManager(_db, _db.workDeadlines);
  $TimerClockEventsTableManager get timerClockEvents =>
      $TimerClockEventsTableManager(_db, _db.timerClockEvents);
  $ScheduleLifecycleCutoffsTableManager get scheduleLifecycleCutoffs =>
      $ScheduleLifecycleCutoffsTableManager(_db, _db.scheduleLifecycleCutoffs);
  $WorkEffortEstimatesTableManager get workEffortEstimates =>
      $WorkEffortEstimatesTableManager(_db, _db.workEffortEstimates);
  $TimeOrganizationAttributionsTableManager get timeOrganizationAttributions =>
      $TimeOrganizationAttributionsTableManager(
        _db,
        _db.timeOrganizationAttributions,
      );
  $WorkEffortRevisionsTableManager get workEffortRevisions =>
      $WorkEffortRevisionsTableManager(_db, _db.workEffortRevisions);
}
