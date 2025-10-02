class Entry {
  final int? id;
  final String title;
  final String content;
  final String habitType; // ejemplo: 'Ejercicio', 'Agua', 'Meditación'
  final bool completed;
  final int date; // guardamos en millisecondsSinceEpoch (normalizar a medianoche)

  Entry({
    this.id,
    required this.title,
    required this.content,
    required this.habitType,
    this.completed = false,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'habitType': habitType,
      'completed': completed ? 1 : 0,
      'date': date,
    };
  }

  factory Entry.fromMap(Map<String, dynamic> map) {
    return Entry(
      id: map['id'] as int?,
      title: map['title'] as String,
      content: map['content'] as String,
      habitType: map['habitType'] as String,
      completed: (map['completed'] as int) == 1,
      date: map['date'] as int,
    );
  }

  Entry copyWith({
    int? id,
    String? title,
    String? content,
    String? habitType,
    bool? completed,
    int? date,
  }) {
    return Entry(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      habitType: habitType ?? this.habitType,
      completed: completed ?? this.completed,
      date: date ?? this.date,
    );
  }
}