import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../ai_service.dart';
import '../../../shared/app_settings.dart';
import 'lesson_model.dart';

// Repository for the study content:
//   - Gemini (through AIService) writes lessons, cards and interview questions.
//   - Firestore saves lessons, notes, mistakes, language and the leaderboard.
class StudyRepository {
  final AIService _aiService = AIService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User get _user => FirebaseAuth.instance.currentUser!;

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      _firestore.collection('users').doc(_user.uid);

  // Gemini sometimes wraps JSON in ```json ... ``` so we remove that.
  dynamic _readJson(String answer) {
    final cleanJson =
        answer.replaceAll('```json', '').replaceAll('```', '').trim();
    try {
      return jsonDecode(cleanJson);
    } catch (e) {
      throw Exception(answer.startsWith('Failed to connect')
          ? answer
          : 'Gemini did not return a valid answer. Try again.');
    }
  }

  // ---------- Language ----------

  Future<void> loadLanguage() async {
    final doc = await _userDoc.get();
    AppSettings.language = doc.data()?['language'] ?? 'English';
  }

  Future<void> saveLanguage(String language) async {
    AppSettings.language = language;
    await _userDoc.set({'language': language}, SetOptions(merge: true));
  }

  // ---------- Lessons (saved in users/{uid}/lessons/{lessonId}) ----------

  // Returns the saved lesson, or asks Gemini to write a new one.
  // The JSON keys match the parts of the Topic Lesson page in the design.
  Future<Lesson> getLesson({
    required String lessonId,
    required String roadmapTitle,
    required String topic,
    required String phase,
    required String level,
  }) async {
    final lessonDoc = _userDoc.collection('lessons').doc(lessonId);
    final saved = (await lessonDoc.get()).data();
    final notes = saved?['notes'] ?? '';

    // Use the saved lesson if it is in the same language and the new
    // (detailed) format. Otherwise Gemini writes it again.
    if (saved != null &&
        saved['lesson'] != null &&
        saved['lesson']['sections'] != null &&
        saved['language'] == AppSettings.language) {
      return Lesson.fromMap(saved['lesson'], notes);
    }

    final prompt = '''
You are an excellent, patient teacher. Write a COMPLETE, DETAILED lesson about
"$topic" (from the phase "$phase" of the "$roadmapTitle" roadmap) for a $level
student. The student must be able to STUDY from this lesson alone and then
answer any exam question about it. Explain step by step, with full sentences,
not just short notes. Every new word must be explained the first time it is used.

Reply with JSON only, no extra text, in exactly this format:
{
  "prerequisites": ["2 short things to know first"],
  "coreTitle": "a question title, e.g. What is SQL & Why Use It?",
  "coreParagraphs": [
    "paragraph 1: what it is, in simple words",
    "paragraph 2: the problem it solves, with a real-life example",
    "paragraph 3: how it works in general and why it is useful"
  ],
  "sections": [
    {
      "title": "Step title, e.g. 1. Creating a table",
      "paragraphs": ["2 to 3 detailed paragraphs that explain this part"],
      "code": "a short example (max 10 lines), or numbered steps if no code",
      "codeLines": [{"line": "one line of the example", "explain": "what this line does"}]
    }
  ],
  "goodLabel": "short name of the right way",
  "goodCode": "a short example of the right way (max 8 lines)",
  "badLabel": "short name of the wrong way",
  "badCode": "the same example done the wrong way (max 8 lines)",
  "structureTitle": "Key terms title, e.g. Key terms you must know",
  "structure": [{"name": "a key term", "description": "its meaning in one full sentence"}],
  "practicesTitle": "Best practice title",
  "avoidTitle": "the most common mistake in 2 to 4 words",
  "avoidText": "why it is bad, one sentence",
  "useTitle": "the right way in 2 to 4 words",
  "useText": "what to do instead, one sentence",
  "mistakes": [{"mistake": "a common beginner mistake", "fix": "how to fix it"}],
  "summary": ["5 short points to remember"],
  "flashcards": [{"front": "short question", "back": "short answer"}],
  "videos": [
    {"language": "Arabic", "channel": "a well-known Arabic YouTube channel that teaches this well", "title": "what the video explains", "note": "e.g. Beginner friendly", "search": "short topic words to search"},
    {"language": "English", "channel": "a well-known English YouTube channel that teaches this well", "title": "what the video explains", "note": "e.g. Full course", "search": "short topic words to search"}
  ],
  "docs": [
    {"site": "website name", "domain": "website domain, e.g. w3schools.com", "type": "Free course or Docs or Tutorial", "title": "the page about this topic", "note": "what the student will learn there, one line", "search": "short topic words to search on that site"}
  ],
  "whyNotQuestion": "a short question a student may ask about this topic"
}
Rules:
- Write 4 to 6 sections. Each section covers ONE part of the topic, in order.
- Every section with code has codeLines explaining EVERY line of the code.
- 5 to 6 key terms, 3 mistakes, 6 flashcards.
- Exactly 2 Arabic videos and 2 English videos, from famous channels with many
  views (for example Elzero Web School, Codezilla, freeCodeCamp.org,
  Programming with Mosh, Traversy Media, Bro Code, or the best channel of the field).
- 4 docs from free learning websites that really have this topic, like
  W3Schools, MDN, freeCodeCamp, GeeksforGeeks, Udemy (free courses), Coursera,
  Khan Academy, Kaggle Learn, or the official documentation of the tool.
- Keep goodLabel, badLabel and every key term name short (1 to 3 words).
- In the paragraphs, put code words between backticks like `SELECT`
  and important words between double stars like **Primary Key**.
- Code, channel names, site names and domains stay in English.
${AppSettings.languageNote}
''';

    final data = _readJson(await _aiService.askAI(prompt));
    await lessonDoc.set({
      'lesson': data,
      'language': AppSettings.language,
      'notes': notes,
    });
    return Lesson.fromMap(data, notes);
  }

