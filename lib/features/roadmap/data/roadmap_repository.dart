import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../ai_service.dart';
import '../../../shared/app_settings.dart';
import 'quiz_model.dart';
import 'roadmap_model.dart';

// Repository: gets and saves roadmaps.
//   - Gemini (through AIService) creates new roadmaps.
//   - Firestore stores them in: users/{uid}/roadmaps/{roadmapId}
class RoadmapRepository {
  final AIService _aiService = AIService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _roadmaps {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return _firestore.collection('users').doc(uid).collection('roadmaps');
  }

  // Ask Gemini to build a roadmap and read its JSON answer.
  Future<Roadmap> generateRoadmap(String topic, String level) async {
    final prompt = '''
Create a learning roadmap for "$topic" for a $level learner.
Reply with JSON only, no extra text, in exactly this format:
{
  "title": "short track title, e.g. Frontend Development",
  "description": "one sentence about what the student will be able to do",
  "level": "$level",
  "duration": "e.g. 4 - 6 Mos",
  "sections": [
    {
      "title": "module name, e.g. HTML5 & Semantic Web",
      "subtitle": "2 to 4 key words, e.g. Document Structure & ARIA",
      "modules": [
        {"title": "lesson name, e.g. Semantic tags, headings & landmarks",
         "description": "what to learn in one sentence"}
      ]
    }
  ],
  "project": {
    "title": "Mini-Project: short name, e.g. Portfolio Skeleton",
    "subtitle": "Phase 1 Hands-On · the 2 main skills it uses",
    "steps": ["step 1", "step 2", "Success criteria: how to check it works"]
  }
}
Use exactly 4 sections (modules) and 2 to 3 lessons in each module.
The project practices the first 2 modules and has exactly 3 steps.
${AppSettings.languageNote}
''';

    final answer = await _aiService.askAI(prompt);

    // Gemini sometimes wraps JSON in ```json ... ``` so we remove that.
    final cleanJson = answer.replaceAll('```json', '').replaceAll('```', '').trim();

    try {
      final data = jsonDecode(cleanJson);
      data['language'] = AppSettings.language; // the language it is written in
      return Roadmap.fromMap(data, '');
    } catch (e) {
      throw Exception(answer.startsWith('Failed to connect')
          ? answer
          : 'Gemini did not return a valid roadmap. Try again.');
    }
  }

  // Ask Gemini for multiple-choice questions about one topic
  // (3 for a topic quiz, more for a phase exam).
  Future<List<QuizQuestion>> generateQuiz(
      String roadmapTitle, String moduleTitle,
      {int count = 3, String studyText = ''}) async {
    // With the lesson text, the questions come ONLY from what was explained.
    final source = studyText.trim().isEmpty
        ? ''
        : '''
The student studied ONLY the lesson text below. Every question MUST be
answerable from this text alone (same facts, same examples, same terms).
Do not ask about anything that is not in the text.
----- LESSON TEXT -----
$studyText
----- END -----
''';
    final prompt = '''
Create exactly $count multiple-choice questions to test a student who studied
"$moduleTitle" (part of the "$roadmapTitle" roadmap).
$source
Mix easy and medium questions: definitions, "what does this code do",
and "which is the right way". Each question has 4 clear options.
Reply with JSON only, no extra text, in exactly this format:
[
  {"question": "the question", "options": ["A", "B", "C", "D"], "answerIndex": 0}
]
answerIndex is the index (0 to 3) of the correct option.
${AppSettings.languageNote}
''';

    final answer = await _aiService.askAI(prompt);
    final cleanJson = answer.replaceAll('```json', '').replaceAll('```', '').trim();

    try {
      final List data = jsonDecode(cleanJson);
      return data.map((item) => QuizQuestion.fromMap(item)).toList();
    } catch (e) {
      throw Exception(answer.startsWith('Failed to connect')
          ? answer
          : 'Gemini did not return a valid quiz. Try again.');
    }
  }

  // ---------- Study streak (saved in users/{uid}) ----------

  DocumentReference<Map<String, dynamic>> get _userDoc {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return _firestore.collection('users').doc(uid);
  }

  // The active track (users/{uid}.activeRoadmap).
  Future<String> getActiveId() async {
    final doc = await _userDoc.get();
    return doc.data()?['activeRoadmap'] ?? '';
  }

  Future<void> saveActiveId(String id) async {
    await _userDoc.set({'activeRoadmap': id}, SetOptions(merge: true));
  }

