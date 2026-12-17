import 'package:flutter/material.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../data/quiz_model.dart';
import '../data/roadmap_repository.dart';
import '../data/study_repository.dart';
import 'mistakes_page.dart';
import 'roadmap_details_page.dart';

String _tr(String english, String arabic) => AppSettings.tr(english, arabic);

// Topic Quiz (same design as Figma), used in 2 ways:
//   - after a lesson: 3 questions, 2 correct -> the topic is done
//   - phase exam: 6 questions, 4 correct -> the next phase opens
// If the student passes, the page returns the score to the page before it.
class QuizPage extends StatefulWidget {
  final String roadmapTitle;
  final String moduleTitle;
  final int questionCount;
  final int passScore;
  final bool isPhaseExam;
  final String heading; // shown under the title (topic or phase name)
  // The saved lessons the questions are made from (only what was studied).
  final List<String> lessonIds;

  const QuizPage({
    super.key,
    required this.roadmapTitle,
    required this.moduleTitle,
    this.questionCount = 3,
    this.passScore = 2,
    this.isPhaseExam = false,
    this.heading = '',
    this.lessonIds = const [],
  });

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  final RoadmapRepository _repository = RoadmapRepository();
  final StudyRepository _studyRepository = StudyRepository();

  List<QuizQuestion> _questions = [];
  int _current = 0; // the question shown now
  int _selected = -1; // the option picked for the current question
  bool _checked = false; // "Check Answer" was pressed
  int _score = 0;
  bool _isLoading = true;
  bool _finished = false;
  String _error = '';

  String get _title => widget.heading.isEmpty ? widget.moduleTitle : widget.heading;

  bool get _passed => _score >= widget.passScore;

  @override
  void initState() {
    super.initState();
    _loadQuiz();
  }