  // The saved lessons as text (for quizzes, exams and the cheat sheet),
  // so they only use what the student really studied.
  Future<String> getStudyText(List<String> lessonIds) async {
    final text = StringBuffer();
    for (final id in lessonIds) {
      final saved = (await _userDoc.collection('lessons').doc(id).get()).data();
      if (saved == null || saved['lesson'] == null) continue;
      final lesson = Lesson.fromMap(Map<String, dynamic>.from(saved['lesson']), '');
      text.writeln('===== LESSON =====');
      text.writeln(lesson.toStudyText());
    }
    return text.toString();
  }
  Future<void> saveNotes(String lessonId, String notes) async {
    await _userDoc
        .collection('lessons')
        .doc(lessonId)
        .set({'notes': notes}, SetOptions(merge: true));
  }

  // "Explain it differently": a simpler explanation with an analogy.
  Future<String> explainDifferently(String topic, String level) async {
    return _aiService.askAI('''
A $level student did not understand "$topic".
Explain it again in a different way, using a simple analogy from daily life.
Keep it short (one paragraph). Do not use markdown symbols like * or #.
${AppSettings.languageNote}
''');
  }

  // "Ask Gemini AI Tutor" on the lesson page.
  Future<String> askTutor(String topic, String level, String question) async {
    return _aiService.askAI('''
You are a friendly tutor. A $level student is studying "$topic" and asks:
"$question"
Answer in 3 to 5 short sentences. Do not use markdown symbols like * or #.
${AppSettings.languageNote}
''');
  }

  // ---------- AI Skill Matcher ----------

  // Picks the best track for the student from their 3 answers.
  Future<String> matchTrack(List<String> answers, List<String> tracks) async {
    return _aiService.askAI('''
A student answered 3 questions about what they enjoy:
${answers.join('\n')}
Pick the ONE best software track for them from this list:
${tracks.join(', ')}.
Start with the track name on the first line, written exactly as in the list
(in English), then 2 short sentences why.
Do not use markdown symbols like * or #.
${AppSettings.languageNote}
''');
  }

  // ---------- Exam results (saved in users/{uid}/exams) ----------

