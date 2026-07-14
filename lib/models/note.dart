enum NoteType { todo, thought, link, log }

enum InputSource { voice, text }

class Note {
  final String id;
  final String rawText;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? pinyinText;
  final String? pinyinShort;
  final List<String> tags;
  final String? timeHint;
  final DateTime? resolvedTime;
  final NoteType type;
  final InputSource source;
  final bool isRecurring;
  final String? recurrenceRule;
  final bool notified;

  Note({
    required this.id,
    required this.rawText,
    required this.createdAt,
    required this.updatedAt,
    this.pinyinText,
    this.pinyinShort,
    this.tags = const [],
    this.timeHint,
    this.resolvedTime,
    this.type = NoteType.thought,
    this.source = InputSource.text,
    this.isRecurring = false,
    this.recurrenceRule,
    this.notified = false,
  });

  Note copyWith({
    String? id,
    String? rawText,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? pinyinText,
    String? pinyinShort,
    List<String>? tags,
    String? timeHint,
    DateTime? resolvedTime,
    NoteType? type,
    InputSource? source,
    bool? isRecurring,
    String? recurrenceRule,
    bool? notified,
  }) {
    return Note(
      id: id ?? this.id,
      rawText: rawText ?? this.rawText,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      tags: tags ?? this.tags,
      pinyinText: pinyinText ?? this.pinyinText,
      pinyinShort: pinyinShort ?? this.pinyinShort,
      timeHint: timeHint ?? this.timeHint,
      resolvedTime: resolvedTime ?? this.resolvedTime,
      type: type ?? this.type,
      source: source ?? this.source,
      isRecurring: isRecurring ?? this.isRecurring,
      recurrenceRule: recurrenceRule ?? this.recurrenceRule,
      notified: notified ?? this.notified,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'raw_text': rawText,
        'pinyin_text': pinyinText,
        'pinyin_short': pinyinShort,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'tags': tags.join(','),
        'time_hint': timeHint,
        'resolved_time': resolvedTime?.toIso8601String(),
        'type': type.name,
        'source': source.name,
        'is_recurring': isRecurring ? 1 : 0,
        'recurrence_rule': recurrenceRule,
        'notified': notified ? 1 : 0,
      };

  factory Note.fromJson(Map<String, dynamic> json) => Note(
        id: json['id'] as String,
        rawText: json['raw_text'] as String,
        pinyinText: json['pinyin_text'] as String?,
        pinyinShort: json['pinyin_short'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
        tags: (json['tags'] as String?)?.isNotEmpty == true
            ? (json['tags'] as String).split(',')
            : [],
        timeHint: json['time_hint'] as String?,
        resolvedTime: json['resolved_time'] != null
            ? DateTime.parse(json['resolved_time'] as String)
            : null,
        type: NoteType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => NoteType.thought,
        ),
        source: InputSource.values.firstWhere(
          (e) => e.name == json['source'],
          orElse: () => InputSource.text,
        ),
        isRecurring: (json['is_recurring'] as int?) == 1,
        recurrenceRule: json['recurrence_rule'] as String?,
        notified: (json['notified'] as int?) == 1,
      );
}
