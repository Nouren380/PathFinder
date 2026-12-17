import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../cubit/roadmaps_cubit.dart';
import '../cubit/roadmaps_state.dart';
import '../data/lesson_model.dart';
import '../data/roadmap_model.dart';
import '../data/study_repository.dart';
import 'explain_page.dart';
import 'quiz_page.dart';
import 'resources_page.dart';

// Short name for the Arabic / English words.
String _tr(String english, String arabic) => AppSettings.tr(english, arabic);

// Opens a video: YouTube search for the topic on that channel,
// sorted by the most viewed, so the first video is the most popular one.
Future<void> openVideo(LessonLink video) async {
  final words = '${video.channel} ${video.search}'.trim();
  final url = Uri.https('www.youtube.com', '/results',
      {'search_query': words, 'sp': 'CAM='}); // CAM= : sort by view count
  await launchUrl(url, mode: LaunchMode.externalApplication);
}

// Opens a learning website on the page of this topic.
// Some sites have their own search; for the others we search inside the site.
Future<void> openResource(LessonLink doc) async {
  final site = '${doc.site} ${doc.domain}'.toLowerCase();
  final words = doc.search;
  Uri url;
  if (site.contains('udemy')) {
    url = Uri.https('www.udemy.com', '/courses/search/',
        {'q': words, 'price': 'price-free'}); // free courses only
  } else if (site.contains('coursera')) {
    url = Uri.https('www.coursera.org', '/search', {'query': words});
  } else if (site.contains('mdn') || site.contains('mozilla')) {
    url = Uri.https('developer.mozilla.org', '/en-US/search', {'q': words});
  } else if (site.contains('freecodecamp')) {
    url = Uri.https('www.freecodecamp.org', '/news/search', {'query': words});
  } else if (doc.domain.isNotEmpty) {
    url = Uri.https(
        'www.google.com', '/search', {'q': 'site:${doc.domain} $words'});
  } else {
    url = Uri.https('www.google.com', '/search', {'q': '${doc.site} $words'});
  }
  await launchUrl(url, mode: LaunchMode.externalApplication);
}
// Topic Lesson: the same design for every topic.
// Gemini writes all the text (saved in Firestore so it loads fast next time).
// Same idea as the AI screen from the lecture: _isLoading + setState.
class LessonPage extends StatefulWidget {
  final Roadmap roadmap;
  final int sectionIndex; // the phase
  final int moduleIndex; // the topic inside the phase

  const LessonPage({
    super.key,
    required this.roadmap,
    required this.sectionIndex,
    required this.moduleIndex,
  });

  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  final StudyRepository _repository = StudyRepository();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _askController = TextEditingController();

  Lesson? _lesson;
  bool _isLoading = true;
  String _error = '';

  bool _showGood = true; // Part 01 tab: the right way or the wrong way
  int _card = 0; // the flashcard shown now
  bool _showBack = false; // the flashcard is flipped

  String _simpler = ''; // "Simpler" explanation
  bool _isSimplifying = false;

  String _tutorAnswer = '';
  bool _isAsking = false;

  RoadmapSection get _section => widget.roadmap.sections[widget.sectionIndex];

  RoadmapModule get _topic => _section.modules[widget.moduleIndex];

  String get _phaseNumber =>
      (widget.sectionIndex + 1).toString().padLeft(2, '0');

  // One saved lesson per topic.
  String get _lessonId =>
      '${widget.roadmap.id}_${widget.sectionIndex}_${widget.moduleIndex}';

  @override
  void initState() {
    super.initState();
    _loadLesson();
  }

  @override
  void dispose() {
    _notesController.dispose();
    _askController.dispose();
    super.dispose();
  }

