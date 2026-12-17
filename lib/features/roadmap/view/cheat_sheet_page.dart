import 'package:flutter/material.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../data/roadmap_model.dart';
import '../data/study_repository.dart';
import 'lesson_page.dart';

String _tr(String english, String arabic) => AppSettings.tr(english, arabic);

// Cheat sheet of a phase: made ONLY from the lessons the student studied
// in this phase (read from Firestore), one card per topic.
class CheatSheetPage extends StatefulWidget {
  final Roadmap roadmap;
  final int sectionIndex;

  const CheatSheetPage({
    super.key,
    required this.roadmap,
    required this.sectionIndex,
  });

  @override
  State<CheatSheetPage> createState() => _CheatSheetPageState();
}

class _CheatSheetPageState extends State<CheatSheetPage> {
  final StudyRepository _repository = StudyRepository();
  List<Map<String, dynamic>> _topics = [];
  bool _isLoading = true;
  bool _noLessons = false;
  String _error = '';

  RoadmapSection get _section => widget.roadmap.sections[widget.sectionIndex];

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() async {
    setState(() {
      _isLoading = true;
      _error = '';
      _noLessons = false;
    });
    try {
      final ids = [
        for (int m = 0; m < _section.modules.length; m++)
          '${widget.roadmap.id}_${widget.sectionIndex}_$m',
      ];
      final studyText = await _repository.getStudyText(ids);
      if (studyText.trim().isEmpty) {
        setState(() {
          _noLessons = true;
          _isLoading = false;
        });
        return;
      }
      final data =
          await _repository.generateCheatSheet(_section.title, studyText);
      final topics = data['topics'];
      setState(() {
        _topics = topics is List
            ? topics
                .whereType<Map>()
                .map((m) => Map<String, dynamic>.from(m))
                .toList()
            : [];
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PfHeader(
              title: _tr('Cheat Sheet', 'ملخص المرحلة'),
              subtitle: _section.title,
              showBack: true,
              onLanguageChanged: _load,
            ),
            Expanded(child: _content()),
          ],
        ),
      ),
    );
  }

  Widget _content() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(_tr('Gemini is summarizing your lessons...',
                'Gemini بيلخّصلك الدروس...'),
                style: const TextStyle(color: AppColors.grey)),
          ],
        ),
      );
    }
    if (_noLessons) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: PfCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.menu_book, size: 48, color: AppColors.primary),
              const SizedBox(height: 12),
              Text(
                _tr('Open the lessons of this phase first',
                    'افتح دروس المرحلة دي الأول'),
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                _tr('The cheat sheet is made from the lessons you studied, '
                    'so it matches exactly what you learned.',
                    'الملخص بيتعمل من الدروس اللي ذاكرتها، عشان يبقى نفس اللي '
                    'اتعلمته بالظبط.'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.grey),
              ),
            ],
          ),
        ),
      );
    }
    if (_error.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error, style: const TextStyle(color: AppColors.red)),
              const SizedBox(height: 12),
              PfButton(text: _tr('Try again', 'جرب تاني'), onPressed: _load),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        _heroCard(),
        for (int i = 0; i < _topics.length; i++) _topicCard(i, _topics[i]),
        PfOutlineButton(
          text: _tr('Make it again', 'اعمله تاني'),
          icon: Icons.refresh,
          onPressed: _load,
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
            text: _tr('PHASE ${widget.sectionIndex + 1} • CHEAT SHEET',
                'المرحلة ${widget.sectionIndex + 1} • الملخص'),
            icon: Icons.description_outlined,
            textColor: Colors.white,
            background: white20,
          ),
          const SizedBox(height: 12),
          Text(_section.title,
              textDirection: AppSettings.directionOf(_section.title),
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
            _tr('Everything you studied in this phase, on one page.',
                'كل اللي ذاكرته في المرحلة دي في صفحة واحدة.'),
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          PfPill(
              text: '${_topics.length} ${_topics.length == 1 ? _tr('Topic', 'موضوع') : _tr('Topics', 'مواضيع')}',
              icon: Icons.layers_outlined,
              textColor: Colors.white,
              background: white20),
        ],
      ),
    );
  }

  Widget _topicCard(int i, Map<String, dynamic> topic) {
    final points = _list(topic['points']);
    final terms = _list(topic['terms']);
    final code = '${topic['code'] ?? ''}'.trim();
    final warning = '${topic['warning'] ?? ''}'.trim();

    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text((i + 1).toString().padLeft(2, '0'),
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontFamily: monoFont)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text('${topic['name'] ?? ''}',
                    textDirection:
                        AppSettings.directionOf('${topic['name'] ?? ''}'),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final point in points)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Icon(Icons.check_circle,
                        size: 18, color: AppColors.green),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: RichLine(point, fontSize: 14)),
                ],
              ),
            ),
          if (code.isNotEmpty) ...[
            const SizedBox(height: 6),
            CodeBox(code: code, good: true, label: ''),
          ],
          if (terms.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final term in terms) PfPill(text: term)],
            ),
          ],
          if (warning.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.soft(context, AppColors.orangeLight),
                borderRadius: BorderRadius.circular(14),
                border:
                    Border.all(color: AppColors.orange.withValues(alpha: 0.4)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      color: AppColors.orange, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: RichLine(warning, fontSize: 14)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
