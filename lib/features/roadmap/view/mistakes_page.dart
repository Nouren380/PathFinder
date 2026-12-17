import 'package:flutter/material.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../data/lesson_model.dart';
import '../data/study_repository.dart';
import 'explain_page.dart';

// Every quiz question the student got wrong (saved in Firestore).
class MistakesPage extends StatefulWidget {
  const MistakesPage({super.key});

  @override
  State<MistakesPage> createState() => _MistakesPageState();
}

class _MistakesPageState extends State<MistakesPage> {
  final StudyRepository _repository = StudyRepository();
  List<Mistake> _mistakes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMistakes();
  }

  void _loadMistakes() async {
    try {
      final mistakes = await _repository.getMistakes();
      setState(() {
        _mistakes = mistakes;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _gotIt(Mistake mistake) async {
    await _repository.deleteMistake(mistake.id);
    setState(() {
      _mistakes.remove(mistake);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: pfBar(AppSettings.tr('My Mistakes', 'أخطائي')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _mistakes.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      AppSettings.tr(
                          'No mistakes to review. Questions you answer wrong in quizzes will show up here.',
                          'مفيش أخطاء تراجعها. الأسئلة اللي هتغلط فيها في الكويزات هتظهر هنا.'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.grey),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    for (final mistake in _mistakes)
                      Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(mistake.topic.toUpperCase(),
                                  style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary)),
                              const SizedBox(height: 6),
                              Text(mistake.question,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              Text('${AppSettings.tr('Your answer', 'إجابتك')}: ${mistake.yourAnswer}',
                                  style:
                                      const TextStyle(color: AppColors.red)),
                              Text('${AppSettings.tr('Correct answer', 'الإجابة الصح')}: ${mistake.correctAnswer}',
                                  style: const TextStyle(
                                      color: AppColors.green)),
                              Row(
                                children: [
                                  TextButton.icon(
                                    icon: const Icon(Icons.auto_awesome,
                                        size: 16),
                                    label: Text(AppSettings.tr('Why?', 'ليه؟')),
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => ExplainPage(
                                          question:
                                              'Question: "${mistake.question}". '
                                              'Explain simply why '
                                              '"${mistake.correctAnswer}" is '
                                              'correct and why '
                                              '"${mistake.yourAnswer}" is wrong.',
                                        ),
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  TextButton(
                                    onPressed: () => _gotIt(mistake),
                                    child: Text(AppSettings.tr('Got it ✓', 'فهمت ✓')),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
    );
  }
}