  void _loadLesson() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });
    try {
      final lesson = await _repository.getLesson(
        lessonId: _lessonId,
        roadmapTitle: widget.roadmap.title,
        topic: _topic.title,
        phase: _section.title,
        level: widget.roadmap.level,
      );
      _repository.recordActivity();
      setState(() {
        _lesson = lesson;
        _notesController.text = lesson.notes;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _explainSimpler() async {
    setState(() {
      _isSimplifying = true;
    });
    final result = await _repository.explainDifferently(
        _topic.title, widget.roadmap.level);
    setState(() {
      _simpler = result;
      _isSimplifying = false;
    });
  }

  void _askTutor(String question) async {
    if (question.trim().isEmpty) return;
    setState(() {
      _isAsking = true;
      _askController.text = question;
    });
    final answer = await _repository.askTutor(
        _topic.title, widget.roadmap.level, question);
    setState(() {
      _tutorAnswer = answer;
      _isAsking = false;
    });
  }

  void _saveNotes() async {
    await _repository.saveNotes(_lessonId, _notesController.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(_tr('Notes saved', 'الملاحظات اتحفظت'))));
  }

  // Quick quiz (3 questions, 2 correct). Passing it marks the topic as done.
  void _openQuiz() async {
    final cubit = context.read<RoadmapsCubit>();
    final score = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (context) => QuizPage(
          roadmapTitle: widget.roadmap.title,
          moduleTitle: _topic.title,
          lessonIds: [_lessonId],
        ),
      ),
    );
    if (score == null) return;
    // Use the newest copy of the roadmap from the cubit.
    final state = cubit.state;
    if (state is! RoadmapsLoaded) return;
    final roadmap =
        state.roadmaps.firstWhere((r) => r.id == widget.roadmap.id);
    final topic =
        roadmap.sections[widget.sectionIndex].modules[widget.moduleIndex];
    if (!topic.done) {
      cubit.toggleModule(roadmap, widget.sectionIndex, widget.moduleIndex);
    }
    if (mounted) Navigator.pop(context); // back to the roadmap
  }

  // Is this topic done? (read from the cubit, so it updates after the quiz)
  bool _isDone(RoadmapsState state) {
    if (state is! RoadmapsLoaded) return false;
    for (final roadmap in state.roadmaps) {
      if (roadmap.id == widget.roadmap.id) {
        return roadmap
            .sections[widget.sectionIndex].modules[widget.moduleIndex].done;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PfHeader(
              title: _topic.title,
              subtitle: '${_tr('Phase', 'المرحلة')} $_phaseNumber · ${_section.title}',
              showBack: true,
              onLanguageChanged: _loadLesson,
            ),
            Expanded(
              child: _isLoading
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 12),
                          Text(_tr('Gemini is writing your lesson...', 'Gemini بيكتب الدرس...'),
                              style: const TextStyle(color: AppColors.grey)),
                        ],
                      ),
                    )
                  : _error.isNotEmpty
                      ? _errorView()
                      : _buildLesson(_lesson!),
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
                onPressed: _loadLesson, child: Text(_tr('Try again', 'جرب تاني'))),
          ],
        ),
      ),
    );
  }

  Widget _buildLesson(Lesson lesson) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _beforeYouStart(lesson),
        _partCoreIdea(lesson),
        for (int i = 0; i < lesson.sections.length; i++)
          _sectionCard(i, lesson.sections[i]),
        if (lesson.structure.isNotEmpty) _partStructure(lesson),
        _partPractices(lesson),
        if (lesson.summary.isNotEmpty) _summary(lesson),
        if (lesson.flashcards.isNotEmpty) _flashcards(lesson),
        _resources(lesson),
        _notes(),
        _tutor(lesson),
        const SizedBox(height: 4),
        Row(
          children: [
            PfOutlineButton(
              text: _tr('Ask AI', 'اسأل AI'),
              icon: Icons.auto_awesome,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ExplainPage(
                    question: 'I am learning "${_topic.title}". ',
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: BlocBuilder<RoadmapsCubit, RoadmapsState>(
                builder: (context, state) {
                  final done = _isDone(state);
                  return PfButton(
                    text: done
                        ? _tr('Done ✓ Quiz again', 'خلص ✓ كويز تاني')
                        : _tr('Take the Quiz', 'حل الكويز'),
                    arrow: !done,
                    color: done ? AppColors.green : AppColors.primary,
                    onPressed: _openQuiz,
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---------- BEFORE YOU START ----------
  Widget _beforeYouStart(Lesson lesson) {
    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                  child: PfLabel(_tr('Before you start', 'قبل ما تبدأ'),
                      color: AppColors.grey)),
              PfPill(
                  text: '${_tr('Level', 'المستوى')}: ${widget.roadmap.level}',
                  icon: Icons.signal_cellular_alt),
            ],
          ),
          const SizedBox(height: 8),
          if (lesson.prerequisites.isNotEmpty)
            RichLine(
                '**${_tr('Make sure you understand:', 'اتأكد إنك فاهم:')}** '
                '${lesson.prerequisites.join(' · ')}',
                fontSize: 14),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.soft(context, AppColors.primaryLight),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.auto_awesome, color: AppColors.primary, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _tr('Gemini AI writes this lesson, the code example, the '
                        'flashcards and the quiz for every topic you open.',
                        'Gemini AI بيكتب الدرس ده والمثال والفلاش كاردز '
                        'والكويز لأي موضوع تفتحه.'),
                    textDirection: AppSettings.textDirection,
                    style: const TextStyle(fontSize: 13, color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- PART 01 • THE CORE IDEA ----------
  Widget _partCoreIdea(Lesson lesson) {
    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PfLabel(_tr('Part 01 • The core idea', 'الجزء 01 • الفكرة الأساسية')),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(lesson.coreTitle,
                    textDirection: AppSettings.textDirection,
                    style: const TextStyle(
                        fontSize: 21, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 8),
              ActionChip(
                avatar: const Icon(Icons.lightbulb_outline, size: 16),
                label: Text(_tr('Simpler', 'أبسط')),
                shape: const StadiumBorder(),
                onPressed: _isSimplifying ? null : _explainSimpler,
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final paragraph in lesson.coreParagraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: RichLine(paragraph),
            ),
          if (_isSimplifying) const LinearProgressIndicator(),
          if (_simpler.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.soft(context, AppColors.orangeLight),
                borderRadius: BorderRadius.circular(14),
              ),
              child: RichLine(_simpler, fontSize: 14),
            ),
          // Two tabs: the right way and the wrong way
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              children: [
                _tab(lesson.goodLabel, _showGood,
                    () => setState(() => _showGood = true)),
                _tab(lesson.badLabel, !_showGood,
                    () => setState(() => _showGood = false)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          CodeBox(
            code: _showGood ? lesson.goodCode : lesson.badCode,
            good: _showGood,
          ),
        ],
      ),
    );
  }

  Widget _tab(String text, bool selected, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.card(context) : null,
            borderRadius: BorderRadius.circular(30),
            boxShadow: selected
                ? [const BoxShadow(color: Colors.black12, blurRadius: 4)]
                : null,
          ),
          child: Text(text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: selected ? AppColors.primary : AppColors.grey,
              )),
        ),
      ),
    );
  }

  // ---------- PART 02 ----------
  Widget _partStructure(Lesson lesson) {
    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PfLabel(_tr('Key terms', 'أهم المصطلحات')),
          const SizedBox(height: 6),
          Text(lesson.structureTitle,
              textDirection: AppSettings.textDirection,
              style:
                  const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          for (int i = 0; i < lesson.structure.length; i++)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                // The main part is green, like the design.
                color: i == 1
                    ? AppColors.soft(context, AppColors.greenLight)
                    : Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: i == 1
                      ? AppColors.green.withValues(alpha: 0.5)
                      : AppColors.line(context),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lesson.structure[i].name,
                      textDirection: AppSettings.textDirection,
                      style: TextStyle(
                          fontFamily: monoFont,
                          fontWeight: FontWeight.bold,
                          color: i == 1
                              ? AppColors.greenDark
                              : AppColors.primary)),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: Text(lesson.structure[i].description,
                        textDirection: AppSettings.textDirection,
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.grey)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ---------- PART 03 • BEST PRACTICES ----------
  Widget _partPractices(Lesson lesson) {
    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PfLabel(_tr('Best practices & common mistakes', 'الصح والغلط')),
          const SizedBox(height: 6),
          Text(lesson.practicesTitle,
              textDirection: AppSettings.textDirection,
              style:
                  const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          _practiceBox(
            icon: Icons.cancel,
            color: AppColors.red,
            background: AppColors.redLight,
            label: '${_tr('Avoid', 'ابعد عن')}: ${lesson.avoidTitle}',
            text: lesson.avoidText,
          ),
          const SizedBox(height: 10),
          _practiceBox(
            icon: Icons.check_circle,
            color: AppColors.green,
            background: AppColors.greenLight,
            label: '${_tr('Use Instead', 'استخدم بدالها')}: ${lesson.useTitle}',
            text: lesson.useText,
          ),
          for (final mistake in lesson.mistakes) ...[
            const SizedBox(height: 10),
            _mistakeRow(mistake),
          ],
        ],
      ),
    );
  }

  Widget _practiceBox({
    required IconData icon,
    required Color color,
    required Color background,
    required String label,
    required String text,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.soft(context, background),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(label,
                    textDirection: AppSettings.textDirection,
                    style:
                        TextStyle(color: color, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          RichLine(text, fontSize: 14),
        ],
      ),
    );
  }

  // ---------- The detailed explanation, step by step ----------
  Widget _sectionCard(int index, LessonSection section) {
    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.primary,
                child: Text('${index + 1}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 8),
              PfLabel(_tr('Step ${index + 1} • Explained',
                  'الخطوة ${index + 1} • الشرح')),
            ],
          ),
          const SizedBox(height: 8),
          Text(section.title,
              textDirection: AppSettings.directionOf(section.title),
              style:
                  const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          for (final paragraph in section.paragraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: RichLine(paragraph),
            ),
          if (section.code.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            CodeBox(code: section.code, good: true, label: ''),
          ],
          if (section.codeLines.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(_tr('Line by line', 'سطر سطر'),
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: AppColors.primary)),
            const SizedBox(height: 6),
            for (final line in section.codeLines)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.line(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(line.line,
                          style: const TextStyle(
                              fontFamily: monoFont,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary)),
                    ),
                    const SizedBox(height: 3),
                    SizedBox(
                      width: double.infinity,
                      child: RichLine(line.explain, fontSize: 14),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _mistakeRow(LessonMistake mistake) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.warning_amber_rounded,
                  color: AppColors.orange, size: 18),
              const SizedBox(width: 6),
              Expanded(child: RichLine(mistake.mistake, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.build_circle_outlined,
                  color: AppColors.green, size: 18),
              const SizedBox(width: 6),
              Expanded(child: RichLine(mistake.fix, fontSize: 14)),
            ],
          ),
        ],
      ),
    );
  }
  // ---------- Summary: points to remember ----------
  Widget _summary(Lesson lesson) {
    return PfCard(
      color: AppColors.soft(context, AppColors.greenLight),
      borderColor: AppColors.green.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle, color: AppColors.green),
              const SizedBox(width: 8),
              Text(_tr('Summary', 'الخلاصة'),
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          for (final point in lesson.summary)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: RichLine('•  $point', fontSize: 14),
            ),
        ],
      ),
    );
  }

  // ---------- Flashcards ----------
  Widget _flashcards(Lesson lesson) {
    final cards = lesson.flashcards;
    final card = cards[_card];
    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.style, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(_tr('Flashcards', 'فلاش كاردز'),
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
              ),
              PfPill(text: _tr('Full Deck', 'كل الكروت')),
              const SizedBox(width: 8),
              Text('${_card + 1}/${cards.length}',
                  style: const TextStyle(
                      fontFamily: monoFont, color: AppColors.grey)),
            ],
          ),
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => setState(() => _showBack = !_showBack),
            child: Container(
              constraints: const BoxConstraints(minHeight: 140),
              padding: const EdgeInsets.all(18),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _showBack ? AppColors.greenDark : AppColors.primary,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_showBack ? _tr('ANSWER', 'الإجابة') : _tr('QUESTION', 'السؤال'),
                      style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          letterSpacing: 1)),
                  const SizedBox(height: 8),
                  Text(
                    _showBack ? card.back : card.front,
                    textAlign: TextAlign.center,
                    textDirection: AppSettings.textDirection,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(_tr('Tap to flip', 'دوس عشان تقلب الكارت'),
                      style: TextStyle(color: Colors.white60, fontSize: 12)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: PfOutlineButton(
                  text: _tr('Previous', 'اللي قبله'),
                  onPressed: _card == 0
                      ? null
                      : () => setState(() {
                            _card--;
                            _showBack = false;
                          }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PfButton(
                  text: _tr('Next Card', 'الكارت اللي بعده'),
                  onPressed: _card == cards.length - 1
                      ? null
                      : () => setState(() {
                            _card++;
                            _showBack = false;
                          }),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- Resources & Videos ----------
  Widget _resources(Lesson lesson) {
    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(_tr('Resources & Videos', 'فيديوهات ومراجع'),
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
              ),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ResourcesPage(
                      title: _topic.title,
                      lesson: lesson,
                      onTakeQuiz: _openQuiz,
                    ),
                  ),
                ),
                child: Text(_tr('View All', 'شوف الكل')),
              ),
            ],
          ),
          for (final video in lesson.videos.take(4))
            VideoRow(video: video),
          for (final doc in lesson.docs.take(2)) ResourceLinkRow(doc: doc),
        ],
      ),
    );
  }

  // ---------- My Notes ----------
  Widget _notes() {
    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.edit_note, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(_tr('My Notes', 'ملاحظاتي'),
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
              ),
              PfPill(
                text: _tr('Saved online', 'متسجلة أونلاين'),
                icon: Icons.cloud_done,
                textColor: AppColors.green,
                background: AppColors.soft(context, AppColors.greenLight),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _notesController,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: _tr('Write your own notes about this topic...', 'اكتب ملاحظاتك عن الموضوع ده...'),
              filled: true,
              fillColor: Theme.of(context).scaffoldBackgroundColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              icon: const Icon(Icons.save_outlined, size: 18),
              label: Text(_tr('Save notes', 'احفظ الملاحظات')),
              onPressed: _saveNotes,
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Ask Gemini AI Tutor ----------
  Widget _tutor(Lesson lesson) {
    final quickQuestions = [
      'Explain ${_topic.title} simpler',
      'Give me another example',
      lesson.whyNotQuestion,
    ];
    final chipLabels = [
      _tr('Explain simpler', 'اشرح أبسط'),
      _tr('Another example', 'مثال تاني'),
      lesson.whyNotQuestion,
    ];

    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primary,
                child: const Icon(Icons.auto_awesome,
                    color: Colors.white, size: 16),
              ),
              const SizedBox(width: 8),
              Text(_tr('Ask Gemini AI Tutor', 'اسأل المدرس Gemini'),
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (int i = 0; i < chipLabels.length; i++)
                ActionChip(
                  label: Text(chipLabels[i]),
                  shape: const StadiumBorder(),
                  onPressed:
                      _isAsking ? null : () => _askTutor(quickQuestions[i]),
                ),
            ],
          ),
          const SizedBox(height: 10),
          // Gemini's answer bubble
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.soft(context, AppColors.primaryLight),
              borderRadius: BorderRadius.circular(14),
            ),
            child: _isAsking
                ? const Center(child: CircularProgressIndicator())
                : RichLine(
                    _tutorAnswer.isEmpty
                        ? _tr('Hi! I am your Gemini tutor. Ask me anything about '
                            '**${_topic.title}**.',
                            'أهلاً! أنا المدرس بتاعك من Gemini. اسألني أي حاجة عن '
                            '**${_topic.title}**.')
                        : _tutorAnswer,
                    fontSize: 14),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _askController,
                  decoration: InputDecoration(
                    hintText: _tr('Ask a question...', 'اسأل سؤال...'),
                    isDense: true,
                    filled: true,
                    fillColor: Theme.of(context).scaffoldBackgroundColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onSubmitted: _askTutor,
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary),
                icon: const Icon(Icons.send, color: Colors.white),
                onPressed:
                    _isAsking ? null : () => _askTutor(_askController.text),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// The dark box with the code example.
