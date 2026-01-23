// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'db.dart';

// ignore_for_file: type=lint
class $EntriesTable extends Entries with TableInfo<$EntriesTable, Entry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _moodValenceMeta = const VerificationMeta(
    'moodValence',
  );
  @override
  late final GeneratedColumn<double> moodValence = GeneratedColumn<double>(
    'mood_valence',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _moodArousalMeta = const VerificationMeta(
    'moodArousal',
  );
  @override
  late final GeneratedColumn<double> moodArousal = GeneratedColumn<double>(
    'mood_arousal',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _moodLabelMeta = const VerificationMeta(
    'moodLabel',
  );
  @override
  late final GeneratedColumn<String> moodLabel = GeneratedColumn<String>(
    'mood_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tagsMeta = const VerificationMeta('tags');
  @override
  late final GeneratedColumn<String> tags = GeneratedColumn<String>(
    'tags',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _objectsMeta = const VerificationMeta(
    'objects',
  );
  @override
  late final GeneratedColumn<String> objects = GeneratedColumn<String>(
    'objects',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _symbolTypeMeta = const VerificationMeta(
    'symbolType',
  );
  @override
  late final GeneratedColumn<String> symbolType = GeneratedColumn<String>(
    'symbol_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('glyph'),
  );
  static const VerificationMeta _symbolGlyphIdMeta = const VerificationMeta(
    'symbolGlyphId',
  );
  @override
  late final GeneratedColumn<String> symbolGlyphId = GeneratedColumn<String>(
    'symbol_glyph_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _symbolDoodleSvgMeta = const VerificationMeta(
    'symbolDoodleSvg',
  );
  @override
  late final GeneratedColumn<String> symbolDoodleSvg = GeneratedColumn<String>(
    'symbol_doodle_svg',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _atlasXMeta = const VerificationMeta('atlasX');
  @override
  late final GeneratedColumn<double> atlasX = GeneratedColumn<double>(
    'atlas_x',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _atlasYMeta = const VerificationMeta('atlasY');
  @override
  late final GeneratedColumn<double> atlasY = GeneratedColumn<double>(
    'atlas_y',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _clusterIdMeta = const VerificationMeta(
    'clusterId',
  );
  @override
  late final GeneratedColumn<String> clusterId = GeneratedColumn<String>(
    'cluster_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _embeddingMeta = const VerificationMeta(
    'embedding',
  );
  @override
  late final GeneratedColumn<String> embedding = GeneratedColumn<String>(
    'embedding',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _manualClusterOverrideMeta =
      const VerificationMeta('manualClusterOverride');
  @override
  late final GeneratedColumn<bool> manualClusterOverride =
      GeneratedColumn<bool>(
        'manual_cluster_override',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("manual_cluster_override" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  static const VerificationMeta _groupingExplanationMeta =
      const VerificationMeta('groupingExplanation');
  @override
  late final GeneratedColumn<String> groupingExplanation =
      GeneratedColumn<String>(
        'grouping_explanation',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _isPersonalMeta = const VerificationMeta(
    'isPersonal',
  );
  @override
  late final GeneratedColumn<bool> isPersonal = GeneratedColumn<bool>(
    'is_personal',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_personal" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    occurredAt,
    createdAt,
    updatedAt,
    title,
    body,
    moodValence,
    moodArousal,
    moodLabel,
    tags,
    objects,
    symbolType,
    symbolGlyphId,
    symbolDoodleSvg,
    atlasX,
    atlasY,
    clusterId,
    embedding,
    manualClusterOverride,
    groupingExplanation,
    isPersonal,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<Entry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    }
    if (data.containsKey('mood_valence')) {
      context.handle(
        _moodValenceMeta,
        moodValence.isAcceptableOrUnknown(
          data['mood_valence']!,
          _moodValenceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_moodValenceMeta);
    }
    if (data.containsKey('mood_arousal')) {
      context.handle(
        _moodArousalMeta,
        moodArousal.isAcceptableOrUnknown(
          data['mood_arousal']!,
          _moodArousalMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_moodArousalMeta);
    }
    if (data.containsKey('mood_label')) {
      context.handle(
        _moodLabelMeta,
        moodLabel.isAcceptableOrUnknown(data['mood_label']!, _moodLabelMeta),
      );
    }
    if (data.containsKey('tags')) {
      context.handle(
        _tagsMeta,
        tags.isAcceptableOrUnknown(data['tags']!, _tagsMeta),
      );
    }
    if (data.containsKey('objects')) {
      context.handle(
        _objectsMeta,
        objects.isAcceptableOrUnknown(data['objects']!, _objectsMeta),
      );
    }
    if (data.containsKey('symbol_type')) {
      context.handle(
        _symbolTypeMeta,
        symbolType.isAcceptableOrUnknown(data['symbol_type']!, _symbolTypeMeta),
      );
    }
    if (data.containsKey('symbol_glyph_id')) {
      context.handle(
        _symbolGlyphIdMeta,
        symbolGlyphId.isAcceptableOrUnknown(
          data['symbol_glyph_id']!,
          _symbolGlyphIdMeta,
        ),
      );
    }
    if (data.containsKey('symbol_doodle_svg')) {
      context.handle(
        _symbolDoodleSvgMeta,
        symbolDoodleSvg.isAcceptableOrUnknown(
          data['symbol_doodle_svg']!,
          _symbolDoodleSvgMeta,
        ),
      );
    }
    if (data.containsKey('atlas_x')) {
      context.handle(
        _atlasXMeta,
        atlasX.isAcceptableOrUnknown(data['atlas_x']!, _atlasXMeta),
      );
    }
    if (data.containsKey('atlas_y')) {
      context.handle(
        _atlasYMeta,
        atlasY.isAcceptableOrUnknown(data['atlas_y']!, _atlasYMeta),
      );
    }
    if (data.containsKey('cluster_id')) {
      context.handle(
        _clusterIdMeta,
        clusterId.isAcceptableOrUnknown(data['cluster_id']!, _clusterIdMeta),
      );
    }
    if (data.containsKey('embedding')) {
      context.handle(
        _embeddingMeta,
        embedding.isAcceptableOrUnknown(data['embedding']!, _embeddingMeta),
      );
    }
    if (data.containsKey('manual_cluster_override')) {
      context.handle(
        _manualClusterOverrideMeta,
        manualClusterOverride.isAcceptableOrUnknown(
          data['manual_cluster_override']!,
          _manualClusterOverrideMeta,
        ),
      );
    }
    if (data.containsKey('grouping_explanation')) {
      context.handle(
        _groupingExplanationMeta,
        groupingExplanation.isAcceptableOrUnknown(
          data['grouping_explanation']!,
          _groupingExplanationMeta,
        ),
      );
    }
    if (data.containsKey('is_personal')) {
      context.handle(
        _isPersonalMeta,
        isPersonal.isAcceptableOrUnknown(data['is_personal']!, _isPersonalMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Entry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Entry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      ),
      moodValence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}mood_valence'],
      )!,
      moodArousal: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}mood_arousal'],
      )!,
      moodLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mood_label'],
      ),
      tags: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags'],
      )!,
      objects: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}objects'],
      )!,
      symbolType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}symbol_type'],
      )!,
      symbolGlyphId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}symbol_glyph_id'],
      ),
      symbolDoodleSvg: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}symbol_doodle_svg'],
      ),
      atlasX: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}atlas_x'],
      ),
      atlasY: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}atlas_y'],
      ),
      clusterId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cluster_id'],
      ),
      embedding: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}embedding'],
      ),
      manualClusterOverride: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}manual_cluster_override'],
      )!,
      groupingExplanation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}grouping_explanation'],
      ),
      isPersonal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_personal'],
      )!,
    );
  }

  @override
  $EntriesTable createAlias(String alias) {
    return $EntriesTable(attachedDatabase, alias);
  }
}

class Entry extends DataClass implements Insertable<Entry> {
  final String id;
  final DateTime occurredAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? title;
  final String? body;
  final double moodValence;
  final double moodArousal;
  final String? moodLabel;
  final String tags;
  final String objects;
  final String symbolType;
  final String? symbolGlyphId;
  final String? symbolDoodleSvg;
  final double? atlasX;
  final double? atlasY;
  final String? clusterId;

