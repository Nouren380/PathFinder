// Turns a JSON list from Gemini into a list of strings.
List<String> _toList(dynamic value) {
  if (value is List) return value.map((item) => item.toString()).toList();
  return [];
}

// Turns a JSON list from Gemini into a list of maps.
List<Map<String, dynamic>> _toMaps(dynamic value) {
  if (value is List) {
    return value.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
  }
  return [];
}

// One row in "Part 02": a name and what it is for.
class LessonPart {
  final String name; // e.g. "<header>"
  final String description; // e.g. "Logo, title & top actions"

  LessonPart({required this.name, required this.description});

  factory LessonPart.fromMap(Map<String, dynamic> map) {
    return LessonPart(
      name: map['name'] ?? '',
      description: map['description'] ?? '',
    );
  }
}

// A video or a learning website. We keep the search words (not a full link),
// so the link always opens real results and is never broken.
class LessonLink {
  final String title; // e.g. "SQL Joins explained"
  final String note; // e.g. "Beginner Friendly"
  final String search; // the words we search for
  final String channel; // videos: the YouTube channel, e.g. "Elzero Web School"
  final String language; // videos: 'Arabic' or 'English'
  final String site; // websites: e.g. "W3Schools"
  final String domain; // websites: e.g. "w3schools.com"
  final String type; // websites: e.g. "Free course", "Docs", "Tutorial"

  LessonLink({
    required this.title,
    required this.note,
    required this.search,
    this.channel = '',
    this.language = 'English',
    this.site = '',
    this.domain = '',
    this.type = '',
  });

  bool get isArabic => language.toLowerCase().startsWith('ar');

  factory LessonLink.fromMap(Map<String, dynamic> map) {
    return LessonLink(
      title: '${map['title'] ?? ''}',
      note: '${map['note'] ?? ''}',
      search: '${map['search'] ?? map['title'] ?? ''}',
      channel: '${map['channel'] ?? ''}',
      language: '${map['language'] ?? 'English'}',
      site: '${map['site'] ?? ''}',
      domain: '${map['domain'] ?? ''}',
      type: '${map['type'] ?? ''}',
    );
  }
}

// One line of a code example and what it does.
class CodeLine {
  final String line;
  final String explain;

  CodeLine({required this.line, required this.explain});

  factory CodeLine.fromMap(Map<String, dynamic> map) {
    return CodeLine(
        line: '${map['line'] ?? ''}', explain: '${map['explain'] ?? ''}');
  }
}

// One step of the detailed explanation: text, an example, and the example
// explained line by line.
class LessonSection {
  final String title;
  final List<String> paragraphs;
  final String code;
  final List<CodeLine> codeLines;

  LessonSection({
    required this.title,
    required this.paragraphs,
    required this.code,
    required this.codeLines,
  });

  factory LessonSection.fromMap(Map<String, dynamic> map) {
    return LessonSection(
      title: '${map['title'] ?? ''}',
      paragraphs: _toList(map['paragraphs']),
      code: '${map['code'] ?? ''}',
      codeLines: _toMaps(map['codeLines']).map(CodeLine.fromMap).toList(),
    );
  }
}

// A common mistake and how to fix it.
class LessonMistake {
  final String mistake;
  final String fix;

  LessonMistake({required this.mistake, required this.fix});

  factory LessonMistake.fromMap(Map<String, dynamic> map) {
    return LessonMistake(
        mistake: '${map['mistake'] ?? ''}', fix: '${map['fix'] ?? ''}');
  }
}
// A full lesson for one topic, written by Gemini.
// The page shows it in the same order as the Figma design.
class Lesson {
  final List<String> prerequisites; // "Before you start"
  final String coreTitle; // Part 01 title, e.g. "What is ... & Why Use It?"
  final List<String> coreParagraphs; // Part 01 text
  final String goodLabel; // the good example tab, e.g. "Semantic HTML5"
  final String goodCode; // the good example (code or steps)
  final String badLabel; // the bad example tab, e.g. "Generic <div>"
  final String badCode; // the bad example
  final String structureTitle; // Part 02 title
  final List<LessonPart> structure; // Part 02 rows
  final String practicesTitle; // Part 03 title
  final String avoidTitle; // the common mistake
  final String avoidText;
  final String useTitle; // the right way
  final String useText;
  final List<Flashcard> flashcards;
  final List<LessonLink> videos;
  final List<LessonLink> docs;
  final List<String> summary; // points to remember
  final List<LessonSection> sections; // the detailed explanation, step by step
  final List<LessonMistake> mistakes; // common mistakes and their fixes
  final String whyNotQuestion; // a quick question chip, e.g. "Why not <div>?"
  final String notes; // the student's own notes

