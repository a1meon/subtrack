// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CustomPlatformsTable extends CustomPlatforms
    with TableInfo<$CustomPlatformsTable, CustomPlatformRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomPlatformsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _monogramMeta = const VerificationMeta(
    'monogram',
  );
  @override
  late final GeneratedColumn<String> monogram = GeneratedColumn<String>(
    'monogram',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _iconEmojiMeta = const VerificationMeta(
    'iconEmoji',
  );
  @override
  late final GeneratedColumn<String> iconEmoji = GeneratedColumn<String>(
    'icon_emoji',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _homepageUrlMeta = const VerificationMeta(
    'homepageUrl',
  );
  @override
  late final GeneratedColumn<String> homepageUrl = GeneratedColumn<String>(
    'homepage_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PlatformCategory, String>
  category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('other'),
  ).withConverter<PlatformCategory>($CustomPlatformsTable.$convertercategory);
  @override
  late final GeneratedColumnWithTypeConverter<ReadChannel?, String>
  readChannel = GeneratedColumn<String>(
    'read_channel',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<ReadChannel?>($CustomPlatformsTable.$converterreadChanneln);
  static const VerificationMeta _localIconPathMeta = const VerificationMeta(
    'localIconPath',
  );
  @override
  late final GeneratedColumn<String> localIconPath = GeneratedColumn<String>(
    'local_icon_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localUpdatedAtMeta = const VerificationMeta(
    'localUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> localUpdatedAt =
      GeneratedColumn<DateTime>(
        'local_updated_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _serverUpdatedAtMeta = const VerificationMeta(
    'serverUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> serverUpdatedAt =
      GeneratedColumn<DateTime>(
        'server_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    name,
    monogram,
    iconEmoji,
    homepageUrl,
    category,
    readChannel,
    localIconPath,
    localUpdatedAt,
    serverUpdatedAt,
    deletedAt,
    dirty,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'custom_platforms';
  @override
  VerificationContext validateIntegrity(
    Insertable<CustomPlatformRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('monogram')) {
      context.handle(
        _monogramMeta,
        monogram.isAcceptableOrUnknown(data['monogram']!, _monogramMeta),
      );
    }
    if (data.containsKey('icon_emoji')) {
      context.handle(
        _iconEmojiMeta,
        iconEmoji.isAcceptableOrUnknown(data['icon_emoji']!, _iconEmojiMeta),
      );
    }
    if (data.containsKey('homepage_url')) {
      context.handle(
        _homepageUrlMeta,
        homepageUrl.isAcceptableOrUnknown(
          data['homepage_url']!,
          _homepageUrlMeta,
        ),
      );
    }
    if (data.containsKey('local_icon_path')) {
      context.handle(
        _localIconPathMeta,
        localIconPath.isAcceptableOrUnknown(
          data['local_icon_path']!,
          _localIconPathMeta,
        ),
      );
    }
    if (data.containsKey('local_updated_at')) {
      context.handle(
        _localUpdatedAtMeta,
        localUpdatedAt.isAcceptableOrUnknown(
          data['local_updated_at']!,
          _localUpdatedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_localUpdatedAtMeta);
    }
    if (data.containsKey('server_updated_at')) {
      context.handle(
        _serverUpdatedAtMeta,
        serverUpdatedAt.isAcceptableOrUnknown(
          data['server_updated_at']!,
          _serverUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CustomPlatformRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomPlatformRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      monogram: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}monogram'],
      ),
      iconEmoji: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_emoji'],
      ),
      homepageUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}homepage_url'],
      ),
      category: $CustomPlatformsTable.$convertercategory.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}category'],
        )!,
      ),
      readChannel: $CustomPlatformsTable.$converterreadChanneln.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}read_channel'],
        ),
      ),
      localIconPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_icon_path'],
      ),
      localUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}local_updated_at'],
      )!,
      serverUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}server_updated_at'],
      ),
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $CustomPlatformsTable createAlias(String alias) {
    return $CustomPlatformsTable(attachedDatabase, alias);
  }

  static TypeConverter<PlatformCategory, String> $convertercategory =
      const PlatformCategoryConverter();
  static TypeConverter<ReadChannel, String> $converterreadChannel =
      const ReadChannelConverter();
  static TypeConverter<ReadChannel?, String?> $converterreadChanneln =
      NullAwareTypeConverter.wrap($converterreadChannel);
}