  /// Text embedding as comma-separated floats (null if not computed).
  final String? embedding;

  /// Whether the user manually assigned this entry to a cluster.
  /// If true, AI will not reassign it.
  final bool manualClusterOverride;

  /// JSON explaining why this entry was grouped (for explainability).
  /// Format: {"similar_entries": [...], "common_themes": [...], "reason": "..."}
  final String? groupingExplanation;

  /// Whether this entry is personal/private.
  /// Personal entries are hidden from widgets and other public surfaces.
  final bool isPersonal;
  const Entry({
    required this.id,
    required this.occurredAt,
    required this.createdAt,
    required this.updatedAt,
    this.title,
    this.body,
    required this.moodValence,
    required this.moodArousal,
    this.moodLabel,
    required this.tags,
    required this.objects,
    required this.symbolType,
    this.symbolGlyphId,
    this.symbolDoodleSvg,
    this.atlasX,
    this.atlasY,
    this.clusterId,
    this.embedding,
    required this.manualClusterOverride,
    this.groupingExplanation,
    required this.isPersonal,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    if (!nullToAbsent || body != null) {
      map['body'] = Variable<String>(body);
    }
    map['mood_valence'] = Variable<double>(moodValence);
    map['mood_arousal'] = Variable<double>(moodArousal);
    if (!nullToAbsent || moodLabel != null) {
      map['mood_label'] = Variable<String>(moodLabel);
    }
    map['tags'] = Variable<String>(tags);
    map['objects'] = Variable<String>(objects);
    map['symbol_type'] = Variable<String>(symbolType);
    if (!nullToAbsent || symbolGlyphId != null) {
      map['symbol_glyph_id'] = Variable<String>(symbolGlyphId);
    }
    if (!nullToAbsent || symbolDoodleSvg != null) {
      map['symbol_doodle_svg'] = Variable<String>(symbolDoodleSvg);
    }
    if (!nullToAbsent || atlasX != null) {
      map['atlas_x'] = Variable<double>(atlasX);
    }
    if (!nullToAbsent || atlasY != null) {
      map['atlas_y'] = Variable<double>(atlasY);
    }
    if (!nullToAbsent || clusterId != null) {
      map['cluster_id'] = Variable<String>(clusterId);
    }
    if (!nullToAbsent || embedding != null) {
      map['embedding'] = Variable<String>(embedding);
    }
    map['manual_cluster_override'] = Variable<bool>(manualClusterOverride);
    if (!nullToAbsent || groupingExplanation != null) {
      map['grouping_explanation'] = Variable<String>(groupingExplanation);
    }
    map['is_personal'] = Variable<bool>(isPersonal);
    return map;
  }

  EntriesCompanion toCompanion(bool nullToAbsent) {
    return EntriesCompanion(
      id: Value(id),
      occurredAt: Value(occurredAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      body: body == null && nullToAbsent ? const Value.absent() : Value(body),
      moodValence: Value(moodValence),
      moodArousal: Value(moodArousal),
      moodLabel: moodLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(moodLabel),
      tags: Value(tags),
      objects: Value(objects),
      symbolType: Value(symbolType),
      symbolGlyphId: symbolGlyphId == null && nullToAbsent
          ? const Value.absent()
          : Value(symbolGlyphId),
      symbolDoodleSvg: symbolDoodleSvg == null && nullToAbsent
          ? const Value.absent()
          : Value(symbolDoodleSvg),
      atlasX: atlasX == null && nullToAbsent
          ? const Value.absent()
          : Value(atlasX),
      atlasY: atlasY == null && nullToAbsent
          ? const Value.absent()
          : Value(atlasY),
      clusterId: clusterId == null && nullToAbsent
          ? const Value.absent()
          : Value(clusterId),
      embedding: embedding == null && nullToAbsent
          ? const Value.absent()
          : Value(embedding),
      manualClusterOverride: Value(manualClusterOverride),
      groupingExplanation: groupingExplanation == null && nullToAbsent
          ? const Value.absent()
          : Value(groupingExplanation),
      isPersonal: Value(isPersonal),
    );
  }

  factory Entry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Entry(
      id: serializer.fromJson<String>(json['id']),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      title: serializer.fromJson<String?>(json['title']),
      body: serializer.fromJson<String?>(json['body']),
      moodValence: serializer.fromJson<double>(json['moodValence']),
      moodArousal: serializer.fromJson<double>(json['moodArousal']),
      moodLabel: serializer.fromJson<String?>(json['moodLabel']),
      tags: serializer.fromJson<String>(json['tags']),
      objects: serializer.fromJson<String>(json['objects']),
      symbolType: serializer.fromJson<String>(json['symbolType']),
      symbolGlyphId: serializer.fromJson<String?>(json['symbolGlyphId']),
      symbolDoodleSvg: serializer.fromJson<String?>(json['symbolDoodleSvg']),
      atlasX: serializer.fromJson<double?>(json['atlasX']),
      atlasY: serializer.fromJson<double?>(json['atlasY']),
      clusterId: serializer.fromJson<String?>(json['clusterId']),
      embedding: serializer.fromJson<String?>(json['embedding']),
      manualClusterOverride: serializer.fromJson<bool>(
        json['manualClusterOverride'],
      ),
      groupingExplanation: serializer.fromJson<String?>(
        json['groupingExplanation'],
      ),
      isPersonal: serializer.fromJson<bool>(json['isPersonal']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'title': serializer.toJson<String?>(title),
      'body': serializer.toJson<String?>(body),
      'moodValence': serializer.toJson<double>(moodValence),
      'moodArousal': serializer.toJson<double>(moodArousal),
      'moodLabel': serializer.toJson<String?>(moodLabel),
      'tags': serializer.toJson<String>(tags),
      'objects': serializer.toJson<String>(objects),
      'symbolType': serializer.toJson<String>(symbolType),
      'symbolGlyphId': serializer.toJson<String?>(symbolGlyphId),
      'symbolDoodleSvg': serializer.toJson<String?>(symbolDoodleSvg),
      'atlasX': serializer.toJson<double?>(atlasX),
      'atlasY': serializer.toJson<double?>(atlasY),
      'clusterId': serializer.toJson<String?>(clusterId),
      'embedding': serializer.toJson<String?>(embedding),
      'manualClusterOverride': serializer.toJson<bool>(manualClusterOverride),
      'groupingExplanation': serializer.toJson<String?>(groupingExplanation),
      'isPersonal': serializer.toJson<bool>(isPersonal),
    };
  }

  Entry copyWith({
    String? id,
    DateTime? occurredAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<String?> title = const Value.absent(),
    Value<String?> body = const Value.absent(),
    double? moodValence,
    double? moodArousal,
    Value<String?> moodLabel = const Value.absent(),
    String? tags,
    String? objects,
    String? symbolType,
    Value<String?> symbolGlyphId = const Value.absent(),
    Value<String?> symbolDoodleSvg = const Value.absent(),
    Value<double?> atlasX = const Value.absent(),
    Value<double?> atlasY = const Value.absent(),
    Value<String?> clusterId = const Value.absent(),
    Value<String?> embedding = const Value.absent(),
    bool? manualClusterOverride,
    Value<String?> groupingExplanation = const Value.absent(),
    bool? isPersonal,
  }) => Entry(
    id: id ?? this.id,
    occurredAt: occurredAt ?? this.occurredAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    title: title.present ? title.value : this.title,
    body: body.present ? body.value : this.body,
    moodValence: moodValence ?? this.moodValence,
    moodArousal: moodArousal ?? this.moodArousal,
    moodLabel: moodLabel.present ? moodLabel.value : this.moodLabel,
    tags: tags ?? this.tags,
    objects: objects ?? this.objects,
    symbolType: symbolType ?? this.symbolType,
    symbolGlyphId: symbolGlyphId.present
        ? symbolGlyphId.value
        : this.symbolGlyphId,
    symbolDoodleSvg: symbolDoodleSvg.present
        ? symbolDoodleSvg.value
        : this.symbolDoodleSvg,
    atlasX: atlasX.present ? atlasX.value : this.atlasX,
    atlasY: atlasY.present ? atlasY.value : this.atlasY,
    clusterId: clusterId.present ? clusterId.value : this.clusterId,
    embedding: embedding.present ? embedding.value : this.embedding,
    manualClusterOverride: manualClusterOverride ?? this.manualClusterOverride,
    groupingExplanation: groupingExplanation.present
        ? groupingExplanation.value
        : this.groupingExplanation,
    isPersonal: isPersonal ?? this.isPersonal,
  );
  Entry copyWithCompanion(EntriesCompanion data) {
    return Entry(
      id: data.id.present ? data.id.value : this.id,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      moodValence: data.moodValence.present
          ? data.moodValence.value
          : this.moodValence,
      moodArousal: data.moodArousal.present
          ? data.moodArousal.value
          : this.moodArousal,
      moodLabel: data.moodLabel.present ? data.moodLabel.value : this.moodLabel,
      tags: data.tags.present ? data.tags.value : this.tags,
      objects: data.objects.present ? data.objects.value : this.objects,
      symbolType: data.symbolType.present
          ? data.symbolType.value
          : this.symbolType,
      symbolGlyphId: data.symbolGlyphId.present
          ? data.symbolGlyphId.value
          : this.symbolGlyphId,
      symbolDoodleSvg: data.symbolDoodleSvg.present
          ? data.symbolDoodleSvg.value
          : this.symbolDoodleSvg,
      atlasX: data.atlasX.present ? data.atlasX.value : this.atlasX,
      atlasY: data.atlasY.present ? data.atlasY.value : this.atlasY,
      clusterId: data.clusterId.present ? data.clusterId.value : this.clusterId,
      embedding: data.embedding.present ? data.embedding.value : this.embedding,
      manualClusterOverride: data.manualClusterOverride.present
          ? data.manualClusterOverride.value
          : this.manualClusterOverride,
      groupingExplanation: data.groupingExplanation.present
          ? data.groupingExplanation.value
          : this.groupingExplanation,
      isPersonal: data.isPersonal.present
          ? data.isPersonal.value
          : this.isPersonal,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Entry(')
          ..write('id: $id, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('moodValence: $moodValence, ')
          ..write('moodArousal: $moodArousal, ')
          ..write('moodLabel: $moodLabel, ')
          ..write('tags: $tags, ')
          ..write('objects: $objects, ')
          ..write('symbolType: $symbolType, ')
          ..write('symbolGlyphId: $symbolGlyphId, ')
          ..write('symbolDoodleSvg: $symbolDoodleSvg, ')
          ..write('atlasX: $atlasX, ')
          ..write('atlasY: $atlasY, ')
          ..write('clusterId: $clusterId, ')
          ..write('embedding: $embedding, ')
          ..write('manualClusterOverride: $manualClusterOverride, ')
          ..write('groupingExplanation: $groupingExplanation, ')
          ..write('isPersonal: $isPersonal')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    occurredAt,
    createdAt,
    updatedAt,
    title,
    body,
    moodValence,
    moodArousal,
    moodLabel,
    tags,
    objects,
    symbolType,
    symbolGlyphId,
    symbolDoodleSvg,
    atlasX,
    atlasY,
    clusterId,
    embedding,
    manualClusterOverride,
    groupingExplanation,
    isPersonal,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Entry &&
          other.id == this.id &&
          other.occurredAt == this.occurredAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.title == this.title &&
          other.body == this.body &&
          other.moodValence == this.moodValence &&
          other.moodArousal == this.moodArousal &&
          other.moodLabel == this.moodLabel &&
          other.tags == this.tags &&
          other.objects == this.objects &&
          other.symbolType == this.symbolType &&
          other.symbolGlyphId == this.symbolGlyphId &&
          other.symbolDoodleSvg == this.symbolDoodleSvg &&
          other.atlasX == this.atlasX &&
          other.atlasY == this.atlasY &&
          other.clusterId == this.clusterId &&
          other.embedding == this.embedding &&
          other.manualClusterOverride == this.manualClusterOverride &&
          other.groupingExplanation == this.groupingExplanation &&
          other.isPersonal == this.isPersonal);
}

class EntriesCompanion extends UpdateCompanion<Entry> {
  final Value<String> id;
  final Value<DateTime> occurredAt;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<String?> title;
  final Value<String?> body;
  final Value<double> moodValence;
  final Value<double> moodArousal;
  final Value<String?> moodLabel;
  final Value<String> tags;
  final Value<String> objects;
  final Value<String> symbolType;
  final Value<String?> symbolGlyphId;
  final Value<String?> symbolDoodleSvg;
  final Value<double?> atlasX;
  final Value<double?> atlasY;
  final Value<String?> clusterId;
  final Value<String?> embedding;
  final Value<bool> manualClusterOverride;
  final Value<String?> groupingExplanation;
  final Value<bool> isPersonal;
  final Value<int> rowid;
  const EntriesCompanion({
    this.id = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.moodValence = const Value.absent(),
    this.moodArousal = const Value.absent(),
    this.moodLabel = const Value.absent(),
    this.tags = const Value.absent(),
    this.objects = const Value.absent(),
    this.symbolType = const Value.absent(),
    this.symbolGlyphId = const Value.absent(),
    this.symbolDoodleSvg = const Value.absent(),
    this.atlasX = const Value.absent(),
    this.atlasY = const Value.absent(),
    this.clusterId = const Value.absent(),
    this.embedding = const Value.absent(),
    this.manualClusterOverride = const Value.absent(),
    this.groupingExplanation = const Value.absent(),
    this.isPersonal = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EntriesCompanion.insert({
    required String id,
    required DateTime occurredAt,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    required double moodValence,
    required double moodArousal,
    this.moodLabel = const Value.absent(),
    this.tags = const Value.absent(),
    this.objects = const Value.absent(),
    this.symbolType = const Value.absent(),
    this.symbolGlyphId = const Value.absent(),
    this.symbolDoodleSvg = const Value.absent(),
    this.atlasX = const Value.absent(),
    this.atlasY = const Value.absent(),
    this.clusterId = const Value.absent(),
    this.embedding = const Value.absent(),
    this.manualClusterOverride = const Value.absent(),
    this.groupingExplanation = const Value.absent(),
    this.isPersonal = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       occurredAt = Value(occurredAt),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       moodValence = Value(moodValence),
       moodArousal = Value(moodArousal);
  static Insertable<Entry> custom({
    Expression<String>? id,
    Expression<DateTime>? occurredAt,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? title,
    Expression<String>? body,
    Expression<double>? moodValence,
    Expression<double>? moodArousal,
    Expression<String>? moodLabel,
    Expression<String>? tags,
    Expression<String>? objects,
    Expression<String>? symbolType,
    Expression<String>? symbolGlyphId,
    Expression<String>? symbolDoodleSvg,
    Expression<double>? atlasX,
    Expression<double>? atlasY,
    Expression<String>? clusterId,
    Expression<String>? embedding,
    Expression<bool>? manualClusterOverride,
    Expression<String>? groupingExplanation,
    Expression<bool>? isPersonal,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (moodValence != null) 'mood_valence': moodValence,
      if (moodArousal != null) 'mood_arousal': moodArousal,
      if (moodLabel != null) 'mood_label': moodLabel,
      if (tags != null) 'tags': tags,
      if (objects != null) 'objects': objects,
      if (symbolType != null) 'symbol_type': symbolType,
      if (symbolGlyphId != null) 'symbol_glyph_id': symbolGlyphId,
      if (symbolDoodleSvg != null) 'symbol_doodle_svg': symbolDoodleSvg,
      if (atlasX != null) 'atlas_x': atlasX,
      if (atlasY != null) 'atlas_y': atlasY,
      if (clusterId != null) 'cluster_id': clusterId,
      if (embedding != null) 'embedding': embedding,
      if (manualClusterOverride != null)
        'manual_cluster_override': manualClusterOverride,
      if (groupingExplanation != null)
        'grouping_explanation': groupingExplanation,
      if (isPersonal != null) 'is_personal': isPersonal,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EntriesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? occurredAt,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<String?>? title,
    Value<String?>? body,
    Value<double>? moodValence,
    Value<double>? moodArousal,
    Value<String?>? moodLabel,
    Value<String>? tags,
    Value<String>? objects,
    Value<String>? symbolType,
    Value<String?>? symbolGlyphId,
    Value<String?>? symbolDoodleSvg,
    Value<double?>? atlasX,
    Value<double?>? atlasY,
    Value<String?>? clusterId,
    Value<String?>? embedding,
    Value<bool>? manualClusterOverride,
    Value<String?>? groupingExplanation,
    Value<bool>? isPersonal,
    Value<int>? rowid,
  }) {
    return EntriesCompanion(
      id: id ?? this.id,
      occurredAt: occurredAt ?? this.occurredAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      title: title ?? this.title,
      body: body ?? this.body,
      moodValence: moodValence ?? this.moodValence,
      moodArousal: moodArousal ?? this.moodArousal,
      moodLabel: moodLabel ?? this.moodLabel,
      tags: tags ?? this.tags,
      objects: objects ?? this.objects,
      symbolType: symbolType ?? this.symbolType,
      symbolGlyphId: symbolGlyphId ?? this.symbolGlyphId,
      symbolDoodleSvg: symbolDoodleSvg ?? this.symbolDoodleSvg,
      atlasX: atlasX ?? this.atlasX,
      atlasY: atlasY ?? this.atlasY,
      clusterId: clusterId ?? this.clusterId,
      embedding: embedding ?? this.embedding,
      manualClusterOverride:
          manualClusterOverride ?? this.manualClusterOverride,
      groupingExplanation: groupingExplanation ?? this.groupingExplanation,
      isPersonal: isPersonal ?? this.isPersonal,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (moodValence.present) {
      map['mood_valence'] = Variable<double>(moodValence.value);
    }
    if (moodArousal.present) {
      map['mood_arousal'] = Variable<double>(moodArousal.value);
    }
    if (moodLabel.present) {
      map['mood_label'] = Variable<String>(moodLabel.value);
    }
    if (tags.present) {
      map['tags'] = Variable<String>(tags.value);
    }
    if (objects.present) {
      map['objects'] = Variable<String>(objects.value);
    }
    if (symbolType.present) {
      map['symbol_type'] = Variable<String>(symbolType.value);
    }
    if (symbolGlyphId.present) {
      map['symbol_glyph_id'] = Variable<String>(symbolGlyphId.value);
    }
    if (symbolDoodleSvg.present) {
      map['symbol_doodle_svg'] = Variable<String>(symbolDoodleSvg.value);
    }
    if (atlasX.present) {
      map['atlas_x'] = Variable<double>(atlasX.value);
    }
    if (atlasY.present) {
      map['atlas_y'] = Variable<double>(atlasY.value);
    }
    if (clusterId.present) {
      map['cluster_id'] = Variable<String>(clusterId.value);
    }
    if (embedding.present) {
      map['embedding'] = Variable<String>(embedding.value);
    }
    if (manualClusterOverride.present) {
      map['manual_cluster_override'] = Variable<bool>(
        manualClusterOverride.value,
      );
    }
    if (groupingExplanation.present) {
      map['grouping_explanation'] = Variable<String>(groupingExplanation.value);
    }
    if (isPersonal.present) {
      map['is_personal'] = Variable<bool>(isPersonal.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EntriesCompanion(')
          ..write('id: $id, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('moodValence: $moodValence, ')
          ..write('moodArousal: $moodArousal, ')
          ..write('moodLabel: $moodLabel, ')
          ..write('tags: $tags, ')
          ..write('objects: $objects, ')
          ..write('symbolType: $symbolType, ')
          ..write('symbolGlyphId: $symbolGlyphId, ')
          ..write('symbolDoodleSvg: $symbolDoodleSvg, ')
          ..write('atlasX: $atlasX, ')
          ..write('atlasY: $atlasY, ')
          ..write('clusterId: $clusterId, ')
          ..write('embedding: $embedding, ')
          ..write('manualClusterOverride: $manualClusterOverride, ')
          ..write('groupingExplanation: $groupingExplanation, ')
          ..write('isPersonal: $isPersonal, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PhotosTable extends Photos with TableInfo<$PhotosTable, Photo> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PhotosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _thumbPathMeta = const VerificationMeta(
    'thumbPath',
  );
  @override
  late final GeneratedColumn<String> thumbPath = GeneratedColumn<String>(
    'thumb_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    entryId,
    path,
    thumbPath,
    width,
    height,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'photos';
  @override
  VerificationContext validateIntegrity(
    Insertable<Photo> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('thumb_path')) {
      context.handle(
        _thumbPathMeta,
        thumbPath.isAcceptableOrUnknown(data['thumb_path']!, _thumbPathMeta),
      );
    } else if (isInserting) {
      context.missing(_thumbPathMeta);
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    } else if (isInserting) {
      context.missing(_widthMeta);
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    } else if (isInserting) {
      context.missing(_heightMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Photo map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Photo(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      thumbPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thumb_path'],
      )!,
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      )!,
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PhotosTable createAlias(String alias) {
    return $PhotosTable(attachedDatabase, alias);
  }
}

class Photo extends DataClass implements Insertable<Photo> {
  final String id;
  final String entryId;
  final String path;
  final String thumbPath;
  final int width;
  final int height;
  final DateTime createdAt;
  const Photo({
    required this.id,
    required this.entryId,
    required this.path,
    required this.thumbPath,
    required this.width,
    required this.height,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['entry_id'] = Variable<String>(entryId);
    map['path'] = Variable<String>(path);
    map['thumb_path'] = Variable<String>(thumbPath);
    map['width'] = Variable<int>(width);
    map['height'] = Variable<int>(height);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PhotosCompanion toCompanion(bool nullToAbsent) {
    return PhotosCompanion(
      id: Value(id),
      entryId: Value(entryId),
      path: Value(path),
      thumbPath: Value(thumbPath),
      width: Value(width),
      height: Value(height),
      createdAt: Value(createdAt),
    );
  }

  factory Photo.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Photo(
      id: serializer.fromJson<String>(json['id']),
      entryId: serializer.fromJson<String>(json['entryId']),
      path: serializer.fromJson<String>(json['path']),
      thumbPath: serializer.fromJson<String>(json['thumbPath']),
      width: serializer.fromJson<int>(json['width']),
      height: serializer.fromJson<int>(json['height']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'entryId': serializer.toJson<String>(entryId),
      'path': serializer.toJson<String>(path),
      'thumbPath': serializer.toJson<String>(thumbPath),
      'width': serializer.toJson<int>(width),
      'height': serializer.toJson<int>(height),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Photo copyWith({
    String? id,
    String? entryId,
    String? path,
    String? thumbPath,
    int? width,
    int? height,
    DateTime? createdAt,
  }) => Photo(
    id: id ?? this.id,
    entryId: entryId ?? this.entryId,
    path: path ?? this.path,
    thumbPath: thumbPath ?? this.thumbPath,
    width: width ?? this.width,
    height: height ?? this.height,
    createdAt: createdAt ?? this.createdAt,
  );
  Photo copyWithCompanion(PhotosCompanion data) {
    return Photo(
      id: data.id.present ? data.id.value : this.id,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      path: data.path.present ? data.path.value : this.path,
      thumbPath: data.thumbPath.present ? data.thumbPath.value : this.thumbPath,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Photo(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('path: $path, ')
          ..write('thumbPath: $thumbPath, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, entryId, path, thumbPath, width, height, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Photo &&
          other.id == this.id &&
          other.entryId == this.entryId &&
          other.path == this.path &&
          other.thumbPath == this.thumbPath &&
          other.width == this.width &&
          other.height == this.height &&
          other.createdAt == this.createdAt);
}

class PhotosCompanion extends UpdateCompanion<Photo> {
  final Value<String> id;
  final Value<String> entryId;
  final Value<String> path;
  final Value<String> thumbPath;
  final Value<int> width;
  final Value<int> height;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const PhotosCompanion({
    this.id = const Value.absent(),
    this.entryId = const Value.absent(),
    this.path = const Value.absent(),
    this.thumbPath = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PhotosCompanion.insert({
    required String id,
    required String entryId,
    required String path,
    required String thumbPath,
    required int width,
    required int height,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       entryId = Value(entryId),
       path = Value(path),
       thumbPath = Value(thumbPath),
       width = Value(width),
       height = Value(height),
       createdAt = Value(createdAt);
  static Insertable<Photo> custom({
    Expression<String>? id,
    Expression<String>? entryId,
    Expression<String>? path,
    Expression<String>? thumbPath,
    Expression<int>? width,
    Expression<int>? height,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entryId != null) 'entry_id': entryId,
      if (path != null) 'path': path,
      if (thumbPath != null) 'thumb_path': thumbPath,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PhotosCompanion copyWith({
    Value<String>? id,
    Value<String>? entryId,
    Value<String>? path,
    Value<String>? thumbPath,
    Value<int>? width,
    Value<int>? height,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return PhotosCompanion(
      id: id ?? this.id,
      entryId: entryId ?? this.entryId,
      path: path ?? this.path,
      thumbPath: thumbPath ?? this.thumbPath,
      width: width ?? this.width,
      height: height ?? this.height,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (thumbPath.present) {
      map['thumb_path'] = Variable<String>(thumbPath.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PhotosCompanion(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('path: $path, ')
          ..write('thumbPath: $thumbPath, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ClustersTable extends Clusters with TableInfo<$ClustersTable, Cluster> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClustersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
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
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _centroidXMeta = const VerificationMeta(
    'centroidX',
  );
  @override
  late final GeneratedColumn<double> centroidX = GeneratedColumn<double>(
    'centroid_x',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _centroidYMeta = const VerificationMeta(
    'centroidY',
  );
  @override
  late final GeneratedColumn<double> centroidY = GeneratedColumn<double>(
    'centroid_y',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _memberIdsMeta = const VerificationMeta(
    'memberIds',
  );
  @override
  late final GeneratedColumn<String> memberIds = GeneratedColumn<String>(
    'member_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _paletteMeta = const VerificationMeta(
    'palette',
  );
  @override
  late final GeneratedColumn<String> palette = GeneratedColumn<String>(
    'palette',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('neutral'),
  );
  static const VerificationMeta _regionTypeMeta = const VerificationMeta(
    'regionType',
  );
  @override
  late final GeneratedColumn<String> regionType = GeneratedColumn<String>(
    'region_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('island'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isAiGeneratedMeta = const VerificationMeta(
    'isAiGenerated',
  );
  @override
  late final GeneratedColumn<bool> isAiGenerated = GeneratedColumn<bool>(
    'is_ai_generated',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_ai_generated" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _aiExplanationMeta = const VerificationMeta(
    'aiExplanation',
  );
  @override
  late final GeneratedColumn<String> aiExplanation = GeneratedColumn<String>(
    'ai_explanation',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    label,
    centroidX,
    centroidY,
    memberIds,
    palette,
    regionType,
    createdAt,
    updatedAt,
    isAiGenerated,
    aiExplanation,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'clusters';
  @override
  VerificationContext validateIntegrity(
    Insertable<Cluster> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    }
    if (data.containsKey('centroid_x')) {
      context.handle(
        _centroidXMeta,
        centroidX.isAcceptableOrUnknown(data['centroid_x']!, _centroidXMeta),
      );
    } else if (isInserting) {
      context.missing(_centroidXMeta);
    }
    if (data.containsKey('centroid_y')) {
      context.handle(
        _centroidYMeta,
        centroidY.isAcceptableOrUnknown(data['centroid_y']!, _centroidYMeta),
      );
    } else if (isInserting) {
      context.missing(_centroidYMeta);
    }
    if (data.containsKey('member_ids')) {
      context.handle(
        _memberIdsMeta,
        memberIds.isAcceptableOrUnknown(data['member_ids']!, _memberIdsMeta),
      );
    }
    if (data.containsKey('palette')) {
      context.handle(
        _paletteMeta,
        palette.isAcceptableOrUnknown(data['palette']!, _paletteMeta),
      );
    }
    if (data.containsKey('region_type')) {
      context.handle(
        _regionTypeMeta,
        regionType.isAcceptableOrUnknown(data['region_type']!, _regionTypeMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('is_ai_generated')) {
      context.handle(
        _isAiGeneratedMeta,
        isAiGenerated.isAcceptableOrUnknown(
          data['is_ai_generated']!,
          _isAiGeneratedMeta,
        ),
      );
    }
    if (data.containsKey('ai_explanation')) {
      context.handle(
        _aiExplanationMeta,
        aiExplanation.isAcceptableOrUnknown(
          data['ai_explanation']!,
          _aiExplanationMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Cluster map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Cluster(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      ),
      centroidX: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}centroid_x'],
      )!,
      centroidY: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}centroid_y'],
      )!,
      memberIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}member_ids'],
      )!,
      palette: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}palette'],
      )!,
      regionType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}region_type'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      isAiGenerated: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_ai_generated'],
      )!,
      aiExplanation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ai_explanation'],
      ),
    );
  }

  @override
  $ClustersTable createAlias(String alias) {
    return $ClustersTable(attachedDatabase, alias);
  }
}

class Cluster extends DataClass implements Insertable<Cluster> {
  final String id;
  final String? label;
  final double centroidX;
  final double centroidY;
  final String memberIds;
  final String palette;
  final String regionType;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isAiGenerated;
  final String? aiExplanation;
  const Cluster({
    required this.id,
    this.label,
    required this.centroidX,
    required this.centroidY,
    required this.memberIds,
    required this.palette,
    required this.regionType,
    required this.createdAt,
    required this.updatedAt,
    required this.isAiGenerated,
    this.aiExplanation,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || label != null) {
      map['label'] = Variable<String>(label);
    }
    map['centroid_x'] = Variable<double>(centroidX);
    map['centroid_y'] = Variable<double>(centroidY);
    map['member_ids'] = Variable<String>(memberIds);
    map['palette'] = Variable<String>(palette);
    map['region_type'] = Variable<String>(regionType);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['is_ai_generated'] = Variable<bool>(isAiGenerated);
    if (!nullToAbsent || aiExplanation != null) {
      map['ai_explanation'] = Variable<String>(aiExplanation);
    }
    return map;
  }

  ClustersCompanion toCompanion(bool nullToAbsent) {
    return ClustersCompanion(
      id: Value(id),
      label: label == null && nullToAbsent
          ? const Value.absent()
          : Value(label),
      centroidX: Value(centroidX),
      centroidY: Value(centroidY),
      memberIds: Value(memberIds),
      palette: Value(palette),
      regionType: Value(regionType),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      isAiGenerated: Value(isAiGenerated),
      aiExplanation: aiExplanation == null && nullToAbsent
          ? const Value.absent()
          : Value(aiExplanation),
    );
  }

  factory Cluster.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Cluster(
      id: serializer.fromJson<String>(json['id']),
      label: serializer.fromJson<String?>(json['label']),
      centroidX: serializer.fromJson<double>(json['centroidX']),
      centroidY: serializer.fromJson<double>(json['centroidY']),
      memberIds: serializer.fromJson<String>(json['memberIds']),
      palette: serializer.fromJson<String>(json['palette']),
      regionType: serializer.fromJson<String>(json['regionType']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      isAiGenerated: serializer.fromJson<bool>(json['isAiGenerated']),
      aiExplanation: serializer.fromJson<String?>(json['aiExplanation']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'label': serializer.toJson<String?>(label),
      'centroidX': serializer.toJson<double>(centroidX),
      'centroidY': serializer.toJson<double>(centroidY),
      'memberIds': serializer.toJson<String>(memberIds),
      'palette': serializer.toJson<String>(palette),
      'regionType': serializer.toJson<String>(regionType),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'isAiGenerated': serializer.toJson<bool>(isAiGenerated),
      'aiExplanation': serializer.toJson<String?>(aiExplanation),
    };
  }

  Cluster copyWith({
    String? id,
    Value<String?> label = const Value.absent(),
    double? centroidX,
    double? centroidY,
    String? memberIds,
    String? palette,
    String? regionType,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isAiGenerated,
    Value<String?> aiExplanation = const Value.absent(),
  }) => Cluster(
    id: id ?? this.id,
    label: label.present ? label.value : this.label,
    centroidX: centroidX ?? this.centroidX,
    centroidY: centroidY ?? this.centroidY,
    memberIds: memberIds ?? this.memberIds,
    palette: palette ?? this.palette,
    regionType: regionType ?? this.regionType,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    isAiGenerated: isAiGenerated ?? this.isAiGenerated,
    aiExplanation: aiExplanation.present
        ? aiExplanation.value
        : this.aiExplanation,
  );
  Cluster copyWithCompanion(ClustersCompanion data) {
    return Cluster(
      id: data.id.present ? data.id.value : this.id,
      label: data.label.present ? data.label.value : this.label,
      centroidX: data.centroidX.present ? data.centroidX.value : this.centroidX,
      centroidY: data.centroidY.present ? data.centroidY.value : this.centroidY,
      memberIds: data.memberIds.present ? data.memberIds.value : this.memberIds,
      palette: data.palette.present ? data.palette.value : this.palette,
      regionType: data.regionType.present
          ? data.regionType.value
          : this.regionType,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      isAiGenerated: data.isAiGenerated.present
          ? data.isAiGenerated.value
          : this.isAiGenerated,
      aiExplanation: data.aiExplanation.present
          ? data.aiExplanation.value
          : this.aiExplanation,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Cluster(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('centroidX: $centroidX, ')
          ..write('centroidY: $centroidY, ')
          ..write('memberIds: $memberIds, ')
          ..write('palette: $palette, ')
          ..write('regionType: $regionType, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isAiGenerated: $isAiGenerated, ')
          ..write('aiExplanation: $aiExplanation')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    label,
    centroidX,
    centroidY,
    memberIds,
    palette,
    regionType,
    createdAt,
    updatedAt,
    isAiGenerated,
    aiExplanation,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Cluster &&
          other.id == this.id &&
          other.label == this.label &&
          other.centroidX == this.centroidX &&
          other.centroidY == this.centroidY &&
          other.memberIds == this.memberIds &&
          other.palette == this.palette &&
          other.regionType == this.regionType &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.isAiGenerated == this.isAiGenerated &&
          other.aiExplanation == this.aiExplanation);
}

class ClustersCompanion extends UpdateCompanion<Cluster> {
  final Value<String> id;
  final Value<String?> label;
  final Value<double> centroidX;
  final Value<double> centroidY;
  final Value<String> memberIds;
  final Value<String> palette;
  final Value<String> regionType;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<bool> isAiGenerated;
  final Value<String?> aiExplanation;
  final Value<int> rowid;
  const ClustersCompanion({
    this.id = const Value.absent(),
    this.label = const Value.absent(),
    this.centroidX = const Value.absent(),
    this.centroidY = const Value.absent(),
    this.memberIds = const Value.absent(),
    this.palette = const Value.absent(),
    this.regionType = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isAiGenerated = const Value.absent(),
    this.aiExplanation = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ClustersCompanion.insert({
    required String id,
    this.label = const Value.absent(),
    required double centroidX,
    required double centroidY,
    this.memberIds = const Value.absent(),
    this.palette = const Value.absent(),
    this.regionType = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.isAiGenerated = const Value.absent(),
    this.aiExplanation = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       centroidX = Value(centroidX),
       centroidY = Value(centroidY),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Cluster> custom({
    Expression<String>? id,
    Expression<String>? label,
    Expression<double>? centroidX,
    Expression<double>? centroidY,
    Expression<String>? memberIds,
    Expression<String>? palette,
    Expression<String>? regionType,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<bool>? isAiGenerated,
    Expression<String>? aiExplanation,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (label != null) 'label': label,
      if (centroidX != null) 'centroid_x': centroidX,
      if (centroidY != null) 'centroid_y': centroidY,
      if (memberIds != null) 'member_ids': memberIds,
      if (palette != null) 'palette': palette,
      if (regionType != null) 'region_type': regionType,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (isAiGenerated != null) 'is_ai_generated': isAiGenerated,
      if (aiExplanation != null) 'ai_explanation': aiExplanation,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ClustersCompanion copyWith({
    Value<String>? id,
    Value<String?>? label,
    Value<double>? centroidX,
    Value<double>? centroidY,
    Value<String>? memberIds,
    Value<String>? palette,
    Value<String>? regionType,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<bool>? isAiGenerated,
    Value<String?>? aiExplanation,
    Value<int>? rowid,
  }) {
    return ClustersCompanion(
      id: id ?? this.id,
      label: label ?? this.label,
      centroidX: centroidX ?? this.centroidX,
      centroidY: centroidY ?? this.centroidY,
      memberIds: memberIds ?? this.memberIds,
      palette: palette ?? this.palette,
      regionType: regionType ?? this.regionType,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isAiGenerated: isAiGenerated ?? this.isAiGenerated,
      aiExplanation: aiExplanation ?? this.aiExplanation,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (centroidX.present) {
      map['centroid_x'] = Variable<double>(centroidX.value);
    }
    if (centroidY.present) {
      map['centroid_y'] = Variable<double>(centroidY.value);
    }
    if (memberIds.present) {
      map['member_ids'] = Variable<String>(memberIds.value);
    }
    if (palette.present) {
      map['palette'] = Variable<String>(palette.value);
    }
    if (regionType.present) {
      map['region_type'] = Variable<String>(regionType.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (isAiGenerated.present) {
      map['is_ai_generated'] = Variable<bool>(isAiGenerated.value);
    }
    if (aiExplanation.present) {
      map['ai_explanation'] = Variable<String>(aiExplanation.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ClustersCompanion(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('centroidX: $centroidX, ')
          ..write('centroidY: $centroidY, ')
          ..write('memberIds: $memberIds, ')
          ..write('palette: $palette, ')
          ..write('regionType: $regionType, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isAiGenerated: $isAiGenerated, ')
          ..write('aiExplanation: $aiExplanation, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $EntriesTable entries = $EntriesTable(this);
  late final $PhotosTable photos = $PhotosTable(this);
  late final $ClustersTable clusters = $ClustersTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    entries,
    photos,
    clusters,
  ];
}

typedef $$EntriesTableCreateCompanionBuilder =
    EntriesCompanion Function({
      required String id,
      required DateTime occurredAt,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<String?> title,
      Value<String?> body,
      required double moodValence,
      required double moodArousal,
      Value<String?> moodLabel,
      Value<String> tags,
      Value<String> objects,
      Value<String> symbolType,
      Value<String?> symbolGlyphId,
      Value<String?> symbolDoodleSvg,
      Value<double?> atlasX,
      Value<double?> atlasY,
      Value<String?> clusterId,
      Value<String?> embedding,
      Value<bool> manualClusterOverride,
      Value<String?> groupingExplanation,
      Value<bool> isPersonal,
      Value<int> rowid,
    });
typedef $$EntriesTableUpdateCompanionBuilder =
    EntriesCompanion Function({
      Value<String> id,
      Value<DateTime> occurredAt,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String?> title,
      Value<String?> body,
      Value<double> moodValence,
      Value<double> moodArousal,
      Value<String?> moodLabel,
      Value<String> tags,
      Value<String> objects,
      Value<String> symbolType,
      Value<String?> symbolGlyphId,
      Value<String?> symbolDoodleSvg,
      Value<double?> atlasX,
      Value<double?> atlasY,
      Value<String?> clusterId,
      Value<String?> embedding,
      Value<bool> manualClusterOverride,
      Value<String?> groupingExplanation,
      Value<bool> isPersonal,
      Value<int> rowid,
    });

class $$EntriesTableFilterComposer
    extends Composer<_$AppDatabase, $EntriesTable> {
  $$EntriesTableFilterComposer({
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

  ColumnFilters<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get moodValence => $composableBuilder(
    column: $table.moodValence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get moodArousal => $composableBuilder(
    column: $table.moodArousal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get moodLabel => $composableBuilder(
    column: $table.moodLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get objects => $composableBuilder(
    column: $table.objects,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get symbolType => $composableBuilder(
    column: $table.symbolType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get symbolGlyphId => $composableBuilder(
    column: $table.symbolGlyphId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get symbolDoodleSvg => $composableBuilder(
    column: $table.symbolDoodleSvg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get atlasX => $composableBuilder(
    column: $table.atlasX,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get atlasY => $composableBuilder(
    column: $table.atlasY,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clusterId => $composableBuilder(
    column: $table.clusterId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get embedding => $composableBuilder(
    column: $table.embedding,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get manualClusterOverride => $composableBuilder(
    column: $table.manualClusterOverride,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get groupingExplanation => $composableBuilder(
    column: $table.groupingExplanation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPersonal => $composableBuilder(
    column: $table.isPersonal,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $EntriesTable> {
  $$EntriesTableOrderingComposer({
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

  ColumnOrderings<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get moodValence => $composableBuilder(
    column: $table.moodValence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get moodArousal => $composableBuilder(
    column: $table.moodArousal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get moodLabel => $composableBuilder(
    column: $table.moodLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get objects => $composableBuilder(
    column: $table.objects,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get symbolType => $composableBuilder(
    column: $table.symbolType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get symbolGlyphId => $composableBuilder(
    column: $table.symbolGlyphId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get symbolDoodleSvg => $composableBuilder(
    column: $table.symbolDoodleSvg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get atlasX => $composableBuilder(
    column: $table.atlasX,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get atlasY => $composableBuilder(
    column: $table.atlasY,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clusterId => $composableBuilder(
    column: $table.clusterId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get embedding => $composableBuilder(
    column: $table.embedding,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get manualClusterOverride => $composableBuilder(
    column: $table.manualClusterOverride,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupingExplanation => $composableBuilder(
    column: $table.groupingExplanation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPersonal => $composableBuilder(
    column: $table.isPersonal,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $EntriesTable> {
  $$EntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<double> get moodValence => $composableBuilder(
    column: $table.moodValence,
    builder: (column) => column,
  );

  GeneratedColumn<double> get moodArousal => $composableBuilder(
    column: $table.moodArousal,
    builder: (column) => column,
  );

  GeneratedColumn<String> get moodLabel =>
      $composableBuilder(column: $table.moodLabel, builder: (column) => column);

  GeneratedColumn<String> get tags =>
      $composableBuilder(column: $table.tags, builder: (column) => column);

  GeneratedColumn<String> get objects =>
      $composableBuilder(column: $table.objects, builder: (column) => column);

  GeneratedColumn<String> get symbolType => $composableBuilder(
    column: $table.symbolType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get symbolGlyphId => $composableBuilder(
    column: $table.symbolGlyphId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get symbolDoodleSvg => $composableBuilder(
    column: $table.symbolDoodleSvg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get atlasX =>
      $composableBuilder(column: $table.atlasX, builder: (column) => column);

  GeneratedColumn<double> get atlasY =>
      $composableBuilder(column: $table.atlasY, builder: (column) => column);

  GeneratedColumn<String> get clusterId =>
      $composableBuilder(column: $table.clusterId, builder: (column) => column);

  GeneratedColumn<String> get embedding =>
      $composableBuilder(column: $table.embedding, builder: (column) => column);

  GeneratedColumn<bool> get manualClusterOverride => $composableBuilder(
    column: $table.manualClusterOverride,
    builder: (column) => column,
  );

  GeneratedColumn<String> get groupingExplanation => $composableBuilder(
    column: $table.groupingExplanation,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isPersonal => $composableBuilder(
    column: $table.isPersonal,
    builder: (column) => column,
  );
}

class $$EntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EntriesTable,
          Entry,
          $$EntriesTableFilterComposer,
          $$EntriesTableOrderingComposer,
          $$EntriesTableAnnotationComposer,
          $$EntriesTableCreateCompanionBuilder,
          $$EntriesTableUpdateCompanionBuilder,
          (Entry, BaseReferences<_$AppDatabase, $EntriesTable, Entry>),
          Entry,
          PrefetchHooks Function()
        > {
  $$EntriesTableTableManager(_$AppDatabase db, $EntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> body = const Value.absent(),
                Value<double> moodValence = const Value.absent(),
                Value<double> moodArousal = const Value.absent(),
                Value<String?> moodLabel = const Value.absent(),
                Value<String> tags = const Value.absent(),
                Value<String> objects = const Value.absent(),
                Value<String> symbolType = const Value.absent(),
                Value<String?> symbolGlyphId = const Value.absent(),
                Value<String?> symbolDoodleSvg = const Value.absent(),
                Value<double?> atlasX = const Value.absent(),
                Value<double?> atlasY = const Value.absent(),
                Value<String?> clusterId = const Value.absent(),
                Value<String?> embedding = const Value.absent(),
                Value<bool> manualClusterOverride = const Value.absent(),
                Value<String?> groupingExplanation = const Value.absent(),
                Value<bool> isPersonal = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EntriesCompanion(
                id: id,
                occurredAt: occurredAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                title: title,
                body: body,
                moodValence: moodValence,
                moodArousal: moodArousal,
                moodLabel: moodLabel,
                tags: tags,
                objects: objects,
                symbolType: symbolType,
                symbolGlyphId: symbolGlyphId,
                symbolDoodleSvg: symbolDoodleSvg,
                atlasX: atlasX,
                atlasY: atlasY,
                clusterId: clusterId,
                embedding: embedding,
                manualClusterOverride: manualClusterOverride,
                groupingExplanation: groupingExplanation,
                isPersonal: isPersonal,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime occurredAt,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<String?> title = const Value.absent(),
                Value<String?> body = const Value.absent(),
                required double moodValence,
                required double moodArousal,
                Value<String?> moodLabel = const Value.absent(),
                Value<String> tags = const Value.absent(),
                Value<String> objects = const Value.absent(),
                Value<String> symbolType = const Value.absent(),
                Value<String?> symbolGlyphId = const Value.absent(),
                Value<String?> symbolDoodleSvg = const Value.absent(),
                Value<double?> atlasX = const Value.absent(),
                Value<double?> atlasY = const Value.absent(),
                Value<String?> clusterId = const Value.absent(),
                Value<String?> embedding = const Value.absent(),
                Value<bool> manualClusterOverride = const Value.absent(),
                Value<String?> groupingExplanation = const Value.absent(),
                Value<bool> isPersonal = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EntriesCompanion.insert(
                id: id,
                occurredAt: occurredAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                title: title,
                body: body,
                moodValence: moodValence,
                moodArousal: moodArousal,
                moodLabel: moodLabel,
                tags: tags,
                objects: objects,
                symbolType: symbolType,
                symbolGlyphId: symbolGlyphId,
                symbolDoodleSvg: symbolDoodleSvg,
                atlasX: atlasX,
                atlasY: atlasY,
                clusterId: clusterId,
                embedding: embedding,
                manualClusterOverride: manualClusterOverride,
                groupingExplanation: groupingExplanation,
                isPersonal: isPersonal,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EntriesTable,
      Entry,
      $$EntriesTableFilterComposer,
      $$EntriesTableOrderingComposer,
      $$EntriesTableAnnotationComposer,
      $$EntriesTableCreateCompanionBuilder,
      $$EntriesTableUpdateCompanionBuilder,
      (Entry, BaseReferences<_$AppDatabase, $EntriesTable, Entry>),
      Entry,
      PrefetchHooks Function()
    >;
typedef $$PhotosTableCreateCompanionBuilder =
    PhotosCompanion Function({
      required String id,
      required String entryId,
      required String path,
      required String thumbPath,
      required int width,
      required int height,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$PhotosTableUpdateCompanionBuilder =
    PhotosCompanion Function({
      Value<String> id,
      Value<String> entryId,
      Value<String> path,
      Value<String> thumbPath,
      Value<int> width,
      Value<int> height,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$PhotosTableFilterComposer
    extends Composer<_$AppDatabase, $PhotosTable> {
  $$PhotosTableFilterComposer({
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

  ColumnFilters<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get thumbPath => $composableBuilder(
    column: $table.thumbPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PhotosTableOrderingComposer
    extends Composer<_$AppDatabase, $PhotosTable> {
  $$PhotosTableOrderingComposer({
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

  ColumnOrderings<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get thumbPath => $composableBuilder(
    column: $table.thumbPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PhotosTableAnnotationComposer
    extends Composer<_$AppDatabase, $PhotosTable> {
  $$PhotosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get thumbPath =>
      $composableBuilder(column: $table.thumbPath, builder: (column) => column);

  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$PhotosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PhotosTable,
          Photo,
          $$PhotosTableFilterComposer,
          $$PhotosTableOrderingComposer,
          $$PhotosTableAnnotationComposer,
          $$PhotosTableCreateCompanionBuilder,
          $$PhotosTableUpdateCompanionBuilder,
          (Photo, BaseReferences<_$AppDatabase, $PhotosTable, Photo>),
          Photo,
          PrefetchHooks Function()
        > {
  $$PhotosTableTableManager(_$AppDatabase db, $PhotosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PhotosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PhotosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PhotosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> entryId = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<String> thumbPath = const Value.absent(),
                Value<int> width = const Value.absent(),
                Value<int> height = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PhotosCompanion(
                id: id,
                entryId: entryId,
                path: path,
                thumbPath: thumbPath,
                width: width,
                height: height,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String entryId,
                required String path,
                required String thumbPath,
                required int width,
                required int height,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => PhotosCompanion.insert(
                id: id,
                entryId: entryId,
                path: path,
                thumbPath: thumbPath,
                width: width,
                height: height,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PhotosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PhotosTable,
      Photo,
      $$PhotosTableFilterComposer,
      $$PhotosTableOrderingComposer,
      $$PhotosTableAnnotationComposer,
      $$PhotosTableCreateCompanionBuilder,
      $$PhotosTableUpdateCompanionBuilder,
      (Photo, BaseReferences<_$AppDatabase, $PhotosTable, Photo>),
      Photo,
      PrefetchHooks Function()
    >;
typedef $$ClustersTableCreateCompanionBuilder =
    ClustersCompanion Function({
      required String id,
      Value<String?> label,
      required double centroidX,
      required double centroidY,
      Value<String> memberIds,
      Value<String> palette,
      Value<String> regionType,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<bool> isAiGenerated,
      Value<String?> aiExplanation,
      Value<int> rowid,
    });
typedef $$ClustersTableUpdateCompanionBuilder =
    ClustersCompanion Function({
      Value<String> id,
      Value<String?> label,
      Value<double> centroidX,
      Value<double> centroidY,
      Value<String> memberIds,
      Value<String> palette,
      Value<String> regionType,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<bool> isAiGenerated,
      Value<String?> aiExplanation,
      Value<int> rowid,
    });

class $$ClustersTableFilterComposer
    extends Composer<_$AppDatabase, $ClustersTable> {
  $$ClustersTableFilterComposer({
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

  ColumnFilters<double> get centroidX => $composableBuilder(
    column: $table.centroidX,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get centroidY => $composableBuilder(
    column: $table.centroidY,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memberIds => $composableBuilder(
    column: $table.memberIds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get palette => $composableBuilder(
    column: $table.palette,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get regionType => $composableBuilder(
    column: $table.regionType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isAiGenerated => $composableBuilder(
    column: $table.isAiGenerated,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aiExplanation => $composableBuilder(
    column: $table.aiExplanation,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ClustersTableOrderingComposer
    extends Composer<_$AppDatabase, $ClustersTable> {
  $$ClustersTableOrderingComposer({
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

  ColumnOrderings<double> get centroidX => $composableBuilder(
    column: $table.centroidX,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get centroidY => $composableBuilder(
    column: $table.centroidY,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memberIds => $composableBuilder(
    column: $table.memberIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get palette => $composableBuilder(
    column: $table.palette,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get regionType => $composableBuilder(
    column: $table.regionType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isAiGenerated => $composableBuilder(
    column: $table.isAiGenerated,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aiExplanation => $composableBuilder(
    column: $table.aiExplanation,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ClustersTableAnnotationComposer
    extends Composer<_$AppDatabase, $ClustersTable> {
  $$ClustersTableAnnotationComposer({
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

  GeneratedColumn<double> get centroidX =>
      $composableBuilder(column: $table.centroidX, builder: (column) => column);

  GeneratedColumn<double> get centroidY =>
      $composableBuilder(column: $table.centroidY, builder: (column) => column);

  GeneratedColumn<String> get memberIds =>
      $composableBuilder(column: $table.memberIds, builder: (column) => column);

  GeneratedColumn<String> get palette =>
      $composableBuilder(column: $table.palette, builder: (column) => column);

  GeneratedColumn<String> get regionType => $composableBuilder(
    column: $table.regionType,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get isAiGenerated => $composableBuilder(
    column: $table.isAiGenerated,
    builder: (column) => column,
  );

  GeneratedColumn<String> get aiExplanation => $composableBuilder(
    column: $table.aiExplanation,
    builder: (column) => column,
  );
}

class $$ClustersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ClustersTable,
          Cluster,
          $$ClustersTableFilterComposer,
          $$ClustersTableOrderingComposer,
          $$ClustersTableAnnotationComposer,
          $$ClustersTableCreateCompanionBuilder,
          $$ClustersTableUpdateCompanionBuilder,
          (Cluster, BaseReferences<_$AppDatabase, $ClustersTable, Cluster>),
          Cluster,
          PrefetchHooks Function()
        > {
  $$ClustersTableTableManager(_$AppDatabase db, $ClustersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClustersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClustersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ClustersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> label = const Value.absent(),
                Value<double> centroidX = const Value.absent(),
                Value<double> centroidY = const Value.absent(),
                Value<String> memberIds = const Value.absent(),
                Value<String> palette = const Value.absent(),
                Value<String> regionType = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> isAiGenerated = const Value.absent(),
                Value<String?> aiExplanation = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ClustersCompanion(
                id: id,
                label: label,
                centroidX: centroidX,
                centroidY: centroidY,
                memberIds: memberIds,
                palette: palette,
                regionType: regionType,
                createdAt: createdAt,
                updatedAt: updatedAt,
                isAiGenerated: isAiGenerated,
                aiExplanation: aiExplanation,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> label = const Value.absent(),
                required double centroidX,
                required double centroidY,
                Value<String> memberIds = const Value.absent(),
                Value<String> palette = const Value.absent(),
                Value<String> regionType = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<bool> isAiGenerated = const Value.absent(),
                Value<String?> aiExplanation = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ClustersCompanion.insert(
                id: id,
                label: label,
                centroidX: centroidX,
                centroidY: centroidY,
                memberIds: memberIds,
                palette: palette,
                regionType: regionType,
                createdAt: createdAt,
                updatedAt: updatedAt,
                isAiGenerated: isAiGenerated,
                aiExplanation: aiExplanation,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ClustersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ClustersTable,
      Cluster,
      $$ClustersTableFilterComposer,
      $$ClustersTableOrderingComposer,
      $$ClustersTableAnnotationComposer,
      $$ClustersTableCreateCompanionBuilder,
      $$ClustersTableUpdateCompanionBuilder,
      (Cluster, BaseReferences<_$AppDatabase, $ClustersTable, Cluster>),
      Cluster,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$EntriesTableTableManager get entries =>
      $$EntriesTableTableManager(_db, _db.entries);
  $$PhotosTableTableManager get photos =>
      $$PhotosTableTableManager(_db, _db.photos);
  $$ClustersTableTableManager get clusters =>
      $$ClustersTableTableManager(_db, _db.clusters);
}