  String _dateText(DateTime date) => '${date.year}-${date.month}-${date.day}';

  // Returns how many days in a row the user has studied.
  Future<int> getStreak() async {
    final doc = await _userDoc.get();
    final data = doc.data() ?? {};
    final lastDay = data['lastStudyDay'] ?? '';
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));

    // If the user missed a day, the streak is broken.
    if (lastDay == _dateText(now) || lastDay == _dateText(yesterday)) {
      return data['streak'] ?? 0;
    }
    return 0;
  }

  // Called when the user finishes a topic. Returns the new streak.
  Future<int> recordStudyDay() async {
    final doc = await _userDoc.get();
    final data = doc.data() ?? {};
    final lastDay = data['lastStudyDay'] ?? '';
    int streak = data['streak'] ?? 0;

    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));

    if (lastDay == _dateText(now)) {
      return streak; // already counted today
    } else if (lastDay == _dateText(yesterday)) {
      streak = streak + 1; // studied yesterday too
    } else {
      streak = 1; // new streak
    }

    await _userDoc.set(
      {'streak': streak, 'lastStudyDay': _dateText(now)},
      SetOptions(merge: true),
    );
    return streak;
  }

  Future<List<Roadmap>> getRoadmaps() async {
    final snapshot =
        await _roadmaps.orderBy('createdAt', descending: true).get();
    return snapshot.docs
        .map((doc) => Roadmap.fromMap(doc.data(), doc.id))
        .toList();
  }

  Future<String> saveRoadmap(Roadmap roadmap) async {
    final data = roadmap.toMap();
    data['createdAt'] = FieldValue.serverTimestamp();
    final doc = await _roadmaps.add(data);
    return doc.id;
  }

  Future<void> updateRoadmap(Roadmap roadmap) async {
    await _roadmaps.doc(roadmap.id).update(roadmap.toMap());
  }

  // Translates the text of a saved roadmap to the chosen language.
  // The progress (done topics, passed exams) and the track stay the same.
  Future<Roadmap> translateRoadmap(Roadmap roadmap) async {
    final texts = {
      'title': roadmap.title,
      'description': roadmap.description,
      'duration': roadmap.duration,
      'sections': [
        for (final section in roadmap.sections)
          {
            'title': section.title,
            'subtitle': section.subtitle,
            'modules': [
              for (final module in section.modules)
                {'title': module.title, 'description': module.description},
            ],
          },
      ],
      'project': {
        'title': roadmap.projectTitle,
        'subtitle': roadmap.projectSubtitle,
        'steps': roadmap.projectSteps,
      },
    };
    final answer = await _aiService.askAI('''
Translate the text values of this JSON. Keep exactly the same keys, the same
number of items and the same order. Keep technical words and names in English.
Reply with JSON only, no extra text.
${AppSettings.languageNote}
${jsonEncode(texts)}
''');
    final cleanJson =
        answer.replaceAll('```json', '').replaceAll('```', '').trim();
    final Map<String, dynamic> t = jsonDecode(cleanJson);

    // Put the translated text back, keeping the progress of each item.
    final data = roadmap.toMap();
    data['title'] = t['title'] ?? roadmap.title;
    data['description'] = t['description'] ?? roadmap.description;
    data['duration'] = t['duration'] ?? roadmap.duration;
    final List newSections = t['sections'] ?? [];
    for (int s = 0; s < data['sections'].length && s < newSections.length; s++) {
      final section = data['sections'][s];
      section['title'] = newSections[s]['title'] ?? section['title'];
      section['subtitle'] = newSections[s]['subtitle'] ?? section['subtitle'];
      final List newModules = newSections[s]['modules'] ?? [];
      for (int m = 0; m < section['modules'].length && m < newModules.length; m++) {
        section['modules'][m]['title'] =
            newModules[m]['title'] ?? section['modules'][m]['title'];
        section['modules'][m]['description'] =
            newModules[m]['description'] ?? section['modules'][m]['description'];
      }
    }
    final project = t['project'] ?? {};
    data['project'] = {
      'title': project['title'] ?? roadmap.projectTitle,
      'subtitle': project['subtitle'] ?? roadmap.projectSubtitle,
      'steps': project['steps'] ?? roadmap.projectSteps,
    };
    data['language'] = AppSettings.language;
    return Roadmap.fromMap(data, roadmap.id);
  }

  Future<void> deleteRoadmap(String id) async {
    await _roadmaps.doc(id).delete();
  }
}
