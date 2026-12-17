import 'package:flutter/material.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/tracks.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../data/study_repository.dart';

// AI Skill Matcher: 3 quick questions, then Gemini picks the best track.
// Same idea as the AI screen from the lecture: _isLoading + setState.
class SkillMatcherPage extends StatefulWidget {
  final void Function(String trackName) onPick;

  const SkillMatcherPage({super.key, required this.onPick});

  @override
  State<SkillMatcherPage> createState() => _SkillMatcherPageState();
}

class _SkillMatcherPageState extends State<SkillMatcherPage> {
  final StudyRepository _repository = StudyRepository();

  // English questions are also sent to Gemini.
  static const List<String> _questions = [
    'What do you enjoy the most?',
    'Which kind of work sounds fun?',
    'How do you like to see your results?',
  ];

  static const List<String> _questionsArabic = [
    'إيه أكتر حاجة بتحب تعملها؟',
    'أنهي نوع شغل شكله ممتع ليك؟',
    'بتحب تشوف نتيجة شغلك إزاي؟',
  ];

  static const List<List<String>> _choices = [
    [
      'Designing beautiful screens',
      'Solving logic and data problems',
      'Working with hardware & devices',
      'Math and smart predictions',
    ],
    [
      'Building apps people use',
      'Making servers fast and safe',
      'Automating & deploying systems',
      'Finding bugs before users do',
    ],
    [
      'I want to see it right away',
      'Numbers and dashboards',
      'A system that runs by itself',
      'A device that moves or reacts',
    ],
  ];

  static const List<List<String>> _choicesArabic = [
    ['أصمم شاشات حلوة', 'أحل مشاكل منطق وداتا', 'أشتغل على أجهزة وهاردوير', 'رياضيات وتوقعات ذكية'],
    ['أعمل أبلكيشن الناس تستخدمه', 'أخلي السيرفرات سريعة وآمنة', 'أعمل أتمتة وأنشر سيستمز', 'ألاقي الأخطاء قبل المستخدم'],
    ['عايز أشوفها على طول', 'أرقام وداشبوردز', 'سيستم بيشتغل لوحده', 'جهاز بيتحرك أو بيتفاعل'],
  ];

  String _choiceText(int q, int c) => AppSettings.tr(_choices[q][c], _choicesArabic[q][c]);

  final List<String> _answers = ['', '', ''];
  String _result = '';
  String _trackName = '';
  bool _isLoading = false;

  void _match() async {
    setState(() {
      _isLoading = true;
      _result = '';
    });
    final names = softwareTracks.map((t) => t.name).toList();
    final answer = await _repository.matchTrack(
      [for (int i = 0; i < 3; i++) '${_questions[i]} ${_answers[i]}'],
      names,
    );
    // Find which track name Gemini wrote.
    String found = '';
    for (final name in names) {
      if (answer.contains(name)) {
        found = name;
        break;
      }
    }
    setState(() {
      _result = answer;
      _trackName = found;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            PfHeader(
              title: AppSettings.tr('AI Skill Matcher', 'اختار التراك المناسب'),
              subtitle: AppSettings.tr('Answer 3 fun questions', 'جاوب على 3 أسئلة'),
              showBack: true,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int q = 0; q < 3; q++)
                    PfCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PfLabel(AppSettings.tr('Question ${q + 1} of 3', 'سؤال ${q + 1} من 3')),
                          const SizedBox(height: 4),
                          Text(AppSettings.tr(_questions[q], _questionsArabic[q]),
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (int c = 0; c < _choices[q].length; c++)
                                ChoiceChip(
                                  label: Text(_choiceText(q, c)),
                                  selected: _answers[q] == _choices[q][c],
                                  onSelected: (_) => setState(
                                      () => _answers[q] = _choices[q][c]),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  PfButton(
                    text: AppSettings.tr('Find my track', 'اختارلي التراك'),
                    icon: Icons.auto_awesome,
                    onPressed: _answers.contains('') || _isLoading
                        ? null
                        : _match,
                  ),
                  const SizedBox(height: 16),
                  if (_isLoading)
                    const Center(child: CircularProgressIndicator()),
                  if (_result.isNotEmpty)
                    PfCard(
                      color: AppColors.soft(context, AppColors.primaryLight),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PfLabel(AppSettings.tr('Gemini recommends', 'Gemini بيرشّحلك')),
                          const SizedBox(height: 6),
                          Text(_result,
                              textDirection: AppSettings.textDirection,
                              style: const TextStyle(height: 1.5)),
                          if (_trackName.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            PfButton(
                              text: '${AppSettings.tr('Open', 'افتح')} $_trackName',
                              arrow: true,
                              onPressed: () {
                                Navigator.pop(context);
                                widget.onPick(_trackName);
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
