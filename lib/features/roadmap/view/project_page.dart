import 'package:flutter/material.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../data/roadmap_model.dart';
import '../data/study_repository.dart';

String _tr(String english, String arabic) => AppSettings.tr(english, arabic);

// Phase project: the steps of a small project + a code editor + a terminal.
// "Run" sends the code to Gemini, and Gemini answers like a real terminal
// (the output, or the error and how to fix it).
// The project, the code and the finished steps are saved in Firestore.
class ProjectPage extends StatefulWidget {
  final Roadmap roadmap;
  final int sectionIndex;

  const ProjectPage({
    super.key,
    required this.roadmap,
    required this.sectionIndex,
  });

  @override
  State<ProjectPage> createState() => _ProjectPageState();
}

class _ProjectPageState extends State<ProjectPage> {
  final StudyRepository _repository = StudyRepository();
  final TextEditingController _codeController = TextEditingController();

  Map<String, dynamic> _project = {};
  List<int> _doneSteps = [];
  int _currentStep = 0;

  bool _isLoading = true;
  String _error = '';

  bool _isRunning = false;
  String _output = '';
  bool _hasRun = false; // Run was pressed at least once
  bool _outputError = false;
  String _explain = '';

  bool _isReviewing = false;
  String _review = '';
  bool _reviewPassed = false;

  RoadmapSection get _section => widget.roadmap.sections[widget.sectionIndex];
  String get _projectId => '${widget.roadmap.id}_${widget.sectionIndex}';

  List<Map<String, dynamic>> get _steps => _project['steps'] is List
      ? (_project['steps'] as List)
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList()
      : [];

  String get _codeLanguage => '${_project['codeLanguage'] ?? 'Python'}';

