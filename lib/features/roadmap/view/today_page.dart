import 'package:flutter/material.dart';

import '../../../ai_service.dart';
import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../../login/data/auth_repository.dart';
import '../data/roadmap_model.dart';

// "What should I study today?"
// Gemini gets the user's goal, level and real progress, then plans today.
class TodayPage extends StatefulWidget {
  final List<Roadmap> roadmaps;

  const TodayPage({super.key, required this.roadmaps});

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  final AIService _aiService = AIService();
  final AuthRepository _authRepository = AuthRepository();
  String _aiResponse = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _askForPlan();
  }

  void _askForPlan() async {
    setState(() {
      _isLoading = true;
    });

    final profile = await _authRepository.getProfile();
    final prompt = _buildPrompt(profile);
    final result = await _aiService.askAI(prompt);

    setState(() {
      _aiResponse = result;
      _isLoading = false;
    });
  }

  // Put the user's real data inside the question to Gemini.
  String _buildPrompt(Map<String, dynamic> profile) {
    String progress = '';
    for (final roadmap in widget.roadmaps) {
      final done = <String>[];
      final next = <String>[];
      for (final section in roadmap.sections) {
        for (final module in section.modules) {
          if (module.done) {
            done.add(module.title);
          } else {
            next.add(module.title);
          }
        }
      }
      progress += '- Roadmap "${roadmap.title}" (${roadmap.percent}% done)\n'
          '  Finished topics: ${done.isEmpty ? 'none yet' : done.join(', ')}\n'
          '  Next topics: ${next.take(3).join(', ')}\n';
    }
    if (progress.isEmpty) progress = 'The student has no roadmaps yet.';

    return '''
You are a friendly study coach.
Student goal: ${profile['goal'] ?? 'not set'}
Student level: ${profile['level'] ?? 'Beginner'}
Student progress:
$progress
Make a short study plan for TODAY only (about 1 to 2 hours):
1. Which topic to study now and why.
2. Two small steps to learn it.
3. One small practice task.
Keep it short and simple. Do not use markdown symbols like * or #.
${AppSettings.languageNote}
''';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PfHeader(
              title: AppSettings.tr("Today's Plan", 'خطة النهارده'),
              showBack: true,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    AppSettings.tr(
                        'Gemini looked at your goal, your level and what you '
                            'finished. Here is what to study today:',
                        'Gemini شاف هدفك ومستواك واللي خلصته، ودي خطة '
                            'مذاكرة النهارده:'),
                    textDirection: AppSettings.textDirection,
                    style: const TextStyle(color: AppColors.grey),
                  ),
                  const SizedBox(height: 12),
                  PfCard(
                    child: _isLoading
                        ? const Padding(
                            padding: EdgeInsets.all(20),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        : Text(_aiResponse,
                            textDirection: AppSettings.textDirection,
                            style: const TextStyle(height: 1.5)),
                  ),
                  PfButton(
                    text: AppSettings.tr(
                        'Give me another plan', 'عايز خطة تانية'),
                    icon: Icons.refresh,
                    onPressed: _isLoading ? null : _askForPlan,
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
