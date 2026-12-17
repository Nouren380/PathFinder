import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../../login/data/auth_repository.dart';
import '../data/study_repository.dart';

String _tr(String english, String arabic) => AppSettings.tr(english, arabic);

// CV Skills in the ATS format (the system companies use to filter CVs).
// Gemini writes: summary, skills by group, projects, keywords and tips,
// only from the topics the student finished.
class CvPage extends StatefulWidget {
  final String roadmapTitle;
  final List<String> doneTopics;
  final List<String> projects;

  const CvPage({
    super.key,
    required this.roadmapTitle,
    required this.doneTopics,
    this.projects = const [],
  });

  @override
  State<CvPage> createState() => _CvPageState();
}

class _CvPageState extends State<CvPage> {
  final StudyRepository _repository = StudyRepository();
  Map<String, dynamic> _cv = {};
  bool _isLoading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _loadCv();
  }

  void _loadCv() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });
    try {
      final profile = await AuthRepository().getProfile();
      final cv = await _repository.generateCv(
        roadmapTitle: widget.roadmapTitle,
        goal: '${profile['goal'] ?? ''}',
        doneTopics: widget.doneTopics,
        projects: widget.projects,
      );
      setState(() {
        _cv = cv;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  List<String> _list(dynamic value) =>
      value is List ? value.map((e) => '$e').toList() : [];

  List<Map<String, dynamic>> _maps(dynamic value) => value is List
      ? value.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList()
      : [];

  // The CV as plain text, ready to paste in Word / Google Docs.
  String _cvText() {
    final text = StringBuffer();
    text.writeln('${_cv['jobTitle'] ?? ''}'.toUpperCase());
    text.writeln('\nPROFESSIONAL SUMMARY');
    text.writeln('${_cv['summary'] ?? ''}');
    text.writeln('\nTECHNICAL SKILLS');
    for (final group in _maps(_cv['skills'])) {
      text.writeln('${group['group']}: ${_list(group['items']).join(', ')}');
    }
    final projects = _maps(_cv['projects']);
    if (projects.isNotEmpty) {
      text.writeln('\nPROJECTS');
      for (final project in projects) {
        text.writeln('${project['name']}');
        for (final bullet in _list(project['bullets'])) {
          text.writeln('• $bullet');
        }
      }
    }
    return text.toString();
  }

  void _copy() async {
    await Clipboard.setData(ClipboardData(text: _cvText()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_tr('CV copied. Paste it in Word or Google Docs.',
            'الـ CV اتنسخ. الصقه في Word أو Google Docs.'))));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PfHeader(
              title: _tr('CV Skills', 'مهارات الـ CV'),
              subtitle: _tr('ATS friendly', 'متوافق مع ATS'),
              showBack: true,
            ),
            Expanded(
              child: _isLoading
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 12),
                          Text(_tr('Gemini is writing your CV...',
                              'Gemini بيكتبلك الـ CV...'),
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
                                    style: const TextStyle(color: AppColors.red)),
                                const SizedBox(height: 12),
                                PfButton(
                                    text: _tr('Try again', 'جرب تاني'),
                                    onPressed: _loadCv),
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
        _section(
          icon: Icons.person_outline,
          title: 'Professional Summary',
          child: Text('${_cv['summary'] ?? ''}',
              textDirection: TextDirection.ltr,
              style: const TextStyle(height: 1.5)),
        ),
        _section(
          icon: Icons.code,
          title: 'Technical Skills',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final group in _maps(_cv['skills'])) ...[
                Text('${group['group'] ?? ''}',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: AppColors.primary)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final item in _list(group['items']))
                      PfPill(
                          text: item,
                          textColor: Theme.of(context).colorScheme.onSurface,
                          background: Theme.of(context).scaffoldBackgroundColor,
                          borderColor: AppColors.line(context)),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
        if (_maps(_cv['projects']).isNotEmpty)
          _section(
            icon: Icons.construction,
            title: 'Projects',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final project in _maps(_cv['projects'])) ...[
                  Text('${project['name'] ?? ''}',
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  for (final bullet in _list(project['bullets']))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('•  $bullet',
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(height: 1.4)),
                    ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        _section(
          icon: Icons.key,
          title: _tr('ATS Keywords', 'كلمات الـ ATS المهمة'),
          subtitle: _tr('Use these exact words in your CV.',
              'استخدم الكلمات دي بالظبط في الـ CV.'),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final keyword in _list(_cv['keywords']))
                PfPill(text: keyword, icon: Icons.tag),
            ],
          ),
        ),
        PfCard(
          color: AppColors.soft(context, AppColors.orangeLight),
          borderColor: AppColors.orange.withValues(alpha: 0.4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.tips_and_updates_outlined,
                      color: AppColors.orange),
                  const SizedBox(width: 8),
                  Text(_tr('How to pass the ATS', 'إزاي الـ CV يعدّي الـ ATS'),
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              for (final tip in _list(_cv['tips']))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check, size: 18, color: AppColors.green),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(tip,
                            textDirection: AppSettings.directionOf(tip)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Row(
          children: [
            PfOutlineButton(
              text: _tr('New version', 'نسخة جديدة'),
              icon: Icons.refresh,
              onPressed: _loadCv,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PfButton(
                text: _tr('Copy CV', 'انسخ الـ CV'),
                icon: Icons.copy,
                onPressed: _copy,
              ),
            ),
          ],
        ),
      ],
    );
  }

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
            text: _tr('ATS FRIENDLY CV', 'CV متوافق مع ATS'),
            icon: Icons.verified,
            textColor: Colors.white,
            background: white20,
          ),
          const SizedBox(height: 12),
          Text('${_cv['jobTitle'] ?? ''}',
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
            _tr('Built only from the ${widget.doneTopics.length} topics you '
                'finished. ATS reads simple text and keywords, so keep this '
                'format.',
                'معمول بس من الـ ${widget.doneTopics.length} مواضيع اللي '
                'خلصتهم. الـ ATS بيقرا كلام بسيط وكلمات مهمة، فخلي الشكل ده زي ما هو.'),
            style: const TextStyle(color: Colors.white70, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _section({
    required IconData icon,
    required String title,
    String subtitle = '',
    required Widget child,
  }) {
    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.soft(context, AppColors.primaryLight),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(subtitle,
                style: const TextStyle(fontSize: 12, color: AppColors.grey)),
          ],
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
