import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../cubit/roadmaps_cubit.dart';
import '../cubit/roadmaps_state.dart';
import '../data/lesson_model.dart';
import '../data/roadmap_model.dart';
import '../data/study_repository.dart';
import '../../../shared/app_settings.dart';
import 'mistakes_page.dart';
import 'roadmap_details_page.dart';
import 'widgets/leaderboard_card.dart';

// My Progress — Exams & Analytics.
class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key});

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  final StudyRepository _repository = StudyRepository();

  List<int> _days = List.filled(14, 0); // activity of the last 14 days
  List<ExamResult> _exams = [];
  int _mistakes = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() async {
    try {
      final days = await _repository.getActivity(14);
      final exams = await _repository.getExamResults();
      final mistakes = await _repository.getMistakes();
      setState(() {
        _days = days;
        _exams = exams;
        _mistakes = mistakes.length;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RoadmapsCubit, RoadmapsState>(
      builder: (context, state) {
        final List<Roadmap> roadmaps =
            state is RoadmapsLoaded ? state.roadmaps : [];
        final streak = state is RoadmapsLoaded ? state.streak : 0;

        int total = 0;
        int done = 0;
        int projects = 0;
        for (final roadmap in roadmaps) {
          total += roadmap.totalModules;
          done += roadmap.doneModules;
          // The mini-project is built after the first 2 modules.
          if (roadmap.passedSections >= 2) projects++;
        }
        final percent = total == 0 ? 0 : (done * 100 / total).round();

        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            PfHeader(
              smallLabel: AppSettings.tr('Learning Analytics', 'تحليل المذاكرة'),
              title: AppSettings.tr('My Progress', 'تقدّمي'),
              trailing: PfPill(
                text: AppSettings.tr('Synced', 'متزامن'),
                icon: Icons.cloud_done,
                textColor: AppColors.green,
                background: AppColors.soft(context, AppColors.greenLight),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _completionCard(percent, done, projects, streak),
                  _velocityCard(),
                  _examsCard(),
                  const LeaderboardCard(),
                  Text(AppSettings.tr('Enrolled Roadmaps', 'الخرايط بتاعتي'),
                      style:
                          const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  for (final roadmap in roadmaps) _roadmapCard(roadmap),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _completionCard(int percent, int done, int projects, int streak) {
    return PfCard(
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: percent / 100,
                      strokeWidth: 10,
                      color: AppColors.primary,
                      backgroundColor: AppColors.line(context),
                    ),
                    Center(
                      child: Text('$percent%',
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PfLabel(AppSettings.tr('Overall completion', 'نسبة الإنجاز'),
                        color: AppColors.grey),
                    const SizedBox(height: 4),
                    Text(AppSettings.tr(
                        'Keep going! Every lesson brings you closer to being job ready.',
                        'كمّل! كل درس بيقرّبك إنك تبقى جاهز للشغل.')),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _StatTile(
                  icon: Icons.psychology,
                  color: AppColors.primary,
                  value: '$done',
                  label: AppSettings.tr('Skills Mastered', 'مهارات اتعلمتها')),
              const SizedBox(width: 8),
              _StatTile(
                  icon: Icons.construction,
                  color: AppColors.orange,
                  value: '$projects',
                  label: AppSettings.tr('Projects Built', 'مشاريع')),
              const SizedBox(width: 8),
              _StatTile(
                  icon: Icons.local_fire_department,
                  color: AppColors.red,
                  value: '$streak',
                  label: AppSettings.tr('Current Streak', 'أيام ورا بعض')),
            ],
          ),
        ],
      ),
    );
  }

  // Bar chart of the last 7 days (lessons opened + quizzes taken).
  Widget _velocityCard() {
    final lastWeek = _days.sublist(0, 7).fold(0, (a, b) => a + b);
    final thisWeekDays = _days.sublist(7);
    final thisWeek = thisWeekDays.fold(0, (a, b) => a + b);
    final change = lastWeek == 0
        ? (thisWeek > 0 ? 100 : 0)
        : ((thisWeek - lastWeek) * 100 / lastWeek).round();
    final highest = thisWeekDays.fold(1, (a, b) => a > b ? a : b);
    final dayNames = AppSettings.language == 'Arabic'
        ? ['إتنين', 'تلات', 'أربع', 'خميس', 'جمعة', 'سبت', 'حد']
        : ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final today = DateTime.now().weekday; // 1 = Monday

    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppSettings.tr('Learning Velocity', 'سرعة المذاكرة'),
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
                    Text(AppSettings.tr('Last 7 days activity', 'نشاطك آخر 7 أيام'),
                        style: const TextStyle(fontSize: 12, color: AppColors.grey)),
                  ],
                ),
              ),
              PfPill(
                text: '${change >= 0 ? '+' : ''}$change% ${AppSettings.tr('vs last week', 'عن الأسبوع اللي فات')}',
                textColor: change >= 0 ? AppColors.green : AppColors.red,
                background: change >= 0
                    ? AppColors.soft(context, AppColors.greenLight)
                    : AppColors.soft(context, AppColors.redLight),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else
            SizedBox(
              height: 130,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (int i = 0; i < 7; i++)
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text('${thisWeekDays[i]}',
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.grey)),
                          const SizedBox(height: 4),
                          Container(
                            width: 22,
                            height: 6 + 84 * thisWeekDays[i] / highest,
                            decoration: BoxDecoration(
                              color: i == 6
                                  ? AppColors.primary
                                  : AppColors.primary.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 6),
                          // The day name (the last bar is today)
                          Text(dayNames[(today - 7 + i) % 7],
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.grey)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // One enrolled roadmap with its progress (tap to open it).
  Widget _roadmapCard(Roadmap roadmap) {
    return PfCard(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => RoadmapDetailsPage(roadmapId: roadmap.id),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(roadmap.title,
                    textDirection: AppSettings.directionOf(roadmap.title),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              Text('${roadmap.percent}%',
                  style: const TextStyle(
                      color: AppColors.primary, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
              '${roadmap.level} • ${roadmap.duration} • '
              '${roadmap.doneModules}/${roadmap.totalModules} ${AppSettings.tr('topics', 'مواضيع')}',
              style: const TextStyle(fontSize: 12, color: AppColors.grey)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: roadmap.progress,
              minHeight: 6,
              color: AppColors.primary,
              backgroundColor: AppColors.line(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _examsCard() {
    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(AppSettings.tr('Exams & Mistakes', 'الامتحانات والأخطاء'),
                    style:
                        const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              ),
              PfPill(
                text: '$_mistakes ${AppSettings.tr('Mistakes', 'أخطاء')}',
                textColor: AppColors.red,
                background: AppColors.soft(context, AppColors.redLight),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (!_isLoading && _exams.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                  AppSettings.tr('No quizzes yet. Take a quiz from any lesson.',
                      'لسه مفيش كويزات. حل كويز من أي درس.'),
                  style: const TextStyle(color: AppColors.grey)),
            ),
          for (final exam in _exams)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(exam.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(
                          '${AppSettings.tr('Score', 'الدرجة')}: ${exam.score}/${exam.total} · '
                          '${exam.mistakes} ${AppSettings.tr('mistakes', 'أخطاء')}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.grey),
                        ),
                      ],
                    ),
                  ),
                  if (exam.mistakes == 0)
                    PfPill(
                      text: AppSettings.tr('Passed', 'نجحت'),
                      icon: Icons.check_circle,
                      textColor: AppColors.green,
                      background: AppColors.soft(context, AppColors.greenLight),
                    )
                  else
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.red,
                        side: const BorderSide(color: AppColors.red),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const MistakesPage()),
                      ),
                      child: Text(AppSettings.tr('Review', 'راجع')),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  const _StatTile({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(value,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: AppColors.grey)),
          ],
        ),
      ),
    );
  }
}