  Future<void> saveExamResult(String title, int score, int total) async {
    await _userDoc.collection('exams').add({
      'title': title,
      'score': score,
      'total': total,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<List<ExamResult>> getExamResults() async {
    final snapshot = await _userDoc
        .collection('exams')
        .orderBy('createdAt', descending: true)
        .limit(5)
        .get();
    return snapshot.docs.map((doc) => ExamResult.fromMap(doc.data())).toList();
  }

  // ---------- Study activity per day (users/{uid}.activity) ----------

  String _dateText(DateTime date) => '${date.year}-${date.month}-${date.day}';

  // Adds 1 to today's count (a lesson opened or a quiz taken).
  Future<void> recordActivity() async {
    await _userDoc.set({
      'activity': {_dateText(DateTime.now()): FieldValue.increment(1)},
    }, SetOptions(merge: true));
  }

  // The counts of the last [days] days, oldest first (the last one is today).
  Future<List<int>> getActivity(int days) async {
    final data = (await _userDoc.get()).data() ?? {};
    final Map activity = data['activity'] ?? {};
    final counts = <int>[];
    for (int i = days - 1; i >= 0; i--) {
      final day = DateTime.now().subtract(Duration(days: i));
      final value = activity[_dateText(day)] ?? 0;
      counts.add(value is int ? value : (value as num).toInt());
    }
    return counts;
  }

  // ---------- Flashcards ----------

  Future<List<Flashcard>> generateFlashcards(String topic, String level) async {
    final prompt = '''
Create 5 flashcards to review "$topic" for a $level student.
Reply with JSON only, no extra text, in exactly this format:
[
  {"front": "short question", "back": "short answer"}
]
${AppSettings.languageNote}
''';
    final List data = _readJson(await _aiService.askAI(prompt));
    return data.map((item) => Flashcard.fromMap(item)).toList();
  }

  // ---------- Mistakes (saved in users/{uid}/mistakes) ----------

  Future<void> saveMistake({
    required String topic,
    required String question,
    required String yourAnswer,
    required String correctAnswer,
  }) async {
    await _userDoc.collection('mistakes').add({
      'topic': topic,
      'question': question,
      'yourAnswer': yourAnswer,
      'correctAnswer': correctAnswer,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<List<Mistake>> getMistakes() async {
    final snapshot = await _userDoc
        .collection('mistakes')
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => Mistake.fromMap(doc.data(), doc.id))
        .toList();
  }

  Future<void> deleteMistake(String id) async {
    await _userDoc.collection('mistakes').doc(id).delete();
  }

  // ---------- Mock interview ----------

  // 3 questions, each with a small hint.
  Future<List<Map<String, dynamic>>> generateInterviewQuestions(
      String roadmapTitle, List<String> doneTopics) async {
    final prompt = '''
You are a job interviewer. The student finished these topics from the
"$roadmapTitle" roadmap: ${doneTopics.join(', ')}.
Ask 3 real interview questions about these topics (from easy to harder).
Reply with JSON only, no extra text, in exactly this format:
[{"question": "the question", "hint": "a small hint, max 10 words", "level": "Easy or Medium or Hard"}]
${AppSettings.languageNote}
''';
    final List data = _readJson(await _aiService.askAI(prompt));
    return data.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
  }

  // Scores every answer out of 10, with what was good, what is missing
  // and a model answer.
  Future<Map<String, dynamic>> evaluateInterview(
      List<String> questions, List<String> answers) async {
    String text = '';
    for (int i = 0; i < questions.length; i++) {
      text += 'Question ${i + 1}: ${questions[i]}\n'
          'Answer: ${answers[i].isEmpty ? '(no answer)' : answers[i]}\n\n';
    }
    final data = _readJson(await _aiService.askAI('''
You are a kind but honest job interviewer. Here are a student's answers:

$text
Reply with JSON only, no extra text, in exactly this format:
{
  "answers": [{"score": 7, "good": "what was good", "missing": "what is missing", "ideal": "a short model answer"}],
  "overall": 21,
  "verdict": "one short sentence about the whole interview",
  "tip": "one tip to do better next time"
}
score is 0 to 10 for each answer; overall is the sum.
${AppSettings.languageNote}
'''));
    return Map<String, dynamic>.from(data);
  }

  // ---------- CV skills (ATS friendly) ----------

  Future<Map<String, dynamic>> generateCv({
    required String roadmapTitle,
    required String goal,
    required List<String> doneTopics,
    required List<String> projects,
  }) async {
    final data = _readJson(await _aiService.askAI('''
You are a professional CV writer and an expert in ATS (Applicant Tracking
Systems) that companies use to filter CVs.
A student finished these topics of the "$roadmapTitle" roadmap:
${doneTopics.join(', ')}.
Their goal: ${goal.isEmpty ? roadmapTitle : goal}.
Projects they practiced: ${projects.isEmpty ? 'none yet' : projects.join(', ')}.
Write the CV parts ONLY from these topics (do not invent experience).
Reply with JSON only, no extra text, in exactly this format:
{
  "jobTitle": "the best target job title",
  "summary": "a 2 to 3 sentence professional summary with ATS keywords",
  "skills": [{"group": "e.g. Languages / Tools / Concepts", "items": ["skill"]}],
  "projects": [{"name": "project name", "bullets": ["action verb + what was built + tools + result"]}],
  "keywords": ["8 to 12 ATS keywords for this job"],
  "tips": ["4 short tips so the CV passes ATS filters"]
}
The CV parts (jobTitle, summary, skills, projects, keywords) are ALWAYS in
English, because companies read CVs in English.
Only the "tips" follow this rule: ${AppSettings.languageNote}
'''));
    return Map<String, dynamic>.from(data);
  }

  // ---------- Cheat sheet of a phase (from the studied lessons) ----------

  Future<Map<String, dynamic>> generateCheatSheet(
      String phaseTitle, String studyText) async {
    final data = _readJson(await _aiService.askAI('''
Make a one-page cheat sheet of the phase "$phaseTitle".
Use ONLY the lessons below (the student studied exactly these lessons).
----- LESSONS -----
$studyText
----- END -----
Reply with JSON only, no extra text, in exactly this format:
{
  "topics": [
    {
      "name": "topic name",
      "points": ["3 to 5 key points to remember"],
      "code": "the most important code or command of this topic (max 5 lines), or empty",
      "terms": ["3 to 5 key terms"],
      "warning": "the most common mistake, one sentence"
    }
  ]
}
One item in "topics" for each lesson. Put code words between backticks.
${AppSettings.languageNote}
'''));
    return Map<String, dynamic>.from(data);
  }

  // ---------- Phase project with a code editor ----------

  // users/{uid}/projects/{projectId}: the project, the code and the done steps.
  Future<Map<String, dynamic>?> getSavedProject(String projectId) async {
    final doc = await _userDoc.collection('projects').doc(projectId).get();
    final data = doc.data();
    if (data == null || data['language'] != AppSettings.language) return null;
    return data;
  }

  Future<void> saveProject(String projectId, Map<String, dynamic> data) async {
    await _userDoc
        .collection('projects')
        .doc(projectId)
        .set({...data, 'language': AppSettings.language}, SetOptions(merge: true));
  }

  Future<Map<String, dynamic>> generateProject({
    required String roadmapTitle,
    required String phaseTitle,
    required List<String> topics,
    required String level,
  }) async {
    final data = _readJson(await _aiService.askAI('''
A $level student finished the phase "$phaseTitle" of the "$roadmapTitle"
roadmap. Topics: ${topics.join(', ')}.
Give ONE small practical project that uses these topics and can be written in
a small code editor (one file).
Reply with JSON only, no extra text, in exactly this format:
{
  "title": "project name",
  "idea": "what the project does, 2 sentences",
  "codeLanguage": "the programming language, e.g. Python, SQL, JavaScript",
  "steps": [{"title": "short step title", "task": "what to write in this step"}],
  "starterCode": "a few starting lines with comments (max 10 lines)",
  "success": "how the student knows they succeeded"
}
Use 4 to 6 steps. Code and codeLanguage stay in English.
${AppSettings.languageNote}
'''));
    return Map<String, dynamic>.from(data);
  }

  // "Run": Gemini acts like the terminal and gives the output of the code.
  Future<Map<String, dynamic>> runCode(String codeLanguage, String code) async {
    final data = _readJson(await _aiService.askAI('''
Act exactly like a $codeLanguage interpreter / terminal.
Run this code in your head, step by step, and give the EXACT output that a real
terminal would print. For SQL, show result tables as plain text tables.
If the code has an error, give the exact error message a real terminal prints.
----- CODE -----
$code
----- END -----
Reply with JSON only, no extra text, in exactly this format:
{"output": "the exact terminal output", "error": false, "explain": ""}
If there is an error: "error": true and "explain" says in 1 to 2 sentences
where the mistake is and how to fix it (${AppSettings.language == 'Arabic' ? 'in Egyptian Arabic' : 'in English'}).
'''));
    return Map<String, dynamic>.from(data);
  }

  // "Check my code": does the code do the current step of the project?
  Future<Map<String, dynamic>> reviewCode(
      String projectTitle, String step, String code) async {
    final data = _readJson(await _aiService.askAI('''
A student is building the project "$projectTitle".
The current step is: "$step".
Their code:
$code
Does the code complete this step? Be kind and short.
Reply with JSON only, no extra text, in exactly this format:
{"passed": true, "feedback": "2 to 3 sentences: what is good and what to change"}
${AppSettings.languageNote}
'''));
    return Map<String, dynamic>.from(data);
  }
  // ---------- Leaderboard (saved in leaderboard/{uid}) ----------

  Future<void> updateLeaderboard(int topicsDone) async {
    await _firestore.collection('leaderboard').doc(_user.uid).set({
      'name': _user.displayName ?? 'Student',
      'topicsDone': topicsDone,
    });
  }

  Future<List<Map<String, dynamic>>> getLeaderboard() async {
    final snapshot = await _firestore
        .collection('leaderboard')
        .orderBy('topicsDone', descending: true)
        .limit(10)
        .get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return data;
    }).toList();
  }
}
