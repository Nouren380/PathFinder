import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../cubit/roadmaps_cubit.dart';
import '../cubit/roadmaps_state.dart';
import '../data/roadmap_model.dart';
import 'ai_advisor_page.dart';
import 'cheat_sheet_page.dart';
import 'cv_page.dart';
import 'certificate_page.dart';
import 'interview_page.dart';
import 'lesson_page.dart';
import 'mistakes_page.dart';
import 'project_page.dart';
import 'quiz_page.dart';
import 'widgets/leaderboard_card.dart';

// Short name for the Arabic / English words.
String _tr(String english, String arabic) => AppSettings.tr(english, arabic);

// A saved roadmap, opened from a page (it has a back arrow).
class RoadmapDetailsPage extends StatelessWidget {
  final String roadmapId;

  const RoadmapDetailsPage({super.key, required this.roadmapId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<RoadmapsCubit, RoadmapsState>(
          builder: (context, state) {
            if (state is! RoadmapsLoaded) {
              return const Center(child: CircularProgressIndicator());
            }
            final matches = state.roadmaps.where((r) => r.id == roadmapId);
            if (matches.isEmpty) {
              return Center(child: Text(_tr('Roadmap not found', 'الخريطة مش موجودة')));
            }
            return RoadmapTemplate(roadmap: matches.first, showBack: true);
          },
        ),
      ),
    );
  }
}

// A roadmap that Gemini just generated (not saved yet).
class RoadmapPreviewPage extends StatelessWidget {
  final Roadmap roadmap;
  final VoidCallback onRegenerate;
  final VoidCallback onSave;

  const RoadmapPreviewPage({
    super.key,
    required this.roadmap,
    required this.onRegenerate,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RoadmapTemplate(
          roadmap: roadmap,
          showBack: true,
          preview: true,
          onRegenerate: onRegenerate,
          onSave: onSave,
        ),
      ),
    );
  }
}

// "My Roadmap": the same design for every roadmap.
// How it works (same as before):
//   1. Open a topic and read its lesson.
//   2. Pass a quick quiz (3 questions) -> the topic is done.
//   3. All topics of a phase done -> the phase exam (6 questions).
//   4. Pass the exam -> the next phase opens.
class RoadmapTemplate extends StatelessWidget {
  final Roadmap roadmap;
  final bool showBack;
  final bool preview; // true = not saved yet
  final VoidCallback? onRegenerate;
  final VoidCallback? onSave;
  final Widget? topWidget; // e.g. the list of my roadmaps in the Roadmap tab

  const RoadmapTemplate({
    super.key,
    required this.roadmap,
    this.showBack = false,
    this.preview = false,
    this.onRegenerate,
    this.onSave,
    this.topWidget,
  });