  @override
  void initState() {
    super.initState();
    _loadProject(newOne: false);
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _loadProject({required bool newOne}) async {
    setState(() {
      _isLoading = true;
      _error = '';
      _output = '';
      _review = '';
    });
    try {
      Map<String, dynamic>? saved =
          newOne ? null : await _repository.getSavedProject(_projectId);
      if (saved == null || saved['project'] == null) {
        final project = await _repository.generateProject(
          roadmapTitle: widget.roadmap.title,
          phaseTitle: _section.title,
          topics: _section.modules.map((m) => m.title).toList(),
          level: widget.roadmap.level,
        );
        saved = {
          'project': project,
          'code': '${project['starterCode'] ?? ''}',
          'doneSteps': <int>[],
        };
        await _repository.saveProject(_projectId, saved);
      }
      final done = saved['doneSteps'];
      setState(() {
        _project = Map<String, dynamic>.from(saved!['project']);
        _codeController.text = '${saved['code'] ?? ''}';
        _doneSteps = done is List ? done.map((e) => (e as num).toInt()).toList() : [];
        _currentStep = _firstOpenStep();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  int _firstOpenStep() {
    for (int i = 0; i < _steps.length; i++) {
      if (!_doneSteps.contains(i)) return i;
    }
    return _steps.isEmpty ? 0 : _steps.length - 1;
  }

  void _save() {
    _repository.saveProject(_projectId, {
      'code': _codeController.text,
      'doneSteps': _doneSteps,
    });
  }

  void _run() async {
    if (_codeController.text.trim().isEmpty) return;
    setState(() {
      _isRunning = true;
      _output = '';
      _explain = '';
    });
    _save();
    try {
      final result = await _repository.runCode(_codeLanguage, _codeController.text);
      setState(() {
        _output = '${result['output'] ?? ''}';
        _outputError = result['error'] == true;
        _hasRun = true;
        _explain = '${result['explain'] ?? ''}';
        _isRunning = false;
      });
    } catch (e) {
      setState(() {
        _output = e.toString().replaceFirst('Exception: ', '');
        _outputError = true;
        _isRunning = false;
      });
    }
  }

  void _reviewStep() async {
    if (_steps.isEmpty) return;
    final step = _steps[_currentStep];
    setState(() {
      _isReviewing = true;
      _review = '';
    });
    _save();
    try {
      final result = await _repository.reviewCode(
        '${_project['title'] ?? ''}',
        '${step['title']}: ${step['task']}',
        _codeController.text,
      );
      final passed = result['passed'] == true;
      setState(() {
        _review = '${result['feedback'] ?? ''}';
        _reviewPassed = passed;
        if (passed && !_doneSteps.contains(_currentStep)) {
          _doneSteps.add(_currentStep);
          _currentStep = _firstOpenStep();
        }
        _isReviewing = false;
      });
      _save();
    } catch (e) {
      setState(() {
        _review = e.toString().replaceFirst('Exception: ', '');
        _reviewPassed = false;
        _isReviewing = false;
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
              title: _tr('Phase Project', 'مشروع المرحلة'),
              subtitle: _section.title,
              showBack: true,
              onLanguageChanged: () => _loadProject(newOne: false),
            ),
            Expanded(
              child: _isLoading
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 12),
                          Text(
                              _tr('Gemini is preparing your project...',
                                  'Gemini بيجهزلك المشروع...'),
                              style: const TextStyle(color: AppColors.grey)),
                        ],
                      ),
                    )
                  : _error.isNotEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_error,
                                    style:
                                        const TextStyle(color: AppColors.red)),
                                const SizedBox(height: 12),
                                PfButton(
                                    text: _tr('Try again', 'جرب تاني'),
                                    onPressed: () =>
                                        _loadProject(newOne: false)),
                              ],
                            ),
                          ),
                        )
                      : _body(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        _heroCard(),
        _stepsCard(),
        _editorCard(),
        _terminalCard(),
        if (_review.isNotEmpty) _reviewCard(),
        if ('${_project['success'] ?? ''}'.isNotEmpty)
          PfCard(
            color: AppColors.soft(context, AppColors.greenLight),
            borderColor: AppColors.green.withValues(alpha: 0.4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.emoji_events_outlined, color: AppColors.green),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_tr('You succeed when...', 'هتعرف إنك نجحت لما...'),
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      RichLine('${_project['success']}', fontSize: 14),
                    ],
                  ),
                ),
              ],
            ),
          ),
        PfOutlineButton(
          text: _tr('Give me another project', 'هاتلي مشروع تاني'),
          icon: Icons.refresh,
          onPressed: () => _loadProject(newOne: true),
        ),
      ],
    );
  }

  Widget _heroCard() {
    const white20 = Color(0x33FFFFFF);
    final done = _doneSteps.length;
    final total = _steps.length;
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
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              PfPill(
                  text: _tr('HANDS-ON PROJECT', 'مشروع عملي'),
                  icon: Icons.construction,
                  textColor: Colors.white,
                  background: white20),
              PfPill(
                  text: _codeLanguage,
                  icon: Icons.code,
                  textColor: Colors.white,
                  background: white20),
            ],
          ),
          const SizedBox(height: 12),
          Text('${_project['title'] ?? ''}',
              textDirection:
                  AppSettings.directionOf('${_project['title'] ?? ''}'),
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text('${_project['idea'] ?? ''}',
              textDirection: AppSettings.directionOf('${_project['idea'] ?? ''}'),
              style: const TextStyle(color: Colors.white70, height: 1.4)),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(_tr('Steps done', 'الخطوات اللي خلصت'),
                  style: const TextStyle(color: Colors.white70)),
              const Spacer(),
              Text('$done / $total',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : done / total,
              minHeight: 8,
              color: Colors.white,
              backgroundColor: Colors.white24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepsCard() {
    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PfLabel(_tr('Project steps', 'خطوات المشروع')),
          const SizedBox(height: 4),
          Text(_tr('Tap a step to work on it.', 'دوس على الخطوة اللي هتشتغل عليها.'),
              style: const TextStyle(fontSize: 12, color: AppColors.grey)),
          const SizedBox(height: 10),
          for (int i = 0; i < _steps.length; i++) _stepRow(i),
        ],
      ),
    );
  }

  Widget _stepRow(int i) {
    final step = _steps[i];
    final done = _doneSteps.contains(i);
    final current = i == _currentStep;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => setState(() => _currentStep = i),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: current
              ? AppColors.soft(context, AppColors.primaryLight)
              : Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: done
                ? AppColors.green.withValues(alpha: 0.5)
                : current
                    ? AppColors.primary
                    : AppColors.line(context),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 13,
              backgroundColor: done
                  ? AppColors.green
                  : current
                      ? AppColors.primary
                      : AppColors.line(context),
              child: done
                  ? const Icon(Icons.check, size: 15, color: Colors.white)
                  : Text('${i + 1}',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: current ? Colors.white : AppColors.grey)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${step['title'] ?? ''}',
                      textDirection:
                          AppSettings.directionOf('${step['title'] ?? ''}'),
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  if (current) ...[
                    const SizedBox(height: 4),
                    RichLine('${step['task'] ?? ''}', fontSize: 14),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // The code editor: dark, monospace, like VS Code.
  Widget _editorCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.code,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
            child: Row(
              children: [
                for (final color in [Colors.red, Colors.amber, Colors.green])
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(right: 6),
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                const SizedBox(width: 6),
                Text('main.${_fileExtension()}',
                    style: const TextStyle(
                        color: Colors.white60,
                        fontFamily: monoFont,
                        fontSize: 12)),
                const Spacer(),
                Text(_codeLanguage,
                    style: const TextStyle(
                        color: Colors.greenAccent, fontSize: 12)),
              ],
            ),
          ),
          Directionality(
            textDirection: TextDirection.ltr,
            child: TextField(
              controller: _codeController,
              minLines: 10,
              maxLines: 20,
              keyboardType: TextInputType.multiline,
              style: const TextStyle(
                fontFamily: monoFont,
                color: Color(0xFFE5E7EB),
                fontSize: 13,
                height: 1.5,
              ),
              cursorColor: Colors.greenAccent,
              decoration: InputDecoration(
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(14),
                hintText: _tr('Write your code here...', 'اكتب الكود هنا...'),
                hintStyle: const TextStyle(color: Colors.white38),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _isRunning ? null : _run,
                    icon: const Icon(Icons.play_arrow),
                    label: Text(_tr('Run', 'شغّل')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _isReviewing ? null : _reviewStep,
                    icon: const Icon(Icons.fact_check_outlined, size: 18),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(_tr('Check step ${_currentStep + 1}',
                          'راجع الخطوة ${_currentStep + 1}')),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // The terminal: shows the output that Gemini gives for the code.
  Widget _terminalCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.terminal, color: Colors.white60, size: 18),
              const SizedBox(width: 6),
              Text(_tr('Terminal', 'التيرمينال'),
                  style: const TextStyle(color: Colors.white60)),
              const Spacer(),
              if (_isRunning)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.greenAccent),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Directionality(
            textDirection: TextDirection.ltr,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Text(
                _isRunning
                    ? '\$ running...'
                    : _output.trim().isEmpty
                        ? (_hasRun
                            ? '\$ ${_tr('The program ran but printed nothing. Add a print / console.log line.', 'البرنامج اشتغل بس مطبعش حاجة. ضيف سطر print أو console.log.')}'
                            : '\$ ${_tr('Press Run to see the output', 'دوس Run عشان تشوف النتيجة')}')
                        : _output,
                style: TextStyle(
                  fontFamily: monoFont,
                  fontSize: 13,
                  height: 1.5,
                  color: _outputError ? Colors.redAccent : Colors.greenAccent,
                ),
              ),
            ),
          ),
          if (_explain.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white10,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('💡 $_explain',
                  textDirection: AppSettings.directionOf(_explain),
                  style: const TextStyle(color: Colors.white, height: 1.4)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _reviewCard() {
    final color = _reviewPassed ? AppColors.green : AppColors.orange;
    return PfCard(
      color: color.withValues(alpha: 0.08),
      borderColor: color.withValues(alpha: 0.4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(_reviewPassed ? Icons.check_circle : Icons.info_outline,
              color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    _reviewPassed
                        ? _tr('Step done! 🎉', 'الخطوة خلصت! 🎉')
                        : _tr('Not yet', 'لسه شوية'),
                    style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                RichLine(_review, fontSize: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _fileExtension() {
    final language = _codeLanguage.toLowerCase();
    if (language.contains('python')) return 'py';
    if (language.contains('sql')) return 'sql';
    if (language.contains('typescript')) return 'ts';
    if (language.contains('javascript')) return 'js';
    if (language.contains('dart')) return 'dart';
    if (language.contains('java')) return 'java';
    if (language.contains('html')) return 'html';
    if (language.contains('css')) return 'css';
    if (language.contains('c#')) return 'cs';
    if (language.contains('c++')) return 'cpp';
    if (language.contains('bash') || language.contains('shell')) return 'sh';
    return 'txt';
  }
}