  void _loadQuiz() async {
    setState(() {
      _isLoading = true;
      _error = '';
      _finished = false;
      _current = 0;
      _selected = -1;
      _checked = false;
      _score = 0;
    });
    try {
      final studyText =
          await _studyRepository.getStudyText(widget.lessonIds);
      final questions = await _repository.generateQuiz(
          widget.roadmapTitle, widget.moduleTitle,
          count: widget.questionCount, studyText: studyText);
      setState(() {
        _questions = questions;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _checkAnswer() {
    final question = _questions[_current];
    final correct = _selected == question.answerIndex;
    setState(() {
      _checked = true;
      if (correct) _score++;
    });
    // Wrong answers go to "My Mistakes".
    if (!correct) {
      _studyRepository.saveMistake(
        topic: _title,
        question: question.question,
        yourAnswer: question.options[_selected],
        correctAnswer: question.options[question.answerIndex],
      );
    }
  }

  void _next() {
    if (_current < _questions.length - 1) {
      setState(() {
        _current++;
        _selected = -1;
        _checked = false;
      });
      return;
    }
    // Last question: save the result for the Progress page.
    _studyRepository.saveExamResult(_title, _score, _questions.length);
    _studyRepository.recordActivity();
    setState(() {
      _finished = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PfHeader(
              title: widget.isPhaseExam
                  ? _tr('Phase Exam', 'امتحان المرحلة')
                  : _tr('Topic Quiz', 'كويز الموضوع'),
              subtitle: '$_title • ${widget.questionCount} '
                  '${_tr('Questions', 'أسئلة')}',
              showBack: true,
              trailing: _questions.isEmpty || _finished
                  ? const SizedBox()
                  : PfPill(text: '${_current + 1}/${_questions.length}'),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error.isNotEmpty
                      ? _errorView()
                      : _finished
                          ? _resultView()
                          : _questionView(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error, style: const TextStyle(color: AppColors.red)),
            const SizedBox(height: 12),
            ElevatedButton(
                onPressed: _loadQuiz,
                child: Text(_tr('Try again', 'جرب تاني'))),
          ],
        ),
      ),
    );
  }

  Widget _questionView() {
    final question = _questions[_current];
    final isLast = _current == _questions.length - 1;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          _tr('Answer ${widget.passScore} of ${_questions.length} correctly '
              '${widget.isPhaseExam ? 'to open the next phase' : 'to finish this topic'}.',
              'جاوب ${widget.passScore} من ${_questions.length} صح '
              '${widget.isPhaseExam ? 'عشان المرحلة الجاية تفتح' : 'عشان الموضوع يخلص'}.'),
          textDirection: AppSettings.textDirection,
          style: const TextStyle(color: AppColors.grey),
        ),
        const SizedBox(height: 10),
        // Progress bar + score
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: (_current + (_checked ? 1 : 0)) / _questions.length,
                  minHeight: 8,
                  color: AppColors.primary,
                  backgroundColor: AppColors.line(context),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text('${_tr('Score', 'الدرجة')}: $_score / ${_questions.length}',
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontFamily: monoFont)),
          ],
        ),
        const SizedBox(height: 16),
        PfCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  PfPill(
                      text: _tr(
                          'Question ${_current + 1} of ${_questions.length}',
                          'سؤال ${_current + 1} من ${_questions.length}')),
                  const Spacer(),
                  Text(_tr('Multiple Choice', 'اختيار من متعدد'),
                      style:
                          const TextStyle(color: AppColors.grey, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 12),
              Text(question.question,
                  textDirection: AppSettings.directionOf(question.question),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              for (int o = 0; o < question.options.length; o++)
                OptionTile(
                  letter: String.fromCharCode(65 + o),
                  text: question.options[o],
                  selected: _selected == o,
                  resultColor: !_checked
                      ? null
                      : o == question.answerIndex
                          ? AppColors.green
                          : o == _selected
                              ? AppColors.red
                              : null,
                  onTap: _checked ? null : () => setState(() => _selected = o),
                ),
              if (_checked)
                Text(
                  _selected == question.answerIndex
                      ? _tr('Correct! 🎉', 'صح! 🎉')
                      : _tr('Not quite. The right answer is in green.',
                          'مش مظبوطة. الإجابة الصح باللون الأخضر.'),
                  textDirection: AppSettings.textDirection,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _selected == question.answerIndex
                        ? AppColors.green
                        : AppColors.red,
                  ),
                ),
            ],
          ),
        ),
        Row(
          children: [
            PfOutlineButton(
              text: _tr('My Mistakes', 'أخطائي'),
              icon: Icons.error_outline,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const MistakesPage()),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _checked
                  ? PfButton(
                      text: isLast
                          ? _tr('See Result', 'شوف النتيجة')
                          : _tr('Next Question', 'السؤال اللي بعده'),
                      arrow: true,
                      onPressed: _next,
                    )
                  : PfButton(
                      text: _tr('Check Answer', 'اتأكد من الإجابة'),
                      arrow: true,
                      onPressed: _selected == -1 ? null : _checkAnswer,
                    ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _resultView() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        PfCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(_passed ? Icons.emoji_events : Icons.refresh,
                  size: 56,
                  color: _passed ? AppColors.orange : AppColors.primary),
              const SizedBox(height: 12),
              Text('$_score / ${_questions.length}',
                  style: const TextStyle(
                      fontSize: 34, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(
                _passed
                    ? _tr('Well done! You passed. 🎉', 'برافو! نجحت 🎉')
                    : _tr('You need ${widget.passScore} correct. Review the '
                        'lesson and your mistakes, then try again.',
                        'محتاج ${widget.passScore} صح. راجع الدرس وغلطاتك '
                        'وجرب تاني.'),
                textAlign: TextAlign.center,
                textDirection: AppSettings.textDirection,
                style: const TextStyle(color: AppColors.grey),
              ),
            ],
          ),
        ),
        if (_passed)
          PfButton(
            text: widget.isPhaseExam
                ? _tr('Open the next phase', 'افتح المرحلة الجاية')
                : _tr('Mark topic as done', 'الموضوع خلص ✓'),
            icon: Icons.check_circle,
            color: AppColors.green,
            onPressed: () => Navigator.pop(context, _score),
          )
        else
          PfButton(
            text: _tr('New Quiz', 'كويز جديد'),
            icon: Icons.refresh,
            onPressed: _loadQuiz,
          ),
        const SizedBox(height: 10),
        PfOutlineButton(
          text: _tr('Back', 'رجوع'),
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
