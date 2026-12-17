import 'package:flutter/material.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../data/study_repository.dart';

String _tr(String english, String arabic) => AppSettings.tr(english, arabic);

// Mock job interview on the topics the student finished.
// Gemini asks 3 questions, the student writes answers, Gemini scores them.
// Same idea as the AI screen from the lecture: _isLoading + setState.
class InterviewPage extends StatefulWidget {
  final String roadmapTitle;
  final List<String> doneTopics;

  const InterviewPage({
    super.key,
    required this.roadmapTitle,
    required this.doneTopics,
  });

  @override
  State<InterviewPage> createState() => _InterviewPageState();
}

class _InterviewPageState extends State<InterviewPage> {
  final StudyRepository _repository = StudyRepository();
  List<Map<String, dynamic>> _questions = [];
  List<TextEditingController> _controllers = [];
  bool _isLoading = true;
  bool _isChecking = false;
  Map<String, dynamic>? _result;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _loadQuestions() async {
    setState(() {
      _isLoading = true;
      _error = '';
      _result = null;
    });
    try {
      final questions = await _repository.generateInterviewQuestions(
          widget.roadmapTitle, widget.doneTopics);
      setState(() {
        _questions = questions;
        _controllers = [for (final _ in questions) TextEditingController()];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _checkAnswers() async {
    setState(() {
      _isChecking = true;
      _error = '';
    });
    try {
      final result = await _repository.evaluateInterview(
        _questions.map((q) => '${q['question'] ?? ''}').toList(),
        _controllers.map((c) => c.text.trim()).toList(),
      );
      setState(() {
        _result = result;
        _isChecking = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isChecking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PfHeader(
              title: _tr('Mock Interview', 'إنترفيو تجريبي'),
              subtitle: widget.roadmapTitle,
              showBack: true,
            ),
            Expanded(
              child: _isLoading
                  ? _loading(_tr('Gemini is preparing your interview...',
                      'Gemini بيجهزلك الإنترفيو...'))
                  : _questions.isEmpty
                      ? _errorView()
                      : _body(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _loading(String text) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 12),
          Text(text, style: const TextStyle(color: AppColors.grey)),
        ],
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
            PfButton(
                text: _tr('Try again', 'جرب تاني'), onPressed: _loadQuestions),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    final answers = (_result?['answers'] as List?) ?? [];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        _heroCard(),
        if (_result != null) _scoreCard(),
        for (int i = 0; i < _questions.length; i++)
          _questionCard(
              i, i < answers.length ? Map<String, dynamic>.from(answers[i]) : null),
        if (_error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(_error, style: const TextStyle(color: AppColors.red)),
          ),
        if (_isChecking)
          _loading(_tr('Gemini is checking your answers...',
              'Gemini بيصحح إجاباتك...'))
        else if (_result == null)
          PfButton(
            text: _tr('Check my answers', 'صحّح إجاباتي'),
            icon: Icons.fact_check_outlined,
            onPressed: _checkAnswers,
          )
        else
          PfButton(
            text: _tr('New interview', 'إنترفيو جديد'),
            icon: Icons.refresh,
            onPressed: _loadQuestions,
          ),
      ],
    );
  }

  // The purple card at the top.
  Widget _heroCard() {
    const white20 = Color(0x33FFFFFF);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF5B3DF5), Color(0xFF8B5CF6)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PfPill(
            text: _tr('JOB READY • MOCK INTERVIEW', 'جاهز للشغل • إنترفيو تجريبي'),
            icon: Icons.work_outline,
            textColor: Colors.white,
            background: white20,
          ),
          const SizedBox(height: 12),
          Text(
            _tr('Answer like a real interview', 'جاوب كأنك في إنترفيو حقيقي'),
            style: const TextStyle(
                color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            _tr('Gemini asks about the topics you finished, then scores every '
                'answer out of 10 and shows you a model answer.',
                'Gemini هيسألك في المواضيع اللي خلصتها، وبعدين يديك درجة من 10 '
                'على كل إجابة ويوريك الإجابة النموذجية.'),
            style: const TextStyle(color: Colors.white70, height: 1.4),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              PfPill(
                  text: '${_questions.length} ${_tr('Questions', 'أسئلة')}',
                  icon: Icons.quiz_outlined,
                  textColor: Colors.white,
                  background: white20),
              PfPill(
                  text: '${widget.doneTopics.length} ${_tr('Topics', 'مواضيع')}',
                  icon: Icons.check_circle_outline,
                  textColor: Colors.white,
                  background: white20),
              PfPill(
                  text: _tr('Scored by Gemini', 'تصحيح Gemini'),
                  icon: Icons.auto_awesome,
                  textColor: Colors.white,
                  background: white20),
            ],
          ),
        ],
      ),
    );
  }

  // The total score after checking.
  Widget _scoreCard() {
    final total = _questions.length * 10;
    final overall = _result?['overall'] is num
        ? (_result!['overall'] as num).toInt()
        : 0;
    final percent = total == 0 ? 0.0 : overall / total;
    final color = percent >= 0.7
        ? AppColors.green
        : percent >= 0.4
            ? AppColors.orange
            : AppColors.red;
    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: 76,
                height: 76,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 76,
                      height: 76,
                      child: CircularProgressIndicator(
                        value: percent,
                        strokeWidth: 8,
                        color: color,
                        backgroundColor: AppColors.line(context),
                      ),
                    ),
                    Text('$overall/$total',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: color)),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_tr('Your result', 'نتيجتك'),
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('${_result?['verdict'] ?? ''}',
                        textDirection:
                            AppSettings.directionOf('${_result?['verdict']}'),
                        style: const TextStyle(color: AppColors.grey)),
                  ],
                ),
              ),
            ],
          ),
          if ('${_result?['tip'] ?? ''}'.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.soft(context, AppColors.primaryLight),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.tips_and_updates_outlined,
                      color: AppColors.primary, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('${_result?['tip']}',
                        textDirection:
                            AppSettings.directionOf('${_result?['tip']}'),
                        style: const TextStyle(color: AppColors.primary)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _questionCard(int i, Map<String, dynamic>? answer) {
    final question = _questions[i];
    final level = '${question['level'] ?? ''}';
    final hint = '${question['hint'] ?? ''}';
    final score = answer?['score'] is num ? (answer!['score'] as num).toInt() : -1;
    final scoreColor = score >= 7
        ? AppColors.green
        : score >= 4
            ? AppColors.orange
            : AppColors.red;

    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: AppColors.primary,
                child: Text('${i + 1}',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                    _tr('Question ${i + 1} of ${_questions.length}',
                        'سؤال ${i + 1} من ${_questions.length}'),
                    style: const TextStyle(color: AppColors.grey)),
              ),
              if (score >= 0)
                PfPill(
                    text: '$score/10',
                    textColor: Colors.white,
                    background: scoreColor)
              else if (level.isNotEmpty)
                PfPill(text: level),
            ],
          ),
          const SizedBox(height: 10),
          Text('${question['question'] ?? ''}',
              textDirection:
                  AppSettings.directionOf('${question['question'] ?? ''}'),
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.bold, height: 1.4)),
          if (hint.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.lightbulb_outline,
                    size: 16, color: AppColors.orange),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(hint,
                      textDirection: AppSettings.directionOf(hint),
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.grey)),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _controllers[i],
            minLines: 3,
            maxLines: 6,
            readOnly: _result != null,
            textDirection: AppSettings.textDirection,
            decoration: InputDecoration(
              hintText: _tr('Write your answer here...', 'اكتب إجابتك هنا...'),
              filled: true,
              fillColor: Theme.of(context).scaffoldBackgroundColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.line(context)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.line(context)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: AppColors.primary, width: 1.5),
              ),
            ),
          ),
          if (answer != null) ...[
            const SizedBox(height: 10),
            _feedbackRow(Icons.check_circle, AppColors.green,
                _tr('What was good', 'اللي كان كويس'), '${answer['good'] ?? ''}'),
            _feedbackRow(Icons.error_outline, AppColors.orange,
                _tr('What is missing', 'اللي ناقص'), '${answer['missing'] ?? ''}'),
            _feedbackRow(Icons.auto_awesome, AppColors.primary,
                _tr('Model answer', 'الإجابة النموذجية'), '${answer['ideal'] ?? ''}'),
          ],
        ],
      ),
    );
  }

  Widget _feedbackRow(IconData icon, Color color, String title, String text) {
    if (text.trim().isEmpty) return const SizedBox();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(title,
                  style: TextStyle(color: color, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(width: double.infinity, child: RichLine(text, fontSize: 14)),
        ],
      ),
    );
  }
}