  Lesson({
    required this.prerequisites,
    required this.coreTitle,
    required this.coreParagraphs,
    required this.goodLabel,
    required this.goodCode,
    required this.badLabel,
    required this.badCode,
    required this.structureTitle,
    required this.structure,
    required this.practicesTitle,
    required this.avoidTitle,
    required this.avoidText,
    required this.useTitle,
    required this.useText,
    required this.flashcards,
    required this.videos,
    required this.docs,
    required this.summary,
    required this.sections,
    required this.mistakes,
    required this.whyNotQuestion,
    required this.notes,
  });

  // The whole lesson as plain text. The quizzes and the cheat sheet are made
  // from this text, so they only ask about what the lesson explained.
  String toStudyText() {
    final text = StringBuffer();
    text.writeln(coreTitle);
    text.writeln(coreParagraphs.join('\n'));
    for (final section in sections) {
      text.writeln('\n## ${section.title}');
      text.writeln(section.paragraphs.join('\n'));
      if (section.code.isNotEmpty) text.writeln('Example:\n${section.code}');
      for (final line in section.codeLines) {
        text.writeln('${line.line} -> ${line.explain}');
      }
    }
    if (goodCode.isNotEmpty) text.writeln('\nRight way ($goodLabel):\n$goodCode');
    if (badCode.isNotEmpty) text.writeln('Wrong way ($badLabel):\n$badCode');
    for (final part in structure) {
      text.writeln('${part.name}: ${part.description}');
    }
    text.writeln('Avoid: $avoidTitle - $avoidText');
    text.writeln('Use instead: $useTitle - $useText');
    for (final mistake in mistakes) {
      text.writeln('Mistake: ${mistake.mistake} / Fix: ${mistake.fix}');
    }
    text.writeln('Summary: ${summary.join(' | ')}');
    return text.toString();
  }

  factory Lesson.fromMap(Map<String, dynamic> map, String notes) {
    return Lesson(
      prerequisites: _toList(map['prerequisites']),
      coreTitle: map['coreTitle'] ?? '',
      coreParagraphs: _toList(map['coreParagraphs']),
      goodLabel: map['goodLabel'] ?? 'Good',
      goodCode: map['goodCode'] ?? '',
      badLabel: map['badLabel'] ?? 'Bad',
      badCode: map['badCode'] ?? '',
      structureTitle: map['structureTitle'] ?? '',
      structure: _toMaps(map['structure']).map(LessonPart.fromMap).toList(),
      practicesTitle: map['practicesTitle'] ?? '',
      avoidTitle: map['avoidTitle'] ?? '',
      avoidText: map['avoidText'] ?? '',
      useTitle: map['useTitle'] ?? '',
      useText: map['useText'] ?? '',
      flashcards: _toMaps(map['flashcards']).map(Flashcard.fromMap).toList(),
      videos: _toMaps(map['videos']).map(LessonLink.fromMap).toList(),
      docs: _toMaps(map['docs']).map(LessonLink.fromMap).toList(),
      summary: _toList(map['summary']),
      sections: _toMaps(map['sections']).map(LessonSection.fromMap).toList(),
      mistakes: _toMaps(map['mistakes']).map(LessonMistake.fromMap).toList(),
      whyNotQuestion: map['whyNotQuestion'] ?? 'Why is this important?',
      notes: notes,
    );
  }
}

// One review card: a question on the front, the answer on the back.
class Flashcard {
  final String front;
  final String back;

  Flashcard({required this.front, required this.back});

  factory Flashcard.fromMap(Map<String, dynamic> map) {
    return Flashcard(front: map['front'] ?? '', back: map['back'] ?? '');
  }
}

// A quiz question the student answered wrong.
class Mistake {
  final String id;
  final String topic;
  final String question;
  final String yourAnswer;
  final String correctAnswer;

  Mistake({
    required this.id,
    required this.topic,
    required this.question,
    required this.yourAnswer,
    required this.correctAnswer,
  });

  factory Mistake.fromMap(Map<String, dynamic> map, String id) {
    return Mistake(
      id: id,
      topic: map['topic'] ?? '',
      question: map['question'] ?? '',
      yourAnswer: map['yourAnswer'] ?? '',
      correctAnswer: map['correctAnswer'] ?? '',
    );
  }
}

// A finished quiz or exam, shown in "Exams & Mistakes" on the Progress page.
class ExamResult {
  final String title;
  final int score; // correct answers
  final int total;

  ExamResult({required this.title, required this.score, required this.total});

  int get mistakes => total - score;
  int get percent => total == 0 ? 0 : (score * 100 / total).round();

  factory ExamResult.fromMap(Map<String, dynamic> map) {
    return ExamResult(
      title: map['title'] ?? '',
      score: map['score'] ?? 0,
      total: map['total'] ?? 0,
    );
  }
}