class CodeBox extends StatelessWidget {
  final String code;
  final bool good;
  final String? label; // null = Good / Avoid, '' = no label

  const CodeBox({super.key, required this.code, required this.good, this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.code,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (final color in [Colors.red, Colors.amber, Colors.green])
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(right: 6),
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle),
                ),
              const Spacer(),
              Text(label ?? (good ? '✓ Good' : '✗ Avoid'),
                  style: TextStyle(
                      fontSize: 12,
                      color: good ? Colors.greenAccent : Colors.redAccent)),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(
              code,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                fontFamily: monoFont,
                color: Color(0xFFE5E7EB),
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// One video or document row (used here and on the Resources page).
class ResourceRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const ResourceRow({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        textDirection: AppSettings.textDirection,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text(subtitle,
                        textDirection: AppSettings.textDirection,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.grey)),
                  ],
                ),
              ),
              const Icon(Icons.open_in_new, size: 18, color: AppColors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

// A video row: the flag of its language, the channel and what it explains.
class VideoRow extends StatelessWidget {
  final LessonLink video;

  const VideoRow({super.key, required this.video});

  @override
  Widget build(BuildContext context) {
    final channel = video.channel.isEmpty ? 'YouTube' : video.channel;
    return ResourceRow(
      icon: Icons.smart_display,
      color: AppColors.red,
      title: '${video.isArabic ? '🇪🇬' : '🇬🇧'}  ${video.title}',
      subtitle: '$channel · ${AppSettings.tr('Most viewed', 'الأكتر مشاهدة')}'
          '${video.note.isEmpty ? '' : ' · ${video.note}'}',
      onTap: () => openVideo(video),
    );
  }
}

// A learning website row: the site, the kind (free course, docs...) and
// what the student will learn there.
class ResourceLinkRow extends StatelessWidget {
  final LessonLink doc;

  const ResourceLinkRow({super.key, required this.doc});

  @override
  Widget build(BuildContext context) {
    final kind = doc.type.isEmpty ? '' : ' · ${doc.type}';
    return ResourceRow(
      icon: doc.type.toLowerCase().contains('course')
          ? Icons.school_outlined
          : Icons.menu_book,
      color: AppColors.primary,
      title: doc.title,
      subtitle: '${doc.site.isEmpty ? doc.domain : doc.site}$kind'
          '${doc.note.isEmpty ? '' : '\n${doc.note}'}',
      onTap: () => openResource(doc),
    );
  }
}