  void _open(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => page));
  }

  // The titles of the topics the student finished.
  List<String> _doneTopics() {
    final topics = <String>[];
    for (final section in roadmap.sections) {
      for (final module in section.modules) {
        if (module.done) topics.add(module.title);
      }
    }
    return topics;
  }

  String _topicsOf(RoadmapSection section) =>
      section.modules.map((m) => m.title).join(', ');

  // The first topic that is not done yet in an open phase.
  void _continue(BuildContext context) {
    for (int s = 0; s < roadmap.sections.length; s++) {
      if (!roadmap.isPhaseOpen(s)) continue;
      final modules = roadmap.sections[s].modules;
      for (int m = 0; m < modules.length; m++) {
        if (!modules[m].done) {
          _open(context,
              LessonPage(roadmap: roadmap, sectionIndex: s, moduleIndex: m));
          return;
        }
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_tr('Take the phase exam to continue.',
            'امتحن امتحان المرحلة عشان تكمل.'))));
  }

  @override
  Widget build(BuildContext context) {
    final sections = roadmap.sections;

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        PfHeader(
          title: _tr('My Roadmap', 'خريطتي'),
          subtitle: roadmap.track.isEmpty ? roadmap.title : roadmap.track,
          showBack: showBack,
          trailing: preview
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const LanguagePill(),
                    IconButton(
                      tooltip: _tr('Delete roadmap', 'امسح الخريطة'),
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _confirmDelete(context),
                    ),
                  ],
                ),
        ),
        if (topWidget != null) topWidget!,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HeroCard(roadmap: roadmap),
              if (!preview) _actions(context),
              _howItWorks(context),

              // The phases, connected by a line
              for (int s = 0; s < sections.length; s++) ...[
                _PhaseTile(
                  roadmap: roadmap,
                  index: s,
                  preview: preview,
                  isLast: s == sections.length - 1,
                  onOpenTopic: (m) => _open(
                    context,
                    LessonPage(
                        roadmap: roadmap, sectionIndex: s, moduleIndex: m),
                  ),
                  onProject: () => _open(
                      context, ProjectPage(roadmap: roadmap, sectionIndex: s)),
                  onCheatSheet: () => _open(context,
                      CheatSheetPage(roadmap: roadmap, sectionIndex: s)),
                  onExam: () => _takeExam(context, s),
                ),
                // The mini-project comes after the first 2 phases
                if (s == (sections.length < 2 ? sections.length - 1 : 1) &&
                    roadmap.projectTitle.isNotEmpty)
                  _ProjectCard(roadmap: roadmap),
              ],

              const SizedBox(height: 6),
              if (!preview) const LeaderboardCard(),
              _CertificateCard(roadmap: roadmap, preview: preview),
              const SizedBox(height: 6),
              _footer(context),
            ],
          ),
        ),
      ],
    );
  }

  // Final exam of a phase: 6 questions, 4 correct open the next phase.
  void _takeExam(BuildContext context, int s) async {
    final cubit = context.read<RoadmapsCubit>();
    final score = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (context) => QuizPage(
          roadmapTitle: roadmap.title,
          moduleTitle: 'Phase "${roadmap.sections[s].title}" '
              '(topics: ${_topicsOf(roadmap.sections[s])})',
          heading: _tr('Phase ${s + 1} Exam', 'امتحان المرحلة ${s + 1}'),
          questionCount: 6,
          passScore: 4,
          isPhaseExam: true,
          lessonIds: [
            for (int m = 0; m < roadmap.sections[s].modules.length; m++)
              '${roadmap.id}_${s}_$m',
          ],
        ),
      ),
    );
    if (score != null) cubit.passPhaseExam(roadmap, s, score: score);
  }

  // My Mistakes, Mock Interview, CV Skills.
  Widget _actions(BuildContext context) {
    void needOneTopic() {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_tr('Finish one topic first.', 'خلص موضوع واحد الأول.'))));
    }

    return Row(
      children: [
        _ActionBox(
          icon: Icons.error_outline,
          color: AppColors.red,
          title: _tr('My Mistakes', 'أخطائي'),
          subtitle: _tr('Review quiz errors', 'راجع غلطاتك'),
          onTap: () => _open(context, const MistakesPage()),
        ),
        const SizedBox(width: 8),
        _ActionBox(
          icon: Icons.work_outline,
          color: AppColors.green,
          title: _tr('Job Ready', 'جاهز للشغل'),
          subtitle: _tr('Mock interview', 'إنترفيو تجريبي'),
          onTap: () {
            final topics = _doneTopics();
            if (topics.isEmpty) return needOneTopic();
            _open(context,
                InterviewPage(roadmapTitle: roadmap.title, doneTopics: topics));
          },
        ),
        const SizedBox(width: 8),
        _ActionBox(
          icon: Icons.badge_outlined,
          color: AppColors.orange,
          title: _tr('CV Skills', 'مهارات الـ CV'),
          subtitle: _tr('From your topics', 'من اللي خلصته'),
          onTap: () {
            final topics = _doneTopics();
            if (topics.isEmpty) return needOneTopic();
            _open(
              context,
              CvPage(
                roadmapTitle: roadmap.title,
                doneTopics: topics,
                projects: [
                  if (roadmap.projectTitle.isNotEmpty) roadmap.projectTitle,
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  // The steps of the roadmap, so the order is clear.
  Widget _howItWorks(BuildContext context) {
    final steps = [
      _tr('Read the lesson', 'اقرا الدرس'),
      _tr('Pass the quiz', 'حل الكويز'),
      _tr('Phase exam', 'امتحان المرحلة'),
      _tr('Next phase', 'المرحلة الجاية'),
    ];
    return PfCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Row(
        children: [
          for (int i = 0; i < steps.length; i++) ...[
            Expanded(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: AppColors.primary,
                    child: Text('${i + 1}',
                        style:
                            const TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                  const SizedBox(height: 4),
                  Text(steps[i],
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11)),
                ],
              ),
            ),
            if (i < steps.length - 1)
              const Icon(Icons.chevron_right, color: AppColors.grey, size: 18),
          ],
        ],
      ),
    );
  }

  Widget _footer(BuildContext context) {
    if (preview) {
      return Row(
        children: [
          Expanded(
            child: PfOutlineButton(
                text: _tr('Regenerate', 'اعمل واحدة تانية'),
                icon: Icons.refresh,
                onPressed: onRegenerate),
          ),
          const SizedBox(width: 10),
          Expanded(
              child: PfButton(
                  text: _tr('Save & start', 'احفظ وابدأ'), onPressed: onSave)),
        ],
      );
    }
    final finished = roadmap.percent == 100;
    return Row(
      children: [
        Expanded(
          child: PfOutlineButton(
            text: _tr('Regenerate', 'اعمل واحدة جديدة'),
            icon: Icons.refresh,
            onPressed: () => _open(
              context,
              AiAdvisorPage(
                  initialTopic:
                      roadmap.track.isEmpty ? roadmap.title : roadmap.track),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: PfButton(
            text: finished
                ? _tr('Certificate', 'الشهادة')
                : _tr('Continue', 'كمّل'),
            arrow: true,
            onPressed: finished
                ? () => _open(context, CertificatePage(roadmap: roadmap))
                : () => _continue(context),
          ),
        ),
      ],
    );
  }

  void _confirmDelete(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_tr('Delete roadmap?', 'تمسح الخريطة؟')),
        content: Text(_tr('"${roadmap.title}" and its progress will be deleted.',
            'هتتمسح "${roadmap.title}" وكل تقدّمك فيها.')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_tr('Cancel', 'لأ')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_tr('Delete', 'امسح'),
                style: const TextStyle(color: AppColors.red)),
          ),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    context.read<RoadmapsCubit>().deleteRoadmap(roadmap.id);
    if (showBack) Navigator.pop(context);
  }
}

// The purple card at the top.
class _HeroCard extends StatelessWidget {
  final Roadmap roadmap;

  const _HeroCard({required this.roadmap});

  @override
  Widget build(BuildContext context) {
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
            text: _tr('AI-GENERATED • PERSONALIZED TRACK',
                'معمولة بالـ AI • مخصوصة ليك'),
            icon: Icons.auto_awesome,
            textColor: Colors.white,
            background: white20,
          ),
          const SizedBox(height: 12),
          Text(roadmap.title,
              textDirection: AppSettings.directionOf(roadmap.title),
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(roadmap.description,
              textDirection: AppSettings.directionOf(roadmap.description),
              style: const TextStyle(color: Colors.white70, height: 1.4)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              PfPill(
                  text: roadmap.level,
                  icon: Icons.signal_cellular_alt,
                  textColor: Colors.white,
                  background: white20),
              PfPill(
                  text: roadmap.duration,
                  icon: Icons.schedule,
                  textColor: Colors.white,
                  background: white20),
              PfPill(
                  text: _tr('${roadmap.sections.length} Phase Exams',
                      '${roadmap.sections.length} امتحانات'),
                  icon: Icons.quiz_outlined,
                  textColor: Colors.white,
                  background: white20),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(_tr('Topics completed', 'المواضيع اللي خلصت'),
                  style: const TextStyle(color: Colors.white70)),
              const Spacer(),
              Text(
                  '${roadmap.doneModules} / ${roadmap.totalModules}  '
                  '(${roadmap.percent}%)',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: roadmap.progress,
              minHeight: 8,
              color: Colors.white,
              backgroundColor: Colors.white24,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _ActionBox({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: PfCard(
        onTap: onTap,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(title,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            Text(subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: AppColors.grey)),
          ],
        ),
      ),
    );
  }
}

enum _Status { passed, open, locked }

// One phase card with its number on the line at the left.
class _PhaseTile extends StatelessWidget {
  final Roadmap roadmap;
  final int index;
  final bool preview;
  final bool isLast;
  final void Function(int moduleIndex) onOpenTopic;
  final VoidCallback onProject;
  final VoidCallback onCheatSheet;
  final VoidCallback onExam;

  const _PhaseTile({
    required this.roadmap,
    required this.index,
    required this.preview,
    required this.isLast,
    required this.onOpenTopic,
    required this.onProject,
    required this.onCheatSheet,
    required this.onExam,
  });

  RoadmapSection get _section => roadmap.sections[index];

  _Status get _status {
    if (preview) return index == 0 ? _Status.open : _Status.locked;
    if (_section.examPassed) return _Status.passed;
    if (roadmap.isPhaseOpen(index)) return _Status.open;
    return _Status.locked;
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    final color = status == _Status.passed
        ? AppColors.green
        : status == _Status.open
            ? AppColors.primary
            : AppColors.grey;
    final number = (index + 1).toString().padLeft(2, '0');

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The number and the line
          SizedBox(
            width: 34,
            child: Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: status == _Status.locked
                        ? AppColors.card(context)
                        : color,
                    border: Border.all(color: color, width: 1.5),
                  ),
                  child: status == _Status.passed
                      ? const Icon(Icons.check, color: Colors.white, size: 18)
                      : Text(number,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: status == _Status.locked
                                  ? AppColors.grey
                                  : Colors.white)),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: status == _Status.passed
                          ? AppColors.green
                          : AppColors.line(context),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Opacity(
              opacity: status == _Status.locked ? 0.7 : 1,
              child: PfCard(
                borderColor: status == _Status.locked ? null : color,
                borderWidth: status == _Status.open ? 1.5 : 1,
                child: _content(context, status, color, number),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(
      BuildContext context, _Status status, Color color, String number) {
    final canStudy = status != _Status.locked && !preview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(_tr('PHASE $number', 'المرحلة $number'),
                style: TextStyle(
                    fontFamily: monoFont,
                    fontSize: 12,
                    color: color,
                    fontWeight: FontWeight.bold)),
            const Spacer(),
            if (status == _Status.passed)
              PfPill(
                  text: _tr('Passed', 'نجحت'),
                  icon: Icons.verified,
                  textColor: AppColors.green,
                  background: AppColors.soft(context, AppColors.greenLight)),
            if (status == _Status.open)
              PfPill(
                  text: preview
                      ? _tr('Start here', 'ابدأ من هنا')
                      : _tr('In Progress', 'شغال فيها')),
            if (status == _Status.locked)
              PfPill(
                  text: _tr('Locked', 'مقفولة'),
                  icon: Icons.lock_outline,
                  textColor: AppColors.grey,
                  background: AppColors.line(context)),
          ],
        ),
        const SizedBox(height: 8),
        Text(_section.title,
            textDirection: AppSettings.directionOf(_section.title),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(
          '${_section.modules.length} ${_tr('Topics', 'مواضيع')}'
          '${_section.subtitle.isEmpty ? '' : ' · ${_section.subtitle}'}',
          style: const TextStyle(fontSize: 13, color: AppColors.grey),
        ),
        const SizedBox(height: 10),

        // The topics: tap one to open its lesson
        for (int m = 0; m < _section.modules.length; m++)
          _topicRow(context, m, canStudy, color),

        if (status == _Status.locked && !preview)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              _tr('Finish Phase ${index.toString().padLeft(2, '0')} and pass '
                  'its exam to open this phase.',
                  'خلص المرحلة ${index.toString().padLeft(2, '0')} '
                  'وانجح في امتحانها عشان المرحلة دي تفتح.'),
              style: const TextStyle(fontSize: 12, color: AppColors.grey),
            ),
          ),

        if (canStudy) ...[
          Wrap(
            spacing: 4,
            children: [
              TextButton.icon(
                icon: const Icon(Icons.construction, size: 16),
                label: Text(_tr('Phase project', 'مشروع المرحلة')),
                onPressed: onProject,
              ),
              TextButton.icon(
                icon: const Icon(Icons.description_outlined, size: 16),
                label: Text(_tr('Cheat sheet', 'ملخص')),
                onPressed: onCheatSheet,
              ),
            ],
          ),
          // The phase exam: after all its topics are done
          if (!_section.examPassed) ...[
            const SizedBox(height: 4),
            if (_section.allDone)
              PfButton(
                text: _tr('Take Phase ${index + 1} Exam',
                    'امتحان المرحلة ${index + 1}'),
                icon: Icons.school,
                onPressed: onExam,
              )
            else
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.soft(context, AppColors.primaryLight),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lock_clock,
                        size: 18, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _tr('Phase exam opens after you finish all topics '
                            '(${_section.modules.where((t) => t.done).length}'
                            '/${_section.modules.length}).',
                            'امتحان المرحلة بيفتح لما تخلص كل المواضيع '
                            '(${_section.modules.where((t) => t.done).length}'
                            '/${_section.modules.length}).'),
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (_section.examPassed && _section.quizScore > 0)
            Text(_tr('Exam: ${_section.quizScore}/6 Correct',
                    'الامتحان: ${_section.quizScore}/6 صح'),
                style: const TextStyle(
                    color: AppColors.green, fontWeight: FontWeight.w600)),
        ],
      ],
    );
  }

  Widget _topicRow(BuildContext context, int m, bool canStudy, Color color) {
    final topic = _section.modules[m];
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: canStudy ? () => onOpenTopic(m) : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: topic.done
                ? AppColors.green.withValues(alpha: 0.5)
                : AppColors.line(context),
          ),
        ),
        child: Row(
          children: [
            Icon(
              topic.done
                  ? Icons.check_circle
                  : canStudy
                      ? Icons.play_circle_outline
                      : Icons.circle_outlined,
              size: 20,
              color: topic.done ? AppColors.green : color,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(topic.title,
                      textDirection: AppSettings.directionOf(topic.title),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  if (topic.description.isNotEmpty)
                    Text(topic.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textDirection:
                            AppSettings.directionOf(topic.description),
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.grey)),
                ],
              ),
            ),
            if (canStudy)
              Text(
                topic.done ? _tr('Done', 'خلص') : _tr('Lesson →', 'الدرس ←'),
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: topic.done ? AppColors.green : AppColors.primary),
              ),
          ],
        ),
      ),
    );
  }
}

// One answer with its letter (A, B, C, D). Used by the quiz.
class OptionTile extends StatelessWidget {
  final String letter;
  final String text;
  final bool selected;
  final Color? resultColor; // green / red after checking the answer
  final VoidCallback? onTap;

  const OptionTile({
    super.key,
    required this.letter,
    required this.text,
    required this.selected,
    this.resultColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = resultColor ?? (selected ? AppColors.primary : null);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color == null
                ? AppColors.card(context)
                : color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: color ?? AppColors.line(context),
              width: color == null ? 1 : 1.5,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor:
                    color ?? Theme.of(context).scaffoldBackgroundColor,
                child: Text(letter,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: color == null ? AppColors.grey : Colors.white)),
              ),
              const SizedBox(width: 10),
              Expanded(
                // Code answers (like "let x = 10;") are read left to right.
                child: Text(text,
                    textDirection: AppSettings.directionOf(text)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// The mini-project that Gemini planned for the roadmap.
class _ProjectCard extends StatelessWidget {
  final Roadmap roadmap;

  const _ProjectCard({required this.roadmap});

  @override
  Widget build(BuildContext context) {
    // The line keeps going on the left, between the phases.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 34,
            child: Center(
              child: Container(width: 2, color: AppColors.line(context)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: PfCard(
              color: AppColors.soft(context, AppColors.orangeLight),
              borderColor: AppColors.orange.withValues(alpha: 0.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.construction, color: AppColors.orange),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(roadmap.projectTitle,
                            textDirection:
                                AppSettings.directionOf(roadmap.projectTitle),
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                      PfPill(
                          text: _tr('Project', 'مشروع'),
                          textColor: Colors.white,
                          background: AppColors.orange),
                    ],
                  ),
                  if (roadmap.projectSubtitle.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(roadmap.projectSubtitle,
                          textDirection:
                              AppSettings.directionOf(roadmap.projectSubtitle),
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.grey)),
                    ),
                  const SizedBox(height: 10),
                  for (int i = 0; i < roadmap.projectSteps.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 10,
                            backgroundColor: AppColors.orange,
                            child: Text('${i + 1}',
                                style: const TextStyle(
                                    fontSize: 11, color: Colors.white)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(roadmap.projectSteps[i],
                                textDirection: AppSettings.directionOf(
                                    roadmap.projectSteps[i])),
                          ),
                        ],
                      ),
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

// The certificate opens when all topics are done (100%).
class _CertificateCard extends StatelessWidget {
  final Roadmap roadmap;
  final bool preview;

  const _CertificateCard({required this.roadmap, required this.preview});

  @override
  Widget build(BuildContext context) {
    final percent = roadmap.percent;
    final done = percent == 100 && !preview;

    return PfCard(
      onTap: done
          ? () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => CertificatePage(roadmap: roadmap)),
              )
          : null,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.soft(context, AppColors.orangeLight),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.workspace_premium, color: AppColors.orange),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_tr('Track Certificate', 'شهادة التراك'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                Text(
                  done
                      ? _tr('Tap to view your certificate', 'دوس عشان تشوف شهادتك')
                      : _tr('Finish all topics to unlock it',
                          'خلص كل المواضيع عشان تفتحها'),
                  style: const TextStyle(fontSize: 12, color: AppColors.grey),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: percent / 100,
                    minHeight: 6,
                    color: AppColors.orange,
                    backgroundColor: AppColors.line(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text('$percent%',
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.orange)),
        ],
      ),
    );
  }
}