class CustomPlatformRow extends DataClass
    implements Insertable<CustomPlatformRow> {
  final String id;
  final String? userId;
  final String name;
  final String? monogram;
  final String? iconEmoji;
  final String? homepageUrl;

  /// V2 category enum (`ai_tools` | `video` | `music` | `vpn` | `other`).
  final PlatformCategory category;

  /// V2 optional read channel type enum (`sub_url` | `tpl_v2board` |
  /// `tpl_sspanel` | `api_key`). NEVER stores URLs, API keys, or secrets.
  final ReadChannel? readChannel;

  /// Local only, never synced (§3.1).
  final String? localIconPath;
  final DateTime localUpdatedAt;
  final DateTime? serverUpdatedAt;
  final DateTime? deletedAt;
  final bool dirty;
  final DateTime? syncedAt;
  const CustomPlatformRow({
    required this.id,
    this.userId,
    required this.name,
    this.monogram,
    this.iconEmoji,
    this.homepageUrl,
    required this.category,
    this.readChannel,
    this.localIconPath,
    required this.localUpdatedAt,
    this.serverUpdatedAt,
    this.deletedAt,
    required this.dirty,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || monogram != null) {
      map['monogram'] = Variable<String>(monogram);
    }
    if (!nullToAbsent || iconEmoji != null) {
      map['icon_emoji'] = Variable<String>(iconEmoji);
    }
    if (!nullToAbsent || homepageUrl != null) {
      map['homepage_url'] = Variable<String>(homepageUrl);
    }
    {
      map['category'] = Variable<String>(
        $CustomPlatformsTable.$convertercategory.toSql(category),
      );
    }
    if (!nullToAbsent || readChannel != null) {
      map['read_channel'] = Variable<String>(
        $CustomPlatformsTable.$converterreadChanneln.toSql(readChannel),
      );
    }
    if (!nullToAbsent || localIconPath != null) {
      map['local_icon_path'] = Variable<String>(localIconPath);
    }
    map['local_updated_at'] = Variable<DateTime>(localUpdatedAt);
    if (!nullToAbsent || serverUpdatedAt != null) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt);
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['dirty'] = Variable<bool>(dirty);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    return map;
  }

  CustomPlatformsCompanion toCompanion(bool nullToAbsent) {
    return CustomPlatformsCompanion(
      id: Value(id),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      name: Value(name),
      monogram: monogram == null && nullToAbsent
          ? const Value.absent()
          : Value(monogram),
      iconEmoji: iconEmoji == null && nullToAbsent
          ? const Value.absent()
          : Value(iconEmoji),
      homepageUrl: homepageUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(homepageUrl),
      category: Value(category),
      readChannel: readChannel == null && nullToAbsent
          ? const Value.absent()
          : Value(readChannel),
      localIconPath: localIconPath == null && nullToAbsent
          ? const Value.absent()
          : Value(localIconPath),
      localUpdatedAt: Value(localUpdatedAt),
      serverUpdatedAt: serverUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(serverUpdatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      dirty: Value(dirty),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory CustomPlatformRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomPlatformRow(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String?>(json['userId']),
      name: serializer.fromJson<String>(json['name']),
      monogram: serializer.fromJson<String?>(json['monogram']),
      iconEmoji: serializer.fromJson<String?>(json['iconEmoji']),
      homepageUrl: serializer.fromJson<String?>(json['homepageUrl']),
      category: serializer.fromJson<PlatformCategory>(json['category']),
      readChannel: serializer.fromJson<ReadChannel?>(json['readChannel']),
      localIconPath: serializer.fromJson<String?>(json['localIconPath']),
      localUpdatedAt: serializer.fromJson<DateTime>(json['localUpdatedAt']),
      serverUpdatedAt: serializer.fromJson<DateTime?>(json['serverUpdatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String?>(userId),
      'name': serializer.toJson<String>(name),
      'monogram': serializer.toJson<String?>(monogram),
      'iconEmoji': serializer.toJson<String?>(iconEmoji),
      'homepageUrl': serializer.toJson<String?>(homepageUrl),
      'category': serializer.toJson<PlatformCategory>(category),
      'readChannel': serializer.toJson<ReadChannel?>(readChannel),
      'localIconPath': serializer.toJson<String?>(localIconPath),
      'localUpdatedAt': serializer.toJson<DateTime>(localUpdatedAt),
      'serverUpdatedAt': serializer.toJson<DateTime?>(serverUpdatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'dirty': serializer.toJson<bool>(dirty),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
    };
  }

  CustomPlatformRow copyWith({
    String? id,
    Value<String?> userId = const Value.absent(),
    String? name,
    Value<String?> monogram = const Value.absent(),
    Value<String?> iconEmoji = const Value.absent(),
    Value<String?> homepageUrl = const Value.absent(),
    PlatformCategory? category,
    Value<ReadChannel?> readChannel = const Value.absent(),
    Value<String?> localIconPath = const Value.absent(),
    DateTime? localUpdatedAt,
    Value<DateTime?> serverUpdatedAt = const Value.absent(),
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? dirty,
    Value<DateTime?> syncedAt = const Value.absent(),
  }) => CustomPlatformRow(
    id: id ?? this.id,
    userId: userId.present ? userId.value : this.userId,
    name: name ?? this.name,
    monogram: monogram.present ? monogram.value : this.monogram,
    iconEmoji: iconEmoji.present ? iconEmoji.value : this.iconEmoji,
    homepageUrl: homepageUrl.present ? homepageUrl.value : this.homepageUrl,
    category: category ?? this.category,
    readChannel: readChannel.present ? readChannel.value : this.readChannel,
    localIconPath: localIconPath.present
        ? localIconPath.value
        : this.localIconPath,
    localUpdatedAt: localUpdatedAt ?? this.localUpdatedAt,
    serverUpdatedAt: serverUpdatedAt.present
        ? serverUpdatedAt.value
        : this.serverUpdatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    dirty: dirty ?? this.dirty,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  CustomPlatformRow copyWithCompanion(CustomPlatformsCompanion data) {
    return CustomPlatformRow(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      name: data.name.present ? data.name.value : this.name,
      monogram: data.monogram.present ? data.monogram.value : this.monogram,
      iconEmoji: data.iconEmoji.present ? data.iconEmoji.value : this.iconEmoji,
      homepageUrl: data.homepageUrl.present
          ? data.homepageUrl.value
          : this.homepageUrl,
      category: data.category.present ? data.category.value : this.category,
      readChannel: data.readChannel.present
          ? data.readChannel.value
          : this.readChannel,
      localIconPath: data.localIconPath.present
          ? data.localIconPath.value
          : this.localIconPath,
      localUpdatedAt: data.localUpdatedAt.present
          ? data.localUpdatedAt.value
          : this.localUpdatedAt,
      serverUpdatedAt: data.serverUpdatedAt.present
          ? data.serverUpdatedAt.value
          : this.serverUpdatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomPlatformRow(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('name: $name, ')
          ..write('monogram: $monogram, ')
          ..write('iconEmoji: $iconEmoji, ')
          ..write('homepageUrl: $homepageUrl, ')
          ..write('category: $category, ')
          ..write('readChannel: $readChannel, ')
          ..write('localIconPath: $localIconPath, ')
          ..write('localUpdatedAt: $localUpdatedAt, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    name,
    monogram,
    iconEmoji,
    homepageUrl,
    category,
    readChannel,
    localIconPath,
    localUpdatedAt,
    serverUpdatedAt,
    deletedAt,
    dirty,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomPlatformRow &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.name == this.name &&
          other.monogram == this.monogram &&
          other.iconEmoji == this.iconEmoji &&
          other.homepageUrl == this.homepageUrl &&
          other.category == this.category &&
          other.readChannel == this.readChannel &&
          other.localIconPath == this.localIconPath &&
          other.localUpdatedAt == this.localUpdatedAt &&
          other.serverUpdatedAt == this.serverUpdatedAt &&
          other.deletedAt == this.deletedAt &&
          other.dirty == this.dirty &&
          other.syncedAt == this.syncedAt);
}

class CustomPlatformsCompanion extends UpdateCompanion<CustomPlatformRow> {
  final Value<String> id;
  final Value<String?> userId;
  final Value<String> name;
  final Value<String?> monogram;
  final Value<String?> iconEmoji;
  final Value<String?> homepageUrl;
  final Value<PlatformCategory> category;
  final Value<ReadChannel?> readChannel;
  final Value<String?> localIconPath;
  final Value<DateTime> localUpdatedAt;
  final Value<DateTime?> serverUpdatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> dirty;
  final Value<DateTime?> syncedAt;
  final Value<int> rowid;
  const CustomPlatformsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.name = const Value.absent(),
    this.monogram = const Value.absent(),
    this.iconEmoji = const Value.absent(),
    this.homepageUrl = const Value.absent(),
    this.category = const Value.absent(),
    this.readChannel = const Value.absent(),
    this.localIconPath = const Value.absent(),
    this.localUpdatedAt = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CustomPlatformsCompanion.insert({
    required String id,
    this.userId = const Value.absent(),
    required String name,
    this.monogram = const Value.absent(),
    this.iconEmoji = const Value.absent(),
    this.homepageUrl = const Value.absent(),
    this.category = const Value.absent(),
    this.readChannel = const Value.absent(),
    this.localIconPath = const Value.absent(),
    required DateTime localUpdatedAt,
    this.serverUpdatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       localUpdatedAt = Value(localUpdatedAt);
  static Insertable<CustomPlatformRow> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? name,
    Expression<String>? monogram,
    Expression<String>? iconEmoji,
    Expression<String>? homepageUrl,
    Expression<String>? category,
    Expression<String>? readChannel,
    Expression<String>? localIconPath,
    Expression<DateTime>? localUpdatedAt,
    Expression<DateTime>? serverUpdatedAt,
    Expression<DateTime>? deletedAt,
    Expression<bool>? dirty,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (name != null) 'name': name,
      if (monogram != null) 'monogram': monogram,
      if (iconEmoji != null) 'icon_emoji': iconEmoji,
      if (homepageUrl != null) 'homepage_url': homepageUrl,
      if (category != null) 'category': category,
      if (readChannel != null) 'read_channel': readChannel,
      if (localIconPath != null) 'local_icon_path': localIconPath,
      if (localUpdatedAt != null) 'local_updated_at': localUpdatedAt,
      if (serverUpdatedAt != null) 'server_updated_at': serverUpdatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (dirty != null) 'dirty': dirty,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CustomPlatformsCompanion copyWith({
    Value<String>? id,
    Value<String?>? userId,
    Value<String>? name,
    Value<String?>? monogram,
    Value<String?>? iconEmoji,
    Value<String?>? homepageUrl,
    Value<PlatformCategory>? category,
    Value<ReadChannel?>? readChannel,
    Value<String?>? localIconPath,
    Value<DateTime>? localUpdatedAt,
    Value<DateTime?>? serverUpdatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? dirty,
    Value<DateTime?>? syncedAt,
    Value<int>? rowid,
  }) {
    return CustomPlatformsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      monogram: monogram ?? this.monogram,
      iconEmoji: iconEmoji ?? this.iconEmoji,
      homepageUrl: homepageUrl ?? this.homepageUrl,
      category: category ?? this.category,
      readChannel: readChannel ?? this.readChannel,
      localIconPath: localIconPath ?? this.localIconPath,
      localUpdatedAt: localUpdatedAt ?? this.localUpdatedAt,
      serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      dirty: dirty ?? this.dirty,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (monogram.present) {
      map['monogram'] = Variable<String>(monogram.value);
    }
    if (iconEmoji.present) {
      map['icon_emoji'] = Variable<String>(iconEmoji.value);
    }
    if (homepageUrl.present) {
      map['homepage_url'] = Variable<String>(homepageUrl.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(
        $CustomPlatformsTable.$convertercategory.toSql(category.value),
      );
    }
    if (readChannel.present) {
      map['read_channel'] = Variable<String>(
        $CustomPlatformsTable.$converterreadChanneln.toSql(readChannel.value),
      );
    }
    if (localIconPath.present) {
      map['local_icon_path'] = Variable<String>(localIconPath.value);
    }
    if (localUpdatedAt.present) {
      map['local_updated_at'] = Variable<DateTime>(localUpdatedAt.value);
    }
    if (serverUpdatedAt.present) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomPlatformsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('name: $name, ')
          ..write('monogram: $monogram, ')
          ..write('iconEmoji: $iconEmoji, ')
          ..write('homepageUrl: $homepageUrl, ')
          ..write('category: $category, ')
          ..write('readChannel: $readChannel, ')
          ..write('localIconPath: $localIconPath, ')
          ..write('localUpdatedAt: $localUpdatedAt, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AccountsTable extends Accounts
    with TableInfo<$AccountsTable, AccountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _platformIdMeta = const VerificationMeta(
    'platformId',
  );
  @override
  late final GeneratedColumn<String> platformId = GeneratedColumn<String>(
    'platform_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 60,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 500),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sessionKeyMeta = const VerificationMeta(
    'sessionKey',
  );
  @override
  late final GeneratedColumn<String> sessionKey = GeneratedColumn<String>(
    'session_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastReadAtMeta = const VerificationMeta(
    'lastReadAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastReadAt = GeneratedColumn<DateTime>(
    'last_read_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ReadStatus, String> readStatus =
      GeneratedColumn<String>(
        'read_status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(ReadStatus.never.name),
      ).withConverter<ReadStatus>($AccountsTable.$converterreadStatus);
  static const VerificationMeta _localUpdatedAtMeta = const VerificationMeta(
    'localUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> localUpdatedAt =
      GeneratedColumn<DateTime>(
        'local_updated_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _serverUpdatedAtMeta = const VerificationMeta(
    'serverUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> serverUpdatedAt =
      GeneratedColumn<DateTime>(
        'server_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    platformId,
    label,
    note,
    sessionKey,
    lastReadAt,
    readStatus,
    localUpdatedAt,
    serverUpdatedAt,
    deletedAt,
    dirty,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<AccountRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('platform_id')) {
      context.handle(
        _platformIdMeta,
        platformId.isAcceptableOrUnknown(data['platform_id']!, _platformIdMeta),
      );
    } else if (isInserting) {
      context.missing(_platformIdMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('session_key')) {
      context.handle(
        _sessionKeyMeta,
        sessionKey.isAcceptableOrUnknown(data['session_key']!, _sessionKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionKeyMeta);
    }
    if (data.containsKey('last_read_at')) {
      context.handle(
        _lastReadAtMeta,
        lastReadAt.isAcceptableOrUnknown(
          data['last_read_at']!,
          _lastReadAtMeta,
        ),
      );
    }
    if (data.containsKey('local_updated_at')) {
      context.handle(
        _localUpdatedAtMeta,
        localUpdatedAt.isAcceptableOrUnknown(
          data['local_updated_at']!,
          _localUpdatedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_localUpdatedAtMeta);
    }
    if (data.containsKey('server_updated_at')) {
      context.handle(
        _serverUpdatedAtMeta,
        serverUpdatedAt.isAcceptableOrUnknown(
          data['server_updated_at']!,
          _serverUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AccountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      platformId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}platform_id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      sessionKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_key'],
      )!,
      lastReadAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_read_at'],
      ),
      readStatus: $AccountsTable.$converterreadStatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}read_status'],
        )!,
      ),
      localUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}local_updated_at'],
      )!,
      serverUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}server_updated_at'],
      ),
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ReadStatus, String, String> $converterreadStatus =
      const EnumNameConverter<ReadStatus>(ReadStatus.values);
}

class AccountRow extends DataClass implements Insertable<AccountRow> {
  final String id;
  final String? userId;
  final String platformId;
  final String label;
  final String? note;

  /// WKWebsiteDataStore identifier; local only, never synced (§7).
  final String sessionKey;

  /// Local only.
  final DateTime? lastReadAt;

  /// Local only.
  final ReadStatus readStatus;
  final DateTime localUpdatedAt;
  final DateTime? serverUpdatedAt;
  final DateTime? deletedAt;
  final bool dirty;
  final DateTime? syncedAt;
  const AccountRow({
    required this.id,
    this.userId,
    required this.platformId,
    required this.label,
    this.note,
    required this.sessionKey,
    this.lastReadAt,
    required this.readStatus,
    required this.localUpdatedAt,
    this.serverUpdatedAt,
    this.deletedAt,
    required this.dirty,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['platform_id'] = Variable<String>(platformId);
    map['label'] = Variable<String>(label);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['session_key'] = Variable<String>(sessionKey);
    if (!nullToAbsent || lastReadAt != null) {
      map['last_read_at'] = Variable<DateTime>(lastReadAt);
    }
    {
      map['read_status'] = Variable<String>(
        $AccountsTable.$converterreadStatus.toSql(readStatus),
      );
    }
    map['local_updated_at'] = Variable<DateTime>(localUpdatedAt);
    if (!nullToAbsent || serverUpdatedAt != null) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt);
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['dirty'] = Variable<bool>(dirty);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      platformId: Value(platformId),
      label: Value(label),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      sessionKey: Value(sessionKey),
      lastReadAt: lastReadAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastReadAt),
      readStatus: Value(readStatus),
      localUpdatedAt: Value(localUpdatedAt),
      serverUpdatedAt: serverUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(serverUpdatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      dirty: Value(dirty),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory AccountRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountRow(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String?>(json['userId']),
      platformId: serializer.fromJson<String>(json['platformId']),
      label: serializer.fromJson<String>(json['label']),
      note: serializer.fromJson<String?>(json['note']),
      sessionKey: serializer.fromJson<String>(json['sessionKey']),
      lastReadAt: serializer.fromJson<DateTime?>(json['lastReadAt']),
      readStatus: $AccountsTable.$converterreadStatus.fromJson(
        serializer.fromJson<String>(json['readStatus']),
      ),
      localUpdatedAt: serializer.fromJson<DateTime>(json['localUpdatedAt']),
      serverUpdatedAt: serializer.fromJson<DateTime?>(json['serverUpdatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String?>(userId),
      'platformId': serializer.toJson<String>(platformId),
      'label': serializer.toJson<String>(label),
      'note': serializer.toJson<String?>(note),
      'sessionKey': serializer.toJson<String>(sessionKey),
      'lastReadAt': serializer.toJson<DateTime?>(lastReadAt),
      'readStatus': serializer.toJson<String>(
        $AccountsTable.$converterreadStatus.toJson(readStatus),
      ),
      'localUpdatedAt': serializer.toJson<DateTime>(localUpdatedAt),
      'serverUpdatedAt': serializer.toJson<DateTime?>(serverUpdatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'dirty': serializer.toJson<bool>(dirty),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
    };
  }

  AccountRow copyWith({
    String? id,
    Value<String?> userId = const Value.absent(),
    String? platformId,
    String? label,
    Value<String?> note = const Value.absent(),
    String? sessionKey,
    Value<DateTime?> lastReadAt = const Value.absent(),
    ReadStatus? readStatus,
    DateTime? localUpdatedAt,
    Value<DateTime?> serverUpdatedAt = const Value.absent(),
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? dirty,
    Value<DateTime?> syncedAt = const Value.absent(),
  }) => AccountRow(
    id: id ?? this.id,
    userId: userId.present ? userId.value : this.userId,
    platformId: platformId ?? this.platformId,
    label: label ?? this.label,
    note: note.present ? note.value : this.note,
    sessionKey: sessionKey ?? this.sessionKey,
    lastReadAt: lastReadAt.present ? lastReadAt.value : this.lastReadAt,
    readStatus: readStatus ?? this.readStatus,
    localUpdatedAt: localUpdatedAt ?? this.localUpdatedAt,
    serverUpdatedAt: serverUpdatedAt.present
        ? serverUpdatedAt.value
        : this.serverUpdatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    dirty: dirty ?? this.dirty,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  AccountRow copyWithCompanion(AccountsCompanion data) {
    return AccountRow(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      platformId: data.platformId.present
          ? data.platformId.value
          : this.platformId,
      label: data.label.present ? data.label.value : this.label,
      note: data.note.present ? data.note.value : this.note,
      sessionKey: data.sessionKey.present
          ? data.sessionKey.value
          : this.sessionKey,
      lastReadAt: data.lastReadAt.present
          ? data.lastReadAt.value
          : this.lastReadAt,
      readStatus: data.readStatus.present
          ? data.readStatus.value
          : this.readStatus,
      localUpdatedAt: data.localUpdatedAt.present
          ? data.localUpdatedAt.value
          : this.localUpdatedAt,
      serverUpdatedAt: data.serverUpdatedAt.present
          ? data.serverUpdatedAt.value
          : this.serverUpdatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountRow(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('platformId: $platformId, ')
          ..write('label: $label, ')
          ..write('note: $note, ')
          ..write('sessionKey: $sessionKey, ')
          ..write('lastReadAt: $lastReadAt, ')
          ..write('readStatus: $readStatus, ')
          ..write('localUpdatedAt: $localUpdatedAt, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    platformId,
    label,
    note,
    sessionKey,
    lastReadAt,
    readStatus,
    localUpdatedAt,
    serverUpdatedAt,
    deletedAt,
    dirty,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountRow &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.platformId == this.platformId &&
          other.label == this.label &&
          other.note == this.note &&
          other.sessionKey == this.sessionKey &&
          other.lastReadAt == this.lastReadAt &&
          other.readStatus == this.readStatus &&
          other.localUpdatedAt == this.localUpdatedAt &&
          other.serverUpdatedAt == this.serverUpdatedAt &&
          other.deletedAt == this.deletedAt &&
          other.dirty == this.dirty &&
          other.syncedAt == this.syncedAt);
}

class AccountsCompanion extends UpdateCompanion<AccountRow> {
  final Value<String> id;
  final Value<String?> userId;
  final Value<String> platformId;
  final Value<String> label;
  final Value<String?> note;
  final Value<String> sessionKey;
  final Value<DateTime?> lastReadAt;
  final Value<ReadStatus> readStatus;
  final Value<DateTime> localUpdatedAt;
  final Value<DateTime?> serverUpdatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> dirty;
  final Value<DateTime?> syncedAt;
  final Value<int> rowid;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.platformId = const Value.absent(),
    this.label = const Value.absent(),
    this.note = const Value.absent(),
    this.sessionKey = const Value.absent(),
    this.lastReadAt = const Value.absent(),
    this.readStatus = const Value.absent(),
    this.localUpdatedAt = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsCompanion.insert({
    required String id,
    this.userId = const Value.absent(),
    required String platformId,
    required String label,
    this.note = const Value.absent(),
    required String sessionKey,
    this.lastReadAt = const Value.absent(),
    this.readStatus = const Value.absent(),
    required DateTime localUpdatedAt,
    this.serverUpdatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       platformId = Value(platformId),
       label = Value(label),
       sessionKey = Value(sessionKey),
       localUpdatedAt = Value(localUpdatedAt);
  static Insertable<AccountRow> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? platformId,
    Expression<String>? label,
    Expression<String>? note,
    Expression<String>? sessionKey,
    Expression<DateTime>? lastReadAt,
    Expression<String>? readStatus,
    Expression<DateTime>? localUpdatedAt,
    Expression<DateTime>? serverUpdatedAt,
    Expression<DateTime>? deletedAt,
    Expression<bool>? dirty,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (platformId != null) 'platform_id': platformId,
      if (label != null) 'label': label,
      if (note != null) 'note': note,
      if (sessionKey != null) 'session_key': sessionKey,
      if (lastReadAt != null) 'last_read_at': lastReadAt,
      if (readStatus != null) 'read_status': readStatus,
      if (localUpdatedAt != null) 'local_updated_at': localUpdatedAt,
      if (serverUpdatedAt != null) 'server_updated_at': serverUpdatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (dirty != null) 'dirty': dirty,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsCompanion copyWith({
    Value<String>? id,
    Value<String?>? userId,
    Value<String>? platformId,
    Value<String>? label,
    Value<String?>? note,
    Value<String>? sessionKey,
    Value<DateTime?>? lastReadAt,
    Value<ReadStatus>? readStatus,
    Value<DateTime>? localUpdatedAt,
    Value<DateTime?>? serverUpdatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? dirty,
    Value<DateTime?>? syncedAt,
    Value<int>? rowid,
  }) {
    return AccountsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      platformId: platformId ?? this.platformId,
      label: label ?? this.label,
      note: note ?? this.note,
      sessionKey: sessionKey ?? this.sessionKey,
      lastReadAt: lastReadAt ?? this.lastReadAt,
      readStatus: readStatus ?? this.readStatus,
      localUpdatedAt: localUpdatedAt ?? this.localUpdatedAt,
      serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      dirty: dirty ?? this.dirty,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (platformId.present) {
      map['platform_id'] = Variable<String>(platformId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (sessionKey.present) {
      map['session_key'] = Variable<String>(sessionKey.value);
    }
    if (lastReadAt.present) {
      map['last_read_at'] = Variable<DateTime>(lastReadAt.value);
    }
    if (readStatus.present) {
      map['read_status'] = Variable<String>(
        $AccountsTable.$converterreadStatus.toSql(readStatus.value),
      );
    }
    if (localUpdatedAt.present) {
      map['local_updated_at'] = Variable<DateTime>(localUpdatedAt.value);
    }
    if (serverUpdatedAt.present) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('platformId: $platformId, ')
          ..write('label: $label, ')
          ..write('note: $note, ')
          ..write('sessionKey: $sessionKey, ')
          ..write('lastReadAt: $lastReadAt, ')
          ..write('readStatus: $readStatus, ')
          ..write('localUpdatedAt: $localUpdatedAt, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SubscriptionsTable extends Subscriptions
    with TableInfo<$SubscriptionsTable, SubscriptionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SubscriptionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _planNameMeta = const VerificationMeta(
    'planName',
  );
  @override
  late final GeneratedColumn<String> planName = GeneratedColumn<String>(
    'plan_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _priceMinorMeta = const VerificationMeta(
    'priceMinor',
  );
  @override
  late final GeneratedColumn<int> priceMinor = GeneratedColumn<int>(
    'price_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 3,
      maxTextLength: 3,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CycleUnit, String> cycleUnit =
      GeneratedColumn<String>(
        'cycle_unit',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CycleUnit>($SubscriptionsTable.$convertercycleUnit);
  static const VerificationMeta _cycleCountMeta = const VerificationMeta(
    'cycleCount',
  );
  @override
  late final GeneratedColumn<int> cycleCount = GeneratedColumn<int>(
    'cycle_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> anchorDate =
      GeneratedColumn<String>(
        'anchor_date',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LocalDate>($SubscriptionsTable.$converteranchorDate);
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> nextDueDate =
      GeneratedColumn<String>(
        'next_due_date',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LocalDate>($SubscriptionsTable.$converternextDueDate);
  static const VerificationMeta _autoRenewMeta = const VerificationMeta(
    'autoRenew',
  );
  @override
  late final GeneratedColumn<bool> autoRenew = GeneratedColumn<bool>(
    'auto_renew',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("auto_renew" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  late final GeneratedColumnWithTypeConverter<SubscriptionStatus, String>
  status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(SubscriptionStatus.active.name),
  ).withConverter<SubscriptionStatus>($SubscriptionsTable.$converterstatus);
  @override
  late final GeneratedColumnWithTypeConverter<DataSource, String> source =
      GeneratedColumn<String>(
        'source',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(DataSource.manual.name),
      ).withConverter<DataSource>($SubscriptionsTable.$convertersource);
  static const VerificationMeta _isBundledMeta = const VerificationMeta(
    'isBundled',
  );
  @override
  late final GeneratedColumn<bool> isBundled = GeneratedColumn<bool>(
    'is_bundled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_bundled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _bundledWithMeta = const VerificationMeta(
    'bundledWith',
  );
  @override
  late final GeneratedColumn<String> bundledWith = GeneratedColumn<String>(
    'bundled_with',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 100),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noExpiryMeta = const VerificationMeta(
    'noExpiry',
  );
  @override
  late final GeneratedColumn<bool> noExpiry = GeneratedColumn<bool>(
    'no_expiry',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("no_expiry" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<QuotaUnit?, String> quotaUnit =
      GeneratedColumn<String>(
        'quota_unit',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<QuotaUnit?>($SubscriptionsTable.$converterquotaUnitn);
  static const VerificationMeta _quotaUsedMeta = const VerificationMeta(
    'quotaUsed',
  );
  @override
  late final GeneratedColumn<int> quotaUsed = GeneratedColumn<int>(
    'quota_used',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quotaTotalMeta = const VerificationMeta(
    'quotaTotal',
  );
  @override
  late final GeneratedColumn<int> quotaTotal = GeneratedColumn<int>(
    'quota_total',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quotaCurrencyMeta = const VerificationMeta(
    'quotaCurrency',
  );
  @override
  late final GeneratedColumn<String> quotaCurrency = GeneratedColumn<String>(
    'quota_currency',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 3,
      maxTextLength: 3,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Set<String>, String>
  manualFields = GeneratedColumn<String>(
    'manual_fields',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  ).withConverter<Set<String>>($SubscriptionsTable.$convertermanualFields);
  @override
  late final GeneratedColumnWithTypeConverter<List<int>?, String>
  reminderOffsets = GeneratedColumn<String>(
    'reminder_offsets',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<List<int>?>($SubscriptionsTable.$converterreminderOffsetsn);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 1000),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localUpdatedAtMeta = const VerificationMeta(
    'localUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> localUpdatedAt =
      GeneratedColumn<DateTime>(
        'local_updated_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _serverUpdatedAtMeta = const VerificationMeta(
    'serverUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> serverUpdatedAt =
      GeneratedColumn<DateTime>(
        'server_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    accountId,
    planName,
    priceMinor,
    currency,
    cycleUnit,
    cycleCount,
    anchorDate,
    nextDueDate,
    autoRenew,
    status,
    source,
    isBundled,
    bundledWith,
    noExpiry,
    quotaUnit,
    quotaUsed,
    quotaTotal,
    quotaCurrency,
    manualFields,
    reminderOffsets,
    note,
    localUpdatedAt,
    serverUpdatedAt,
    deletedAt,
    dirty,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'subscriptions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SubscriptionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('plan_name')) {
      context.handle(
        _planNameMeta,
        planName.isAcceptableOrUnknown(data['plan_name']!, _planNameMeta),
      );
    }
    if (data.containsKey('price_minor')) {
      context.handle(
        _priceMinorMeta,
        priceMinor.isAcceptableOrUnknown(data['price_minor']!, _priceMinorMeta),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('cycle_count')) {
      context.handle(
        _cycleCountMeta,
        cycleCount.isAcceptableOrUnknown(data['cycle_count']!, _cycleCountMeta),
      );
    }
    if (data.containsKey('auto_renew')) {
      context.handle(
        _autoRenewMeta,
        autoRenew.isAcceptableOrUnknown(data['auto_renew']!, _autoRenewMeta),
      );
    }
    if (data.containsKey('is_bundled')) {
      context.handle(
        _isBundledMeta,
        isBundled.isAcceptableOrUnknown(data['is_bundled']!, _isBundledMeta),
      );
    }
    if (data.containsKey('bundled_with')) {
      context.handle(
        _bundledWithMeta,
        bundledWith.isAcceptableOrUnknown(
          data['bundled_with']!,
          _bundledWithMeta,
        ),
      );
    }
    if (data.containsKey('no_expiry')) {
      context.handle(
        _noExpiryMeta,
        noExpiry.isAcceptableOrUnknown(data['no_expiry']!, _noExpiryMeta),
      );
    }
    if (data.containsKey('quota_used')) {
      context.handle(
        _quotaUsedMeta,
        quotaUsed.isAcceptableOrUnknown(data['quota_used']!, _quotaUsedMeta),
      );
    }
    if (data.containsKey('quota_total')) {
      context.handle(
        _quotaTotalMeta,
        quotaTotal.isAcceptableOrUnknown(data['quota_total']!, _quotaTotalMeta),
      );
    }
    if (data.containsKey('quota_currency')) {
      context.handle(
        _quotaCurrencyMeta,
        quotaCurrency.isAcceptableOrUnknown(
          data['quota_currency']!,
          _quotaCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('local_updated_at')) {
      context.handle(
        _localUpdatedAtMeta,
        localUpdatedAt.isAcceptableOrUnknown(
          data['local_updated_at']!,
          _localUpdatedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_localUpdatedAtMeta);
    }
    if (data.containsKey('server_updated_at')) {
      context.handle(
        _serverUpdatedAtMeta,
        serverUpdatedAt.isAcceptableOrUnknown(
          data['server_updated_at']!,
          _serverUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SubscriptionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SubscriptionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      planName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plan_name'],
      )!,
      priceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}price_minor'],
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      ),
      cycleUnit: $SubscriptionsTable.$convertercycleUnit.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}cycle_unit'],
        )!,
      ),
      cycleCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cycle_count'],
      )!,
      anchorDate: $SubscriptionsTable.$converteranchorDate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}anchor_date'],
        )!,
      ),
      nextDueDate: $SubscriptionsTable.$converternextDueDate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}next_due_date'],
        )!,
      ),
      autoRenew: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}auto_renew'],
      )!,
      status: $SubscriptionsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      source: $SubscriptionsTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
      isBundled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_bundled'],
      )!,
      bundledWith: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bundled_with'],
      ),
      noExpiry: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}no_expiry'],
      )!,
      quotaUnit: $SubscriptionsTable.$converterquotaUnitn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}quota_unit'],
        ),
      ),
      quotaUsed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quota_used'],
      ),
      quotaTotal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quota_total'],
      ),
      quotaCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quota_currency'],
      ),
      manualFields: $SubscriptionsTable.$convertermanualFields.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}manual_fields'],
        )!,
      ),
      reminderOffsets: $SubscriptionsTable.$converterreminderOffsetsn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}reminder_offsets'],
        ),
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      localUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}local_updated_at'],
      )!,
      serverUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}server_updated_at'],
      ),
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $SubscriptionsTable createAlias(String alias) {
    return $SubscriptionsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CycleUnit, String, String> $convertercycleUnit =
      const EnumNameConverter<CycleUnit>(CycleUnit.values);
  static TypeConverter<LocalDate, String> $converteranchorDate =
      const LocalDateConverter();
  static TypeConverter<LocalDate, String> $converternextDueDate =
      const LocalDateConverter();
  static JsonTypeConverter2<SubscriptionStatus, String, String>
  $converterstatus = const EnumNameConverter<SubscriptionStatus>(
    SubscriptionStatus.values,
  );
  static JsonTypeConverter2<DataSource, String, String> $convertersource =
      const EnumNameConverter<DataSource>(DataSource.values);
  static TypeConverter<QuotaUnit, String> $converterquotaUnit =
      const QuotaUnitConverter();
  static TypeConverter<QuotaUnit?, String?> $converterquotaUnitn =
      NullAwareTypeConverter.wrap($converterquotaUnit);
  static TypeConverter<Set<String>, String> $convertermanualFields =
      const StringSetConverter();
  static TypeConverter<List<int>, String> $converterreminderOffsets =
      const IntListConverter();
  static TypeConverter<List<int>?, String?> $converterreminderOffsetsn =
      NullAwareTypeConverter.wrap($converterreminderOffsets);
}

class SubscriptionRow extends DataClass implements Insertable<SubscriptionRow> {
  final String id;
  final String? userId;
  final String accountId;
  final String planName;

  /// Minor units; null together with [currency] when unknown.
  final int? priceMinor;
  final String? currency;
  final CycleUnit cycleUnit;
  final int cycleCount;
  final LocalDate anchorDate;
  final LocalDate nextDueDate;
  final bool autoRenew;
  final SubscriptionStatus status;
  final DataSource source;

  /// V2: bundled/perk membership excluded from monthly spend totals (§3.2).
  final bool isBundled;

  /// V2: optional parent bundle label (max 100 chars, e.g. "88VIP").
  final String? bundledWith;

  /// V2: permanent / no-expiry plan (e.g. VPN expire=0 or prepaid balance).
  final bool noExpiry;

  /// V2: integer quota 4-tuple (`bytes` | `balance_minor` | `credits`).
  final QuotaUnit? quotaUnit;
  final int? quotaUsed;
  final int? quotaTotal;
  final String? quotaCurrency;
  final Set<String> manualFields;

  /// null = device-wide settings.
  final List<int>? reminderOffsets;
  final String? note;
  final DateTime localUpdatedAt;
  final DateTime? serverUpdatedAt;
  final DateTime? deletedAt;
  final bool dirty;
  final DateTime? syncedAt;
  const SubscriptionRow({
    required this.id,
    this.userId,
    required this.accountId,
    required this.planName,
    this.priceMinor,
    this.currency,
    required this.cycleUnit,
    required this.cycleCount,
    required this.anchorDate,
    required this.nextDueDate,
    required this.autoRenew,
    required this.status,
    required this.source,
    required this.isBundled,
    this.bundledWith,
    required this.noExpiry,
    this.quotaUnit,
    this.quotaUsed,
    this.quotaTotal,
    this.quotaCurrency,
    required this.manualFields,
    this.reminderOffsets,
    this.note,
    required this.localUpdatedAt,
    this.serverUpdatedAt,
    this.deletedAt,
    required this.dirty,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['account_id'] = Variable<String>(accountId);
    map['plan_name'] = Variable<String>(planName);
    if (!nullToAbsent || priceMinor != null) {
      map['price_minor'] = Variable<int>(priceMinor);
    }
    if (!nullToAbsent || currency != null) {
      map['currency'] = Variable<String>(currency);
    }
    {
      map['cycle_unit'] = Variable<String>(
        $SubscriptionsTable.$convertercycleUnit.toSql(cycleUnit),
      );
    }
    map['cycle_count'] = Variable<int>(cycleCount);
    {
      map['anchor_date'] = Variable<String>(
        $SubscriptionsTable.$converteranchorDate.toSql(anchorDate),
      );
    }
    {
      map['next_due_date'] = Variable<String>(
        $SubscriptionsTable.$converternextDueDate.toSql(nextDueDate),
      );
    }
    map['auto_renew'] = Variable<bool>(autoRenew);
    {
      map['status'] = Variable<String>(
        $SubscriptionsTable.$converterstatus.toSql(status),
      );
    }
    {
      map['source'] = Variable<String>(
        $SubscriptionsTable.$convertersource.toSql(source),
      );
    }
    map['is_bundled'] = Variable<bool>(isBundled);
    if (!nullToAbsent || bundledWith != null) {
      map['bundled_with'] = Variable<String>(bundledWith);
    }
    map['no_expiry'] = Variable<bool>(noExpiry);
    if (!nullToAbsent || quotaUnit != null) {
      map['quota_unit'] = Variable<String>(
        $SubscriptionsTable.$converterquotaUnitn.toSql(quotaUnit),
      );
    }
    if (!nullToAbsent || quotaUsed != null) {
      map['quota_used'] = Variable<int>(quotaUsed);
    }
    if (!nullToAbsent || quotaTotal != null) {
      map['quota_total'] = Variable<int>(quotaTotal);
    }
    if (!nullToAbsent || quotaCurrency != null) {
      map['quota_currency'] = Variable<String>(quotaCurrency);
    }
    {
      map['manual_fields'] = Variable<String>(
        $SubscriptionsTable.$convertermanualFields.toSql(manualFields),
      );
    }
    if (!nullToAbsent || reminderOffsets != null) {
      map['reminder_offsets'] = Variable<String>(
        $SubscriptionsTable.$converterreminderOffsetsn.toSql(reminderOffsets),
      );
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['local_updated_at'] = Variable<DateTime>(localUpdatedAt);
    if (!nullToAbsent || serverUpdatedAt != null) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt);
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['dirty'] = Variable<bool>(dirty);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    return map;
  }

  SubscriptionsCompanion toCompanion(bool nullToAbsent) {
    return SubscriptionsCompanion(
      id: Value(id),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      accountId: Value(accountId),
      planName: Value(planName),
      priceMinor: priceMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(priceMinor),
      currency: currency == null && nullToAbsent
          ? const Value.absent()
          : Value(currency),
      cycleUnit: Value(cycleUnit),
      cycleCount: Value(cycleCount),
      anchorDate: Value(anchorDate),
      nextDueDate: Value(nextDueDate),
      autoRenew: Value(autoRenew),
      status: Value(status),
      source: Value(source),
      isBundled: Value(isBundled),
      bundledWith: bundledWith == null && nullToAbsent
          ? const Value.absent()
          : Value(bundledWith),
      noExpiry: Value(noExpiry),
      quotaUnit: quotaUnit == null && nullToAbsent
          ? const Value.absent()
          : Value(quotaUnit),
      quotaUsed: quotaUsed == null && nullToAbsent
          ? const Value.absent()
          : Value(quotaUsed),
      quotaTotal: quotaTotal == null && nullToAbsent
          ? const Value.absent()
          : Value(quotaTotal),
      quotaCurrency: quotaCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(quotaCurrency),
      manualFields: Value(manualFields),
      reminderOffsets: reminderOffsets == null && nullToAbsent
          ? const Value.absent()
          : Value(reminderOffsets),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      localUpdatedAt: Value(localUpdatedAt),
      serverUpdatedAt: serverUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(serverUpdatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      dirty: Value(dirty),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory SubscriptionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SubscriptionRow(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String?>(json['userId']),
      accountId: serializer.fromJson<String>(json['accountId']),
      planName: serializer.fromJson<String>(json['planName']),
      priceMinor: serializer.fromJson<int?>(json['priceMinor']),
      currency: serializer.fromJson<String?>(json['currency']),
      cycleUnit: $SubscriptionsTable.$convertercycleUnit.fromJson(
        serializer.fromJson<String>(json['cycleUnit']),
      ),
      cycleCount: serializer.fromJson<int>(json['cycleCount']),
      anchorDate: serializer.fromJson<LocalDate>(json['anchorDate']),
      nextDueDate: serializer.fromJson<LocalDate>(json['nextDueDate']),
      autoRenew: serializer.fromJson<bool>(json['autoRenew']),
      status: $SubscriptionsTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      source: $SubscriptionsTable.$convertersource.fromJson(
        serializer.fromJson<String>(json['source']),
      ),
      isBundled: serializer.fromJson<bool>(json['isBundled']),
      bundledWith: serializer.fromJson<String?>(json['bundledWith']),
      noExpiry: serializer.fromJson<bool>(json['noExpiry']),
      quotaUnit: serializer.fromJson<QuotaUnit?>(json['quotaUnit']),
      quotaUsed: serializer.fromJson<int?>(json['quotaUsed']),
      quotaTotal: serializer.fromJson<int?>(json['quotaTotal']),
      quotaCurrency: serializer.fromJson<String?>(json['quotaCurrency']),
      manualFields: serializer.fromJson<Set<String>>(json['manualFields']),
      reminderOffsets: serializer.fromJson<List<int>?>(json['reminderOffsets']),
      note: serializer.fromJson<String?>(json['note']),
      localUpdatedAt: serializer.fromJson<DateTime>(json['localUpdatedAt']),
      serverUpdatedAt: serializer.fromJson<DateTime?>(json['serverUpdatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String?>(userId),
      'accountId': serializer.toJson<String>(accountId),
      'planName': serializer.toJson<String>(planName),
      'priceMinor': serializer.toJson<int?>(priceMinor),
      'currency': serializer.toJson<String?>(currency),
      'cycleUnit': serializer.toJson<String>(
        $SubscriptionsTable.$convertercycleUnit.toJson(cycleUnit),
      ),
      'cycleCount': serializer.toJson<int>(cycleCount),
      'anchorDate': serializer.toJson<LocalDate>(anchorDate),
      'nextDueDate': serializer.toJson<LocalDate>(nextDueDate),
      'autoRenew': serializer.toJson<bool>(autoRenew),
      'status': serializer.toJson<String>(
        $SubscriptionsTable.$converterstatus.toJson(status),
      ),
      'source': serializer.toJson<String>(
        $SubscriptionsTable.$convertersource.toJson(source),
      ),
      'isBundled': serializer.toJson<bool>(isBundled),
      'bundledWith': serializer.toJson<String?>(bundledWith),
      'noExpiry': serializer.toJson<bool>(noExpiry),
      'quotaUnit': serializer.toJson<QuotaUnit?>(quotaUnit),
      'quotaUsed': serializer.toJson<int?>(quotaUsed),
      'quotaTotal': serializer.toJson<int?>(quotaTotal),
      'quotaCurrency': serializer.toJson<String?>(quotaCurrency),
      'manualFields': serializer.toJson<Set<String>>(manualFields),
      'reminderOffsets': serializer.toJson<List<int>?>(reminderOffsets),
      'note': serializer.toJson<String?>(note),
      'localUpdatedAt': serializer.toJson<DateTime>(localUpdatedAt),
      'serverUpdatedAt': serializer.toJson<DateTime?>(serverUpdatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'dirty': serializer.toJson<bool>(dirty),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
    };
  }

  SubscriptionRow copyWith({
    String? id,
    Value<String?> userId = const Value.absent(),
    String? accountId,
    String? planName,
    Value<int?> priceMinor = const Value.absent(),
    Value<String?> currency = const Value.absent(),
    CycleUnit? cycleUnit,
    int? cycleCount,
    LocalDate? anchorDate,
    LocalDate? nextDueDate,
    bool? autoRenew,
    SubscriptionStatus? status,
    DataSource? source,
    bool? isBundled,
    Value<String?> bundledWith = const Value.absent(),
    bool? noExpiry,
    Value<QuotaUnit?> quotaUnit = const Value.absent(),
    Value<int?> quotaUsed = const Value.absent(),
    Value<int?> quotaTotal = const Value.absent(),
    Value<String?> quotaCurrency = const Value.absent(),
    Set<String>? manualFields,
    Value<List<int>?> reminderOffsets = const Value.absent(),
    Value<String?> note = const Value.absent(),
    DateTime? localUpdatedAt,
    Value<DateTime?> serverUpdatedAt = const Value.absent(),
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? dirty,
    Value<DateTime?> syncedAt = const Value.absent(),
  }) => SubscriptionRow(
    id: id ?? this.id,
    userId: userId.present ? userId.value : this.userId,
    accountId: accountId ?? this.accountId,
    planName: planName ?? this.planName,
    priceMinor: priceMinor.present ? priceMinor.value : this.priceMinor,
    currency: currency.present ? currency.value : this.currency,
    cycleUnit: cycleUnit ?? this.cycleUnit,
    cycleCount: cycleCount ?? this.cycleCount,
    anchorDate: anchorDate ?? this.anchorDate,
    nextDueDate: nextDueDate ?? this.nextDueDate,
    autoRenew: autoRenew ?? this.autoRenew,
    status: status ?? this.status,
    source: source ?? this.source,
    isBundled: isBundled ?? this.isBundled,
    bundledWith: bundledWith.present ? bundledWith.value : this.bundledWith,
    noExpiry: noExpiry ?? this.noExpiry,
    quotaUnit: quotaUnit.present ? quotaUnit.value : this.quotaUnit,
    quotaUsed: quotaUsed.present ? quotaUsed.value : this.quotaUsed,
    quotaTotal: quotaTotal.present ? quotaTotal.value : this.quotaTotal,
    quotaCurrency: quotaCurrency.present
        ? quotaCurrency.value
        : this.quotaCurrency,
    manualFields: manualFields ?? this.manualFields,
    reminderOffsets: reminderOffsets.present
        ? reminderOffsets.value
        : this.reminderOffsets,
    note: note.present ? note.value : this.note,
    localUpdatedAt: localUpdatedAt ?? this.localUpdatedAt,
    serverUpdatedAt: serverUpdatedAt.present
        ? serverUpdatedAt.value
        : this.serverUpdatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    dirty: dirty ?? this.dirty,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  SubscriptionRow copyWithCompanion(SubscriptionsCompanion data) {
    return SubscriptionRow(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      planName: data.planName.present ? data.planName.value : this.planName,
      priceMinor: data.priceMinor.present
          ? data.priceMinor.value
          : this.priceMinor,
      currency: data.currency.present ? data.currency.value : this.currency,
      cycleUnit: data.cycleUnit.present ? data.cycleUnit.value : this.cycleUnit,
      cycleCount: data.cycleCount.present
          ? data.cycleCount.value
          : this.cycleCount,
      anchorDate: data.anchorDate.present
          ? data.anchorDate.value
          : this.anchorDate,
      nextDueDate: data.nextDueDate.present
          ? data.nextDueDate.value
          : this.nextDueDate,
      autoRenew: data.autoRenew.present ? data.autoRenew.value : this.autoRenew,
      status: data.status.present ? data.status.value : this.status,
      source: data.source.present ? data.source.value : this.source,
      isBundled: data.isBundled.present ? data.isBundled.value : this.isBundled,
      bundledWith: data.bundledWith.present
          ? data.bundledWith.value
          : this.bundledWith,
      noExpiry: data.noExpiry.present ? data.noExpiry.value : this.noExpiry,
      quotaUnit: data.quotaUnit.present ? data.quotaUnit.value : this.quotaUnit,
      quotaUsed: data.quotaUsed.present ? data.quotaUsed.value : this.quotaUsed,
      quotaTotal: data.quotaTotal.present
          ? data.quotaTotal.value
          : this.quotaTotal,
      quotaCurrency: data.quotaCurrency.present
          ? data.quotaCurrency.value
          : this.quotaCurrency,
      manualFields: data.manualFields.present
          ? data.manualFields.value
          : this.manualFields,
      reminderOffsets: data.reminderOffsets.present
          ? data.reminderOffsets.value
          : this.reminderOffsets,
      note: data.note.present ? data.note.value : this.note,
      localUpdatedAt: data.localUpdatedAt.present
          ? data.localUpdatedAt.value
          : this.localUpdatedAt,
      serverUpdatedAt: data.serverUpdatedAt.present
          ? data.serverUpdatedAt.value
          : this.serverUpdatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SubscriptionRow(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('accountId: $accountId, ')
          ..write('planName: $planName, ')
          ..write('priceMinor: $priceMinor, ')
          ..write('currency: $currency, ')
          ..write('cycleUnit: $cycleUnit, ')
          ..write('cycleCount: $cycleCount, ')
          ..write('anchorDate: $anchorDate, ')
          ..write('nextDueDate: $nextDueDate, ')
          ..write('autoRenew: $autoRenew, ')
          ..write('status: $status, ')
          ..write('source: $source, ')
          ..write('isBundled: $isBundled, ')
          ..write('bundledWith: $bundledWith, ')
          ..write('noExpiry: $noExpiry, ')
          ..write('quotaUnit: $quotaUnit, ')
          ..write('quotaUsed: $quotaUsed, ')
          ..write('quotaTotal: $quotaTotal, ')
          ..write('quotaCurrency: $quotaCurrency, ')
          ..write('manualFields: $manualFields, ')
          ..write('reminderOffsets: $reminderOffsets, ')
          ..write('note: $note, ')
          ..write('localUpdatedAt: $localUpdatedAt, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    userId,
    accountId,
    planName,
    priceMinor,
    currency,
    cycleUnit,
    cycleCount,
    anchorDate,
    nextDueDate,
    autoRenew,
    status,
    source,
    isBundled,
    bundledWith,
    noExpiry,
    quotaUnit,
    quotaUsed,
    quotaTotal,
    quotaCurrency,
    manualFields,
    reminderOffsets,
    note,
    localUpdatedAt,
    serverUpdatedAt,
    deletedAt,
    dirty,
    syncedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SubscriptionRow &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.accountId == this.accountId &&
          other.planName == this.planName &&
          other.priceMinor == this.priceMinor &&
          other.currency == this.currency &&
          other.cycleUnit == this.cycleUnit &&
          other.cycleCount == this.cycleCount &&
          other.anchorDate == this.anchorDate &&
          other.nextDueDate == this.nextDueDate &&
          other.autoRenew == this.autoRenew &&
          other.status == this.status &&
          other.source == this.source &&
          other.isBundled == this.isBundled &&
          other.bundledWith == this.bundledWith &&
          other.noExpiry == this.noExpiry &&
          other.quotaUnit == this.quotaUnit &&
          other.quotaUsed == this.quotaUsed &&
          other.quotaTotal == this.quotaTotal &&
          other.quotaCurrency == this.quotaCurrency &&
          other.manualFields == this.manualFields &&
          other.reminderOffsets == this.reminderOffsets &&
          other.note == this.note &&
          other.localUpdatedAt == this.localUpdatedAt &&
          other.serverUpdatedAt == this.serverUpdatedAt &&
          other.deletedAt == this.deletedAt &&
          other.dirty == this.dirty &&
          other.syncedAt == this.syncedAt);
}

class SubscriptionsCompanion extends UpdateCompanion<SubscriptionRow> {
  final Value<String> id;
  final Value<String?> userId;
  final Value<String> accountId;
  final Value<String> planName;
  final Value<int?> priceMinor;
  final Value<String?> currency;
  final Value<CycleUnit> cycleUnit;
  final Value<int> cycleCount;
  final Value<LocalDate> anchorDate;
  final Value<LocalDate> nextDueDate;
  final Value<bool> autoRenew;
  final Value<SubscriptionStatus> status;
  final Value<DataSource> source;
  final Value<bool> isBundled;
  final Value<String?> bundledWith;
  final Value<bool> noExpiry;
  final Value<QuotaUnit?> quotaUnit;
  final Value<int?> quotaUsed;
  final Value<int?> quotaTotal;
  final Value<String?> quotaCurrency;
  final Value<Set<String>> manualFields;
  final Value<List<int>?> reminderOffsets;
  final Value<String?> note;
  final Value<DateTime> localUpdatedAt;
  final Value<DateTime?> serverUpdatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> dirty;
  final Value<DateTime?> syncedAt;
  final Value<int> rowid;
  const SubscriptionsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.planName = const Value.absent(),
    this.priceMinor = const Value.absent(),
    this.currency = const Value.absent(),
    this.cycleUnit = const Value.absent(),
    this.cycleCount = const Value.absent(),
    this.anchorDate = const Value.absent(),
    this.nextDueDate = const Value.absent(),
    this.autoRenew = const Value.absent(),
    this.status = const Value.absent(),
    this.source = const Value.absent(),
    this.isBundled = const Value.absent(),
    this.bundledWith = const Value.absent(),
    this.noExpiry = const Value.absent(),
    this.quotaUnit = const Value.absent(),
    this.quotaUsed = const Value.absent(),
    this.quotaTotal = const Value.absent(),
    this.quotaCurrency = const Value.absent(),
    this.manualFields = const Value.absent(),
    this.reminderOffsets = const Value.absent(),
    this.note = const Value.absent(),
    this.localUpdatedAt = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SubscriptionsCompanion.insert({
    required String id,
    this.userId = const Value.absent(),
    required String accountId,
    this.planName = const Value.absent(),
    this.priceMinor = const Value.absent(),
    this.currency = const Value.absent(),
    required CycleUnit cycleUnit,
    this.cycleCount = const Value.absent(),
    required LocalDate anchorDate,
    required LocalDate nextDueDate,
    this.autoRenew = const Value.absent(),
    this.status = const Value.absent(),
    this.source = const Value.absent(),
    this.isBundled = const Value.absent(),
    this.bundledWith = const Value.absent(),
    this.noExpiry = const Value.absent(),
    this.quotaUnit = const Value.absent(),
    this.quotaUsed = const Value.absent(),
    this.quotaTotal = const Value.absent(),
    this.quotaCurrency = const Value.absent(),
    this.manualFields = const Value.absent(),
    this.reminderOffsets = const Value.absent(),
    this.note = const Value.absent(),
    required DateTime localUpdatedAt,
    this.serverUpdatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       cycleUnit = Value(cycleUnit),
       anchorDate = Value(anchorDate),
       nextDueDate = Value(nextDueDate),
       localUpdatedAt = Value(localUpdatedAt);
  static Insertable<SubscriptionRow> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? accountId,
    Expression<String>? planName,
    Expression<int>? priceMinor,
    Expression<String>? currency,
    Expression<String>? cycleUnit,
    Expression<int>? cycleCount,
    Expression<String>? anchorDate,
    Expression<String>? nextDueDate,
    Expression<bool>? autoRenew,
    Expression<String>? status,
    Expression<String>? source,
    Expression<bool>? isBundled,
    Expression<String>? bundledWith,
    Expression<bool>? noExpiry,
    Expression<String>? quotaUnit,
    Expression<int>? quotaUsed,
    Expression<int>? quotaTotal,
    Expression<String>? quotaCurrency,
    Expression<String>? manualFields,
    Expression<String>? reminderOffsets,
    Expression<String>? note,
    Expression<DateTime>? localUpdatedAt,
    Expression<DateTime>? serverUpdatedAt,
    Expression<DateTime>? deletedAt,
    Expression<bool>? dirty,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (accountId != null) 'account_id': accountId,
      if (planName != null) 'plan_name': planName,
      if (priceMinor != null) 'price_minor': priceMinor,
      if (currency != null) 'currency': currency,
      if (cycleUnit != null) 'cycle_unit': cycleUnit,
      if (cycleCount != null) 'cycle_count': cycleCount,
      if (anchorDate != null) 'anchor_date': anchorDate,
      if (nextDueDate != null) 'next_due_date': nextDueDate,
      if (autoRenew != null) 'auto_renew': autoRenew,
      if (status != null) 'status': status,
      if (source != null) 'source': source,
      if (isBundled != null) 'is_bundled': isBundled,
      if (bundledWith != null) 'bundled_with': bundledWith,
      if (noExpiry != null) 'no_expiry': noExpiry,
      if (quotaUnit != null) 'quota_unit': quotaUnit,
      if (quotaUsed != null) 'quota_used': quotaUsed,
      if (quotaTotal != null) 'quota_total': quotaTotal,
      if (quotaCurrency != null) 'quota_currency': quotaCurrency,
      if (manualFields != null) 'manual_fields': manualFields,
      if (reminderOffsets != null) 'reminder_offsets': reminderOffsets,
      if (note != null) 'note': note,
      if (localUpdatedAt != null) 'local_updated_at': localUpdatedAt,
      if (serverUpdatedAt != null) 'server_updated_at': serverUpdatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (dirty != null) 'dirty': dirty,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SubscriptionsCompanion copyWith({
    Value<String>? id,
    Value<String?>? userId,
    Value<String>? accountId,
    Value<String>? planName,
    Value<int?>? priceMinor,
    Value<String?>? currency,
    Value<CycleUnit>? cycleUnit,
    Value<int>? cycleCount,
    Value<LocalDate>? anchorDate,
    Value<LocalDate>? nextDueDate,
    Value<bool>? autoRenew,
    Value<SubscriptionStatus>? status,
    Value<DataSource>? source,
    Value<bool>? isBundled,
    Value<String?>? bundledWith,
    Value<bool>? noExpiry,
    Value<QuotaUnit?>? quotaUnit,
    Value<int?>? quotaUsed,
    Value<int?>? quotaTotal,
    Value<String?>? quotaCurrency,
    Value<Set<String>>? manualFields,
    Value<List<int>?>? reminderOffsets,
    Value<String?>? note,
    Value<DateTime>? localUpdatedAt,
    Value<DateTime?>? serverUpdatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? dirty,
    Value<DateTime?>? syncedAt,
    Value<int>? rowid,
  }) {
    return SubscriptionsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      accountId: accountId ?? this.accountId,
      planName: planName ?? this.planName,
      priceMinor: priceMinor ?? this.priceMinor,
      currency: currency ?? this.currency,
      cycleUnit: cycleUnit ?? this.cycleUnit,
      cycleCount: cycleCount ?? this.cycleCount,
      anchorDate: anchorDate ?? this.anchorDate,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      autoRenew: autoRenew ?? this.autoRenew,
      status: status ?? this.status,
      source: source ?? this.source,
      isBundled: isBundled ?? this.isBundled,
      bundledWith: bundledWith ?? this.bundledWith,
      noExpiry: noExpiry ?? this.noExpiry,
      quotaUnit: quotaUnit ?? this.quotaUnit,
      quotaUsed: quotaUsed ?? this.quotaUsed,
      quotaTotal: quotaTotal ?? this.quotaTotal,
      quotaCurrency: quotaCurrency ?? this.quotaCurrency,
      manualFields: manualFields ?? this.manualFields,
      reminderOffsets: reminderOffsets ?? this.reminderOffsets,
      note: note ?? this.note,
      localUpdatedAt: localUpdatedAt ?? this.localUpdatedAt,
      serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      dirty: dirty ?? this.dirty,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (planName.present) {
      map['plan_name'] = Variable<String>(planName.value);
    }
    if (priceMinor.present) {
      map['price_minor'] = Variable<int>(priceMinor.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (cycleUnit.present) {
      map['cycle_unit'] = Variable<String>(
        $SubscriptionsTable.$convertercycleUnit.toSql(cycleUnit.value),
      );
    }
    if (cycleCount.present) {
      map['cycle_count'] = Variable<int>(cycleCount.value);
    }
    if (anchorDate.present) {
      map['anchor_date'] = Variable<String>(
        $SubscriptionsTable.$converteranchorDate.toSql(anchorDate.value),
      );
    }
    if (nextDueDate.present) {
      map['next_due_date'] = Variable<String>(
        $SubscriptionsTable.$converternextDueDate.toSql(nextDueDate.value),
      );
    }
    if (autoRenew.present) {
      map['auto_renew'] = Variable<bool>(autoRenew.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $SubscriptionsTable.$converterstatus.toSql(status.value),
      );
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $SubscriptionsTable.$convertersource.toSql(source.value),
      );
    }
    if (isBundled.present) {
      map['is_bundled'] = Variable<bool>(isBundled.value);
    }
    if (bundledWith.present) {
      map['bundled_with'] = Variable<String>(bundledWith.value);
    }
    if (noExpiry.present) {
      map['no_expiry'] = Variable<bool>(noExpiry.value);
    }
    if (quotaUnit.present) {
      map['quota_unit'] = Variable<String>(
        $SubscriptionsTable.$converterquotaUnitn.toSql(quotaUnit.value),
      );
    }
    if (quotaUsed.present) {
      map['quota_used'] = Variable<int>(quotaUsed.value);
    }
    if (quotaTotal.present) {
      map['quota_total'] = Variable<int>(quotaTotal.value);
    }
    if (quotaCurrency.present) {
      map['quota_currency'] = Variable<String>(quotaCurrency.value);
    }
    if (manualFields.present) {
      map['manual_fields'] = Variable<String>(
        $SubscriptionsTable.$convertermanualFields.toSql(manualFields.value),
      );
    }
    if (reminderOffsets.present) {
      map['reminder_offsets'] = Variable<String>(
        $SubscriptionsTable.$converterreminderOffsetsn.toSql(
          reminderOffsets.value,
        ),
      );
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (localUpdatedAt.present) {
      map['local_updated_at'] = Variable<DateTime>(localUpdatedAt.value);
    }
    if (serverUpdatedAt.present) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SubscriptionsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('accountId: $accountId, ')
          ..write('planName: $planName, ')
          ..write('priceMinor: $priceMinor, ')
          ..write('currency: $currency, ')
          ..write('cycleUnit: $cycleUnit, ')
          ..write('cycleCount: $cycleCount, ')
          ..write('anchorDate: $anchorDate, ')
          ..write('nextDueDate: $nextDueDate, ')
          ..write('autoRenew: $autoRenew, ')
          ..write('status: $status, ')
          ..write('source: $source, ')
          ..write('isBundled: $isBundled, ')
          ..write('bundledWith: $bundledWith, ')
          ..write('noExpiry: $noExpiry, ')
          ..write('quotaUnit: $quotaUnit, ')
          ..write('quotaUsed: $quotaUsed, ')
          ..write('quotaTotal: $quotaTotal, ')
          ..write('quotaCurrency: $quotaCurrency, ')
          ..write('manualFields: $manualFields, ')
          ..write('reminderOffsets: $reminderOffsets, ')
          ..write('note: $note, ')
          ..write('localUpdatedAt: $localUpdatedAt, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('dirty: $dirty, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DeviceSettingsTable extends DeviceSettings
    with TableInfo<$DeviceSettingsTable, DeviceSettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeviceSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'device_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeviceSettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  DeviceSettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeviceSettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $DeviceSettingsTable createAlias(String alias) {
    return $DeviceSettingsTable(attachedDatabase, alias);
  }
}

class DeviceSettingRow extends DataClass
    implements Insertable<DeviceSettingRow> {
  final String key;
  final String value;
  const DeviceSettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  DeviceSettingsCompanion toCompanion(bool nullToAbsent) {
    return DeviceSettingsCompanion(key: Value(key), value: Value(value));
  }

  factory DeviceSettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeviceSettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  DeviceSettingRow copyWith({String? key, String? value}) =>
      DeviceSettingRow(key: key ?? this.key, value: value ?? this.value);
  DeviceSettingRow copyWithCompanion(DeviceSettingsCompanion data) {
    return DeviceSettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeviceSettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeviceSettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class DeviceSettingsCompanion extends UpdateCompanion<DeviceSettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const DeviceSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DeviceSettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<DeviceSettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DeviceSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return DeviceSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeviceSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CustomPlatformsTable customPlatforms = $CustomPlatformsTable(
    this,
  );
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $SubscriptionsTable subscriptions = $SubscriptionsTable(this);
  late final $DeviceSettingsTable deviceSettings = $DeviceSettingsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    customPlatforms,
    accounts,
    subscriptions,
    deviceSettings,
  ];
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$CustomPlatformsTableCreateCompanionBuilder =
    CustomPlatformsCompanion Function({
      required String id,
      Value<String?> userId,
      required String name,
      Value<String?> monogram,
      Value<String?> iconEmoji,
      Value<String?> homepageUrl,
      Value<PlatformCategory> category,
      Value<ReadChannel?> readChannel,
      Value<String?> localIconPath,
      required DateTime localUpdatedAt,
      Value<DateTime?> serverUpdatedAt,
      Value<DateTime?> deletedAt,
      Value<bool> dirty,
      Value<DateTime?> syncedAt,
      Value<int> rowid,
    });
typedef $$CustomPlatformsTableUpdateCompanionBuilder =
    CustomPlatformsCompanion Function({
      Value<String> id,
      Value<String?> userId,
      Value<String> name,
      Value<String?> monogram,
      Value<String?> iconEmoji,
      Value<String?> homepageUrl,
      Value<PlatformCategory> category,
      Value<ReadChannel?> readChannel,
      Value<String?> localIconPath,
      Value<DateTime> localUpdatedAt,
      Value<DateTime?> serverUpdatedAt,
      Value<DateTime?> deletedAt,
      Value<bool> dirty,
      Value<DateTime?> syncedAt,
      Value<int> rowid,
    });

class $$CustomPlatformsTableFilterComposer
    extends Composer<_$AppDatabase, $CustomPlatformsTable> {
  $$CustomPlatformsTableFilterComposer({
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

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get monogram => $composableBuilder(
    column: $table.monogram,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconEmoji => $composableBuilder(
    column: $table.iconEmoji,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get homepageUrl => $composableBuilder(
    column: $table.homepageUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PlatformCategory, PlatformCategory, String>
  get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<ReadChannel?, ReadChannel, String>
  get readChannel => $composableBuilder(
    column: $table.readChannel,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get localIconPath => $composableBuilder(
    column: $table.localIconPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get localUpdatedAt => $composableBuilder(
    column: $table.localUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CustomPlatformsTableOrderingComposer
    extends Composer<_$AppDatabase, $CustomPlatformsTable> {
  $$CustomPlatformsTableOrderingComposer({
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

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get monogram => $composableBuilder(
    column: $table.monogram,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconEmoji => $composableBuilder(
    column: $table.iconEmoji,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get homepageUrl => $composableBuilder(
    column: $table.homepageUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get readChannel => $composableBuilder(
    column: $table.readChannel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localIconPath => $composableBuilder(
    column: $table.localIconPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get localUpdatedAt => $composableBuilder(
    column: $table.localUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CustomPlatformsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CustomPlatformsTable> {
  $$CustomPlatformsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get monogram =>
      $composableBuilder(column: $table.monogram, builder: (column) => column);

  GeneratedColumn<String> get iconEmoji =>
      $composableBuilder(column: $table.iconEmoji, builder: (column) => column);

  GeneratedColumn<String> get homepageUrl => $composableBuilder(
    column: $table.homepageUrl,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<PlatformCategory, String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ReadChannel?, String> get readChannel =>
      $composableBuilder(
        column: $table.readChannel,
        builder: (column) => column,
      );

  GeneratedColumn<String> get localIconPath => $composableBuilder(
    column: $table.localIconPath,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get localUpdatedAt => $composableBuilder(
    column: $table.localUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$CustomPlatformsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CustomPlatformsTable,
          CustomPlatformRow,
          $$CustomPlatformsTableFilterComposer,
          $$CustomPlatformsTableOrderingComposer,
          $$CustomPlatformsTableAnnotationComposer,
          $$CustomPlatformsTableCreateCompanionBuilder,
          $$CustomPlatformsTableUpdateCompanionBuilder,
          (
            CustomPlatformRow,
            BaseReferences<
              _$AppDatabase,
              $CustomPlatformsTable,
              CustomPlatformRow
            >,
          ),
          CustomPlatformRow,
          PrefetchHooks Function()
        > {
  $$CustomPlatformsTableTableManager(
    _$AppDatabase db,
    $CustomPlatformsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomPlatformsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomPlatformsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomPlatformsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> monogram = const Value.absent(),
                Value<String?> iconEmoji = const Value.absent(),
                Value<String?> homepageUrl = const Value.absent(),
                Value<PlatformCategory> category = const Value.absent(),
                Value<ReadChannel?> readChannel = const Value.absent(),
                Value<String?> localIconPath = const Value.absent(),
                Value<DateTime> localUpdatedAt = const Value.absent(),
                Value<DateTime?> serverUpdatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomPlatformsCompanion(
                id: id,
                userId: userId,
                name: name,
                monogram: monogram,
                iconEmoji: iconEmoji,
                homepageUrl: homepageUrl,
                category: category,
                readChannel: readChannel,
                localIconPath: localIconPath,
                localUpdatedAt: localUpdatedAt,
                serverUpdatedAt: serverUpdatedAt,
                deletedAt: deletedAt,
                dirty: dirty,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> userId = const Value.absent(),
                required String name,
                Value<String?> monogram = const Value.absent(),
                Value<String?> iconEmoji = const Value.absent(),
                Value<String?> homepageUrl = const Value.absent(),
                Value<PlatformCategory> category = const Value.absent(),
                Value<ReadChannel?> readChannel = const Value.absent(),
                Value<String?> localIconPath = const Value.absent(),
                required DateTime localUpdatedAt,
                Value<DateTime?> serverUpdatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomPlatformsCompanion.insert(
                id: id,
                userId: userId,
                name: name,
                monogram: monogram,
                iconEmoji: iconEmoji,
                homepageUrl: homepageUrl,
                category: category,
                readChannel: readChannel,
                localIconPath: localIconPath,
                localUpdatedAt: localUpdatedAt,
                serverUpdatedAt: serverUpdatedAt,
                deletedAt: deletedAt,
                dirty: dirty,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CustomPlatformsTable, CustomPlatformRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CustomPlatformsTable,
                    CustomPlatformRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CustomPlatformsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CustomPlatformsTable,
      CustomPlatformRow,
      $$CustomPlatformsTableFilterComposer,
      $$CustomPlatformsTableOrderingComposer,
      $$CustomPlatformsTableAnnotationComposer,
      $$CustomPlatformsTableCreateCompanionBuilder,
      $$CustomPlatformsTableUpdateCompanionBuilder,
      (
        CustomPlatformRow,
        BaseReferences<_$AppDatabase, $CustomPlatformsTable, CustomPlatformRow>,
      ),
      CustomPlatformRow,
      PrefetchHooks Function()
    >;
typedef $$AccountsTableCreateCompanionBuilder = AccountsCompanion Function({
  required String id,
  Value<String?> userId,
  required String platformId,
  required String label,
  Value<String?> note,
  required String sessionKey,
  Value<DateTime?> lastReadAt,
  Value<ReadStatus> readStatus,
  required DateTime localUpdatedAt,
  Value<DateTime?> serverUpdatedAt,
  Value<DateTime?> deletedAt,
  Value<bool> dirty,
  Value<DateTime?> syncedAt,
  Value<int> rowid,
});
typedef $$AccountsTableUpdateCompanionBuilder = AccountsCompanion Function({
  Value<String> id,
  Value<String?> userId,
  Value<String> platformId,
  Value<String> label,
  Value<String?> note,
  Value<String> sessionKey,
  Value<DateTime?> lastReadAt,
  Value<ReadStatus> readStatus,
  Value<DateTime> localUpdatedAt,
  Value<DateTime?> serverUpdatedAt,
  Value<DateTime?> deletedAt,
  Value<bool> dirty,
  Value<DateTime?> syncedAt,
  Value<int> rowid,
});

final class $$AccountsTableReferences
    extends BaseReferences<_$AppDatabase, $AccountsTable, AccountRow> {
  $$AccountsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$SubscriptionsTable, List<SubscriptionRow>>
  _subscriptionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.subscriptions,
    aliasName: 'accounts__id__subscriptions__account_id',
  );

  $$SubscriptionsTableProcessedTableManager get subscriptionsRefs {
    final manager = $$SubscriptionsTableTableManager(
      $_db,
      $_db.subscriptions,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_subscriptionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$AccountsTableFilterComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableFilterComposer({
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

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get platformId => $composableBuilder(
    column: $table.platformId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionKey => $composableBuilder(
    column: $table.sessionKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastReadAt => $composableBuilder(
    column: $table.lastReadAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ReadStatus, ReadStatus, String>
  get readStatus => $composableBuilder(
    column: $table.readStatus,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get localUpdatedAt => $composableBuilder(
    column: $table.localUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> subscriptionsRefs(
    Expression<bool> Function($$SubscriptionsTableFilterComposer f) f,
  ) {
    final $$SubscriptionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.subscriptions,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SubscriptionsTableFilterComposer(
            $db: $db,
            $table: $db.subscriptions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AccountsTableOrderingComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableOrderingComposer({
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

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get platformId => $composableBuilder(
    column: $table.platformId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionKey => $composableBuilder(
    column: $table.sessionKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastReadAt => $composableBuilder(
    column: $table.lastReadAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get readStatus => $composableBuilder(
    column: $table.readStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get localUpdatedAt => $composableBuilder(
    column: $table.localUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AccountsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get platformId => $composableBuilder(
    column: $table.platformId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get sessionKey => $composableBuilder(
    column: $table.sessionKey,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastReadAt => $composableBuilder(
    column: $table.lastReadAt,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<ReadStatus, String> get readStatus =>
      $composableBuilder(
        column: $table.readStatus,
        builder: (column) => column,
      );

  GeneratedColumn<DateTime> get localUpdatedAt => $composableBuilder(
    column: $table.localUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  Expression<T> subscriptionsRefs<T extends Object>(
    Expression<T> Function($$SubscriptionsTableAnnotationComposer a) f,
  ) {
    final $$SubscriptionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.subscriptions,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SubscriptionsTableAnnotationComposer(
            $db: $db,
            $table: $db.subscriptions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AccountsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AccountsTable,
          AccountRow,
          $$AccountsTableFilterComposer,
          $$AccountsTableOrderingComposer,
          $$AccountsTableAnnotationComposer,
          $$AccountsTableCreateCompanionBuilder,
          $$AccountsTableUpdateCompanionBuilder,
          (AccountRow, $$AccountsTableReferences),
          AccountRow,
          PrefetchHooks Function({bool subscriptionsRefs})
        > {
  $$AccountsTableTableManager(_$AppDatabase db, $AccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<String> platformId = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> sessionKey = const Value.absent(),
                Value<DateTime?> lastReadAt = const Value.absent(),
                Value<ReadStatus> readStatus = const Value.absent(),
                Value<DateTime> localUpdatedAt = const Value.absent(),
                Value<DateTime?> serverUpdatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion(
                id: id,
                userId: userId,
                platformId: platformId,
                label: label,
                note: note,
                sessionKey: sessionKey,
                lastReadAt: lastReadAt,
                readStatus: readStatus,
                localUpdatedAt: localUpdatedAt,
                serverUpdatedAt: serverUpdatedAt,
                deletedAt: deletedAt,
                dirty: dirty,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> userId = const Value.absent(),
                required String platformId,
                required String label,
                Value<String?> note = const Value.absent(),
                required String sessionKey,
                Value<DateTime?> lastReadAt = const Value.absent(),
                Value<ReadStatus> readStatus = const Value.absent(),
                required DateTime localUpdatedAt,
                Value<DateTime?> serverUpdatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion.insert(
                id: id,
                userId: userId,
                platformId: platformId,
                label: label,
                note: note,
                sessionKey: sessionKey,
                lastReadAt: lastReadAt,
                readStatus: readStatus,
                localUpdatedAt: localUpdatedAt,
                serverUpdatedAt: serverUpdatedAt,
                deletedAt: deletedAt,
                dirty: dirty,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AccountsTable, AccountRow>(table),
                  $$AccountsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({subscriptionsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (subscriptionsRefs) db.subscriptions,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (subscriptionsRefs)
                    await $_getPrefetchedDataByColumns<
                      AccountRow,
                      $AccountsTable,
                      SubscriptionRow,
                      $SubscriptionsTable
                    >(
                      currentTable: table,
                      referencedTable: $$AccountsTableReferences
                          ._subscriptionsRefsTable(db),
                      managerFromTypedResult: (p0) => $$AccountsTableReferences(
                        db,
                        table,
                        p0,
                      ).subscriptionsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'account_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$AccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AccountsTable,
      AccountRow,
      $$AccountsTableFilterComposer,
      $$AccountsTableOrderingComposer,
      $$AccountsTableAnnotationComposer,
      $$AccountsTableCreateCompanionBuilder,
      $$AccountsTableUpdateCompanionBuilder,
      (AccountRow, $$AccountsTableReferences),
      AccountRow,
      PrefetchHooks Function({bool subscriptionsRefs})
    >;
typedef $$SubscriptionsTableCreateCompanionBuilder =
    SubscriptionsCompanion Function({
      required String id,
      Value<String?> userId,
      required String accountId,
      Value<String> planName,
      Value<int?> priceMinor,
      Value<String?> currency,
      required CycleUnit cycleUnit,
      Value<int> cycleCount,
      required LocalDate anchorDate,
      required LocalDate nextDueDate,
      Value<bool> autoRenew,
      Value<SubscriptionStatus> status,
      Value<DataSource> source,
      Value<bool> isBundled,
      Value<String?> bundledWith,
      Value<bool> noExpiry,
      Value<QuotaUnit?> quotaUnit,
      Value<int?> quotaUsed,
      Value<int?> quotaTotal,
      Value<String?> quotaCurrency,
      Value<Set<String>> manualFields,
      Value<List<int>?> reminderOffsets,
      Value<String?> note,
      required DateTime localUpdatedAt,
      Value<DateTime?> serverUpdatedAt,
      Value<DateTime?> deletedAt,
      Value<bool> dirty,
      Value<DateTime?> syncedAt,
      Value<int> rowid,
    });
typedef $$SubscriptionsTableUpdateCompanionBuilder =
    SubscriptionsCompanion Function({
      Value<String> id,
      Value<String?> userId,
      Value<String> accountId,
      Value<String> planName,
      Value<int?> priceMinor,
      Value<String?> currency,
      Value<CycleUnit> cycleUnit,
      Value<int> cycleCount,
      Value<LocalDate> anchorDate,
      Value<LocalDate> nextDueDate,
      Value<bool> autoRenew,
      Value<SubscriptionStatus> status,
      Value<DataSource> source,
      Value<bool> isBundled,
      Value<String?> bundledWith,
      Value<bool> noExpiry,
      Value<QuotaUnit?> quotaUnit,
      Value<int?> quotaUsed,
      Value<int?> quotaTotal,
      Value<String?> quotaCurrency,
      Value<Set<String>> manualFields,
      Value<List<int>?> reminderOffsets,
      Value<String?> note,
      Value<DateTime> localUpdatedAt,
      Value<DateTime?> serverUpdatedAt,
      Value<DateTime?> deletedAt,
      Value<bool> dirty,
      Value<DateTime?> syncedAt,
      Value<int> rowid,
    });

final class $$SubscriptionsTableReferences
    extends
        BaseReferences<_$AppDatabase, $SubscriptionsTable, SubscriptionRow> {
  $$SubscriptionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('subscriptions__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SubscriptionsTableFilterComposer
    extends Composer<_$AppDatabase, $SubscriptionsTable> {
  $$SubscriptionsTableFilterComposer({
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

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get planName => $composableBuilder(
    column: $table.planName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priceMinor => $composableBuilder(
    column: $table.priceMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CycleUnit, CycleUnit, String> get cycleUnit =>
      $composableBuilder(
        column: $table.cycleUnit,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get cycleCount => $composableBuilder(
    column: $table.cycleCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<LocalDate, LocalDate, String> get anchorDate =>
      $composableBuilder(
        column: $table.anchorDate,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<LocalDate, LocalDate, String>
  get nextDueDate => $composableBuilder(
    column: $table.nextDueDate,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get autoRenew => $composableBuilder(
    column: $table.autoRenew,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SubscriptionStatus, SubscriptionStatus, String>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<DataSource, DataSource, String> get source =>
      $composableBuilder(
        column: $table.source,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get isBundled => $composableBuilder(
    column: $table.isBundled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bundledWith => $composableBuilder(
    column: $table.bundledWith,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get noExpiry => $composableBuilder(
    column: $table.noExpiry,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<QuotaUnit?, QuotaUnit, String> get quotaUnit =>
      $composableBuilder(
        column: $table.quotaUnit,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get quotaUsed => $composableBuilder(
    column: $table.quotaUsed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quotaTotal => $composableBuilder(
    column: $table.quotaTotal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get quotaCurrency => $composableBuilder(
    column: $table.quotaCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Set<String>, Set<String>, String>
  get manualFields => $composableBuilder(
    column: $table.manualFields,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<List<int>?, List<int>, String>
  get reminderOffsets => $composableBuilder(
    column: $table.reminderOffsets,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get localUpdatedAt => $composableBuilder(
    column: $table.localUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SubscriptionsTableOrderingComposer
    extends Composer<_$AppDatabase, $SubscriptionsTable> {
  $$SubscriptionsTableOrderingComposer({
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

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get planName => $composableBuilder(
    column: $table.planName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priceMinor => $composableBuilder(
    column: $table.priceMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cycleUnit => $composableBuilder(
    column: $table.cycleUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cycleCount => $composableBuilder(
    column: $table.cycleCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get anchorDate => $composableBuilder(
    column: $table.anchorDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nextDueDate => $composableBuilder(
    column: $table.nextDueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get autoRenew => $composableBuilder(
    column: $table.autoRenew,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isBundled => $composableBuilder(
    column: $table.isBundled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bundledWith => $composableBuilder(
    column: $table.bundledWith,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get noExpiry => $composableBuilder(
    column: $table.noExpiry,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quotaUnit => $composableBuilder(
    column: $table.quotaUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quotaUsed => $composableBuilder(
    column: $table.quotaUsed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quotaTotal => $composableBuilder(
    column: $table.quotaTotal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quotaCurrency => $composableBuilder(
    column: $table.quotaCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get manualFields => $composableBuilder(
    column: $table.manualFields,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reminderOffsets => $composableBuilder(
    column: $table.reminderOffsets,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get localUpdatedAt => $composableBuilder(
    column: $table.localUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SubscriptionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SubscriptionsTable> {
  $$SubscriptionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get planName =>
      $composableBuilder(column: $table.planName, builder: (column) => column);

  GeneratedColumn<int> get priceMinor => $composableBuilder(
    column: $table.priceMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CycleUnit, String> get cycleUnit =>
      $composableBuilder(column: $table.cycleUnit, builder: (column) => column);

  GeneratedColumn<int> get cycleCount => $composableBuilder(
    column: $table.cycleCount,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<LocalDate, String> get anchorDate =>
      $composableBuilder(
        column: $table.anchorDate,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<LocalDate, String> get nextDueDate =>
      $composableBuilder(
        column: $table.nextDueDate,
        builder: (column) => column,
      );

  GeneratedColumn<bool> get autoRenew =>
      $composableBuilder(column: $table.autoRenew, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SubscriptionStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DataSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<bool> get isBundled =>
      $composableBuilder(column: $table.isBundled, builder: (column) => column);

  GeneratedColumn<String> get bundledWith => $composableBuilder(
    column: $table.bundledWith,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get noExpiry =>
      $composableBuilder(column: $table.noExpiry, builder: (column) => column);

  GeneratedColumnWithTypeConverter<QuotaUnit?, String> get quotaUnit =>
      $composableBuilder(column: $table.quotaUnit, builder: (column) => column);

  GeneratedColumn<int> get quotaUsed =>
      $composableBuilder(column: $table.quotaUsed, builder: (column) => column);

  GeneratedColumn<int> get quotaTotal => $composableBuilder(
    column: $table.quotaTotal,
    builder: (column) => column,
  );

  GeneratedColumn<String> get quotaCurrency => $composableBuilder(
    column: $table.quotaCurrency,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<Set<String>, String> get manualFields =>
      $composableBuilder(
        column: $table.manualFields,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<List<int>?, String> get reminderOffsets =>
      $composableBuilder(
        column: $table.reminderOffsets,
        builder: (column) => column,
      );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get localUpdatedAt => $composableBuilder(
    column: $table.localUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SubscriptionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SubscriptionsTable,
          SubscriptionRow,
          $$SubscriptionsTableFilterComposer,
          $$SubscriptionsTableOrderingComposer,
          $$SubscriptionsTableAnnotationComposer,
          $$SubscriptionsTableCreateCompanionBuilder,
          $$SubscriptionsTableUpdateCompanionBuilder,
          (SubscriptionRow, $$SubscriptionsTableReferences),
          SubscriptionRow,
          PrefetchHooks Function({bool accountId})
        > {
  $$SubscriptionsTableTableManager(_$AppDatabase db, $SubscriptionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SubscriptionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SubscriptionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SubscriptionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> planName = const Value.absent(),
                Value<int?> priceMinor = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                Value<CycleUnit> cycleUnit = const Value.absent(),
                Value<int> cycleCount = const Value.absent(),
                Value<LocalDate> anchorDate = const Value.absent(),
                Value<LocalDate> nextDueDate = const Value.absent(),
                Value<bool> autoRenew = const Value.absent(),
                Value<SubscriptionStatus> status = const Value.absent(),
                Value<DataSource> source = const Value.absent(),
                Value<bool> isBundled = const Value.absent(),
                Value<String?> bundledWith = const Value.absent(),
                Value<bool> noExpiry = const Value.absent(),
                Value<QuotaUnit?> quotaUnit = const Value.absent(),
                Value<int?> quotaUsed = const Value.absent(),
                Value<int?> quotaTotal = const Value.absent(),
                Value<String?> quotaCurrency = const Value.absent(),
                Value<Set<String>> manualFields = const Value.absent(),
                Value<List<int>?> reminderOffsets = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> localUpdatedAt = const Value.absent(),
                Value<DateTime?> serverUpdatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SubscriptionsCompanion(
                id: id,
                userId: userId,
                accountId: accountId,
                planName: planName,
                priceMinor: priceMinor,
                currency: currency,
                cycleUnit: cycleUnit,
                cycleCount: cycleCount,
                anchorDate: anchorDate,
                nextDueDate: nextDueDate,
                autoRenew: autoRenew,
                status: status,
                source: source,
                isBundled: isBundled,
                bundledWith: bundledWith,
                noExpiry: noExpiry,
                quotaUnit: quotaUnit,
                quotaUsed: quotaUsed,
                quotaTotal: quotaTotal,
                quotaCurrency: quotaCurrency,
                manualFields: manualFields,
                reminderOffsets: reminderOffsets,
                note: note,
                localUpdatedAt: localUpdatedAt,
                serverUpdatedAt: serverUpdatedAt,
                deletedAt: deletedAt,
                dirty: dirty,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> userId = const Value.absent(),
                required String accountId,
                Value<String> planName = const Value.absent(),
                Value<int?> priceMinor = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                required CycleUnit cycleUnit,
                Value<int> cycleCount = const Value.absent(),
                required LocalDate anchorDate,
                required LocalDate nextDueDate,
                Value<bool> autoRenew = const Value.absent(),
                Value<SubscriptionStatus> status = const Value.absent(),
                Value<DataSource> source = const Value.absent(),
                Value<bool> isBundled = const Value.absent(),
                Value<String?> bundledWith = const Value.absent(),
                Value<bool> noExpiry = const Value.absent(),
                Value<QuotaUnit?> quotaUnit = const Value.absent(),
                Value<int?> quotaUsed = const Value.absent(),
                Value<int?> quotaTotal = const Value.absent(),
                Value<String?> quotaCurrency = const Value.absent(),
                Value<Set<String>> manualFields = const Value.absent(),
                Value<List<int>?> reminderOffsets = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required DateTime localUpdatedAt,
                Value<DateTime?> serverUpdatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SubscriptionsCompanion.insert(
                id: id,
                userId: userId,
                accountId: accountId,
                planName: planName,
                priceMinor: priceMinor,
                currency: currency,
                cycleUnit: cycleUnit,
                cycleCount: cycleCount,
                anchorDate: anchorDate,
                nextDueDate: nextDueDate,
                autoRenew: autoRenew,
                status: status,
                source: source,
                isBundled: isBundled,
                bundledWith: bundledWith,
                noExpiry: noExpiry,
                quotaUnit: quotaUnit,
                quotaUsed: quotaUsed,
                quotaTotal: quotaTotal,
                quotaCurrency: quotaCurrency,
                manualFields: manualFields,
                reminderOffsets: reminderOffsets,
                note: note,
                localUpdatedAt: localUpdatedAt,
                serverUpdatedAt: serverUpdatedAt,
                deletedAt: deletedAt,
                dirty: dirty,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SubscriptionsTable, SubscriptionRow>(table),
                  $$SubscriptionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({accountId = false}) {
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
                    if (accountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.accountId,
                        referencedTable: $$SubscriptionsTableReferences
                            ._accountIdTable(db),
                        referencedColumn: $$SubscriptionsTableReferences
                            ._accountIdTable(db)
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

typedef $$SubscriptionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SubscriptionsTable,
      SubscriptionRow,
      $$SubscriptionsTableFilterComposer,
      $$SubscriptionsTableOrderingComposer,
      $$SubscriptionsTableAnnotationComposer,
      $$SubscriptionsTableCreateCompanionBuilder,
      $$SubscriptionsTableUpdateCompanionBuilder,
      (SubscriptionRow, $$SubscriptionsTableReferences),
      SubscriptionRow,
      PrefetchHooks Function({bool accountId})
    >;
typedef $$DeviceSettingsTableCreateCompanionBuilder =
    DeviceSettingsCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$DeviceSettingsTableUpdateCompanionBuilder =
    DeviceSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$DeviceSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $DeviceSettingsTable> {
  $$DeviceSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DeviceSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $DeviceSettingsTable> {
  $$DeviceSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DeviceSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DeviceSettingsTable> {
  $$DeviceSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$DeviceSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DeviceSettingsTable,
          DeviceSettingRow,
          $$DeviceSettingsTableFilterComposer,
          $$DeviceSettingsTableOrderingComposer,
          $$DeviceSettingsTableAnnotationComposer,
          $$DeviceSettingsTableCreateCompanionBuilder,
          $$DeviceSettingsTableUpdateCompanionBuilder,
          (
            DeviceSettingRow,
            BaseReferences<
              _$AppDatabase,
              $DeviceSettingsTable,
              DeviceSettingRow
            >,
          ),
          DeviceSettingRow,
          PrefetchHooks Function()
        > {
  $$DeviceSettingsTableTableManager(
    _$AppDatabase db,
    $DeviceSettingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DeviceSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DeviceSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DeviceSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => DeviceSettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => DeviceSettingsCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DeviceSettingsTable, DeviceSettingRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DeviceSettingsTable,
                    DeviceSettingRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DeviceSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DeviceSettingsTable,
      DeviceSettingRow,
      $$DeviceSettingsTableFilterComposer,
      $$DeviceSettingsTableOrderingComposer,
      $$DeviceSettingsTableAnnotationComposer,
      $$DeviceSettingsTableCreateCompanionBuilder,
      $$DeviceSettingsTableUpdateCompanionBuilder,
      (
        DeviceSettingRow,
        BaseReferences<_$AppDatabase, $DeviceSettingsTable, DeviceSettingRow>,
      ),
      DeviceSettingRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CustomPlatformsTableTableManager get customPlatforms =>
      $$CustomPlatformsTableTableManager(_db, _db.customPlatforms);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db, _db.accounts);
  $$SubscriptionsTableTableManager get subscriptions =>
      $$SubscriptionsTableTableManager(_db, _db.subscriptions);
  $$DeviceSettingsTableTableManager get deviceSettings =>
      $$DeviceSettingsTableTableManager(_db, _db.deviceSettings);
}
