/// Domain model for a diary entry.
///
/// This file has NO Flutter imports - domain layer is pure Dart.
library;

/// Represents mood using the valence-arousal model.
///
/// - [valence]: pleasure dimension (-1.0 = unpleasant, 1.0 = pleasant)
/// - [arousal]: activation dimension (-1.0 = calm, 1.0 = excited)
/// - [label]: optional user-provided label (e.g., "Calm", "Anxious")
class Mood {
  final double valence;
  final double arousal;
  final String? label;

  const Mood({
    required this.valence,
    required this.arousal,
    this.label,
  })  : assert(valence >= -1.0 && valence <= 1.0),
        assert(arousal >= -1.0 && arousal <= 1.0);

  /// Neutral mood at the center of the valence-arousal space.
  static const neutral = Mood(valence: 0.0, arousal: 0.0);

  Mood copyWith({
    double? valence,
    double? arousal,
    String? label,
  }) {
    return Mood(
      valence: valence ?? this.valence,
      arousal: arousal ?? this.arousal,
      label: label ?? this.label,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Mood &&
          valence == other.valence &&
          arousal == other.arousal &&
          label == other.label;

  @override
  int get hashCode => Object.hash(valence, arousal, label);

  @override
  String toString() => 'Mood(valence: $valence, arousal: $arousal, label: $label)';
}

/// A photo attached to an entry.
class Photo {
  final String id;
  final String path;
  final String thumbPath;
  final int width;
  final int height;

  const Photo({
    required this.id,
    required this.path,
    required this.thumbPath,
    required this.width,
    required this.height,
  });

  Photo copyWith({
    String? id,
    String? path,
    String? thumbPath,
    int? width,
    int? height,
  }) {
    return Photo(
      id: id ?? this.id,
      path: path ?? this.path,
      thumbPath: thumbPath ?? this.thumbPath,
      width: width ?? this.width,
      height: height ?? this.height,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Photo &&
          id == other.id &&
          path == other.path &&
          thumbPath == other.thumbPath &&
          width == other.width &&
          height == other.height;

  @override
  int get hashCode => Object.hash(id, path, thumbPath, width, height);

  @override
  String toString() => 'Photo(id: $id, path: $path)';
}

/// The type of symbol used to represent an entry.
enum SymbolType { glyph, doodle }

/// A visual symbol for an entry - either a predefined glyph or a custom doodle.
class Symbol {
  final SymbolType type;
  final String? glyphId;
  final String? doodleSvg;

  const Symbol.glyph(this.glyphId)
      : type = SymbolType.glyph,
        doodleSvg = null;

  const Symbol.doodle(this.doodleSvg)
      : type = SymbolType.doodle,
        glyphId = null;

  /// Default symbol when none is selected.
  static const defaultSymbol = Symbol.glyph('circle');

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Symbol &&
          type == other.type &&
          glyphId == other.glyphId &&
          doodleSvg == other.doodleSvg;

  @override
  int get hashCode => Object.hash(type, glyphId, doodleSvg);

  @override
  String toString() => type == SymbolType.glyph
      ? 'Symbol.glyph($glyphId)'
      : 'Symbol.doodle(${doodleSvg?.substring(0, 20)}...)';
}

/// Atlas-specific positioning data for an entry.
///
/// These fields are derived/computed, not authoritative.
/// Deleting atlas data must NOT lose diary content.
class AtlasPosition {
  final double x;
  final double y;
  final String? clusterId;

  const AtlasPosition({
    required this.x,
    required this.y,
    this.clusterId,
  });

  static const origin = AtlasPosition(x: 0, y: 0);

  AtlasPosition copyWith({
    double? x,
    double? y,
    String? clusterId,
  }) {
    return AtlasPosition(
      x: x ?? this.x,
      y: y ?? this.y,
      clusterId: clusterId ?? this.clusterId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AtlasPosition &&
          x == other.x &&
          y == other.y &&
          clusterId == other.clusterId;

  @override
  int get hashCode => Object.hash(x, y, clusterId);

  @override
  String toString() => 'AtlasPosition(x: $x, y: $y, clusterId: $clusterId)';
}

/// Explains why an entry was grouped with others (for AI explainability).
class GroupingExplanation {
  /// IDs of similar entries that influenced this grouping.
  final List<String> similarEntries;

  /// Common themes/topics found between entries.
  final List<String> commonThemes;

  /// Human-readable explanation.
  final String? reason;

  const GroupingExplanation({
    this.similarEntries = const [],
    this.commonThemes = const [],
    this.reason,
  });

  Map<String, dynamic> toJson() => {
        'similar_entries': similarEntries,
        'common_themes': commonThemes,
        if (reason != null) 'reason': reason,
      };

  factory GroupingExplanation.fromJson(Map<String, dynamic> json) {
    return GroupingExplanation(
      similarEntries: (json['similar_entries'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      commonThemes: (json['common_themes'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      reason: json['reason'] as String?,
    );
  }

  @override
  String toString() =>
      'GroupingExplanation(similarEntries: ${similarEntries.length}, themes: $commonThemes)';
}

/// A diary entry - the core domain object.
///
/// Required for diary usability even without atlas:
/// - id, occurredAt, createdAt, title, body, mood, tags, objects, symbol, photos
///
/// Atlas-specific (derived, not authoritative):
/// - atlasPosition (x, y, clusterId)
///
/// AI-specific (opt-in features):
/// - embedding, manualClusterOverride, groupingExplanation
///
/// Privacy:
/// - isPersonal: if true, entry is hidden from widgets and public surfaces
class Entry {
  final String id;
  final DateTime occurredAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? title;
  final String? body;
  final Mood mood;
  final List<String> tags;
  final List<String> objects;
  final Symbol symbol;
  final List<Photo> photos;
  final AtlasPosition? atlasPosition;

  /// Whether this entry is personal/private.
  /// Personal entries are hidden from widgets and other public surfaces.
  final bool isPersonal;

  // AI features
  /// Text embedding vector (null if AI is disabled or not yet computed).
  final List<double>? embedding;

  /// Whether the user manually assigned this entry's cluster.
  /// If true, AI will not reassign it.
  final bool manualClusterOverride;

  /// Explanation for why this entry was grouped (for explainability).
  final GroupingExplanation? groupingExplanation;

  Entry({
    required this.id,
    required this.occurredAt,
    required this.createdAt,
    required this.updatedAt,
    this.title,
    this.body,
    required this.mood,
    List<String>? tags,
    List<String>? objects,
    Symbol? symbol,
    List<Photo>? photos,
    this.atlasPosition,
    this.isPersonal = false,
    this.embedding,
    this.manualClusterOverride = false,
    this.groupingExplanation,
  })  : tags = List.unmodifiable(tags ?? const []),
        objects = List.unmodifiable(objects ?? const []),
        symbol = symbol ?? Symbol.defaultSymbol,
        photos = List.unmodifiable(photos ?? const []);

  /// Creates a new entry with a generated ID and current timestamps.
  factory Entry.create({
    required Mood mood,
    String? title,
    String? body,
    List<String>? tags,
    List<String>? objects,
    Symbol? symbol,
    List<Photo>? photos,
    DateTime? occurredAt,
  }) {
    final now = DateTime.now();
    return Entry(
      id: _generateId(),
      occurredAt: occurredAt ?? now,
      createdAt: now,
      updatedAt: now,
      title: title,
      body: body,
      mood: mood,
      tags: tags,
      objects: objects,
      symbol: symbol,
      photos: photos,
    );
  }

  Entry copyWith({
    String? id,
    DateTime? occurredAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? title,
    String? body,
    Mood? mood,
    List<String>? tags,
    List<String>? objects,
    Symbol? symbol,
    List<Photo>? photos,
    AtlasPosition? atlasPosition,
    bool? isPersonal,
    List<double>? embedding,
    bool? manualClusterOverride,
    GroupingExplanation? groupingExplanation,
  }) {
    return Entry(
      id: id ?? this.id,
      occurredAt: occurredAt ?? this.occurredAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      title: title ?? this.title,
      body: body ?? this.body,
      mood: mood ?? this.mood,
      tags: tags ?? this.tags,
      objects: objects ?? this.objects,
      symbol: symbol ?? this.symbol,
      photos: photos ?? this.photos,
      atlasPosition: atlasPosition ?? this.atlasPosition,
      isPersonal: isPersonal ?? this.isPersonal,
      embedding: embedding ?? this.embedding,
      manualClusterOverride: manualClusterOverride ?? this.manualClusterOverride,
      groupingExplanation: groupingExplanation ?? this.groupingExplanation,
    );
  }

  /// Whether this entry has any text content.
  bool get hasContent => (title?.isNotEmpty ?? false) || (body?.isNotEmpty ?? false);

  /// Whether this entry has any photos.
  bool get hasPhotos => photos.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Entry && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Entry(id: $id, title: $title, occurredAt: $occurredAt)';
}

/// Simple ID generation - in production, use uuid package.
String _generateId() {
  final now = DateTime.now();
  return '${now.millisecondsSinceEpoch}-${now.microsecond}';
}
