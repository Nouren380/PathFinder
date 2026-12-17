import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/tracks.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../cubit/roadmaps_cubit.dart';
import '../cubit/roadmaps_state.dart';
import '../data/roadmap_model.dart';
import 'ai_advisor_page.dart';
import 'today_page.dart';

// Home — PathFinder (same layout as the design).
// Tabs: 0 Home, 1 Track Path, 2 Roadmap, 3 AI Advisor, 4 Progress, 5 Profile.
class HomePage extends StatelessWidget {
  final void Function(int index) onOpenTab;

  const HomePage({super.key, required this.onOpenTab});

  void _search(BuildContext context, String text) {
    if (text.trim().isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AiAdvisorPage(initialTopic: text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = FirebaseAuth.instance.currentUser?.displayName ?? '';
    final firstName = name.split(' ').first;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        // Top bar: (back) + logo + language + profile
        const PfHeader(logo: true, padding: EdgeInsets.only(top: 4, bottom: 4)),
        const SizedBox(height: 16),
        Text(AppSettings.tr('Hello, $firstName 👋', 'أهلاً يا $firstName 👋'),
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(
            AppSettings.tr('Select a field to explore structured roadmaps & milestones',
                'اختار مجال وشوف خريطة التعلّم بتاعته خطوة بخطوة'),
            style: const TextStyle(color: AppColors.grey)),
        const SizedBox(height: 14),

        // Search: any topic goes to the AI Advisor
        TextField(
          decoration: InputDecoration(
            hintText: AppSettings.tr('Search any field (e.g. Flutter, Pentesting, CCNA)',
                'دوّر على أي مجال (مثلاً Flutter أو Pentesting أو CCNA)'),
            prefixIcon: const Icon(Icons.search),
            suffixIcon: const Icon(Icons.tune),
            filled: true,
            fillColor: AppColors.card(context),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: AppColors.line(context)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: AppColors.line(context)),
            ),
          ),
          onSubmitted: (text) => _search(context, text),
        ),
        const SizedBox(height: 16),

        // Quick start guide
        PfCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PfLabel(AppSettings.tr('Quick Start Guide', 'ابدأ بسرعة')),
                        Text(AppSettings.tr('How to Use PathFinder', 'إزاي تستخدم PathFinder'),
                            style: const TextStyle(
                                fontSize: 19, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  CircleAvatar(
                    backgroundColor:
                        AppColors.soft(context, AppColors.primaryLight),
                    child: const Icon(Icons.explore, color: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _GuideStep(1, AppSettings.tr('Pick a Field', 'اختار مجال'),
                        AppSettings.tr('Explore tracks below', 'شوف التراكات تحت')),
                    const SizedBox(width: 8),
                    _GuideStep(2, AppSettings.tr('AI Roadmap', 'خريطة بالـ AI'),
                        AppSettings.tr('Get a custom plan', 'خطة على مقاسك')),
                    const SizedBox(width: 8),
                    _GuideStep(3, AppSettings.tr('Learn & Quiz', 'ذاكر وامتحن'),
                        AppSettings.tr('Track progress', 'تابع تقدّمك')),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              PfButton(
                text: AppSettings.tr('Start with AI Advisor', 'ابدأ مع المساعد الذكي'),
                icon: Icons.auto_awesome,
                onPressed: () => onOpenTab(3),
              ),
            ],
          ),
        ),

        // Streak + Study today + active track
        BlocBuilder<RoadmapsCubit, RoadmapsState>(
          builder: (context, state) {
            if (state is! RoadmapsLoaded) return const SizedBox();
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _StreakCard(streak: state.streak)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _TodayCard(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                TodayPage(roadmaps: state.roadmaps),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (state.active != null)
                  _ActiveTrackCard(
                    roadmap: state.active!,
                    onResume: () => onOpenTab(2),
                  ),
              ],
            );
          },
        ),

        const SizedBox(height: 8),
        Text(AppSettings.tr('Engineering Disciplines', 'المجالات'),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        for (int i = 0; i < disciplines.length; i++)
          _DisciplineCard(
            number: i + 1,
            discipline: disciplines[i],
            // Software Engineering opens its 9 tracks,
            // the other fields go to the AI Advisor (Gemini builds them).
            onEnter: i == 0
                ? () => onOpenTab(1)
                : () => _search(context, disciplines[i].name),
          ),

        // Ask AI banner
        PfCard(
          color: AppColors.soft(context, AppColors.primaryLight),
          borderColor: AppColors.primary.withValues(alpha: 0.3),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.smart_toy, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppSettings.tr('Unsure which track fits you?', 'مش عارف تختار أنهي تراك؟'),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    Text(
                        AppSettings.tr('Gemini AI asks you 3 questions and picks the best track',
                            'Gemini AI هيسألك 3 أسئلة ويختارلك أنسب تراك'),
                        style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => onOpenTab(1),
                child: Text(AppSettings.tr('Ask AI', 'اسأل AI')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// One of the 3 steps in "How to Use PathFinder".
class _GuideStep extends StatelessWidget {
  final int number;
  final String title;
  final String subtitle;

  const _GuideStep(this.number, this.title, this.subtitle);

  @override
  Widget build(BuildContext context) {
    final first = number == 1;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line(context)),
        ),
        child: Column(
          children: [
            CircleAvatar(
              radius: 15,
              backgroundColor: first
                  ? AppColors.primary
                  : AppColors.soft(context, AppColors.primaryLight),
              child: Text('$number',
                  style: TextStyle(
                      color: first ? Colors.white : AppColors.primary)),
            ),
            const SizedBox(height: 8),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.grey)),
          ],
        ),
      ),
    );
  }
}

class _ActiveTrackCard extends StatelessWidget {
  final Roadmap roadmap;
  final VoidCallback onResume;

  const _ActiveTrackCard({required this.roadmap, required this.onResume});

  @override
  Widget build(BuildContext context) {
    final active = roadmap.activeSection;
    final phase = active == -1
        ? AppSettings.tr('All phases passed 🎉', 'خلصت كل المراحل 🎉')
        : '${AppSettings.tr('Phase', 'المرحلة')} ${active + 1}: ${roadmap.sections[active].title}';
    return PfCard(
      onTap: onResume,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor:
                    AppColors.soft(context, AppColors.primaryLight),
                child: const Icon(Icons.trending_up, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text('${AppSettings.tr('Active Track', 'التراك الحالي')}: ${roadmap.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
              ),
              Text(
                ' ${roadmap.doneModules}/${roadmap.totalModules} ${AppSettings.tr('Done', 'خلص')} '
                '(${roadmap.percent}%)',
                style: const TextStyle(color: AppColors.primary, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: roadmap.progress,
              minHeight: 8,
              color: AppColors.primary,
              backgroundColor: AppColors.line(context),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.schedule, size: 15, color: AppColors.orange),
              const SizedBox(width: 4),
              Expanded(
                child: Text(phase,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        const TextStyle(fontSize: 13, color: AppColors.grey)),
              ),
              Text(AppSettings.tr('Resume →', 'كمّل ←'),
                  style: const TextStyle(
                      color: AppColors.primary, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }
}

class _DisciplineCard extends StatelessWidget {
  final int number;
  final Discipline discipline;
  final VoidCallback onEnter;

  const _DisciplineCard({
    required this.number,
    required this.discipline,
    required this.onEnter,
  });

  @override
  Widget build(BuildContext context) {
    return PfCard(
      onTap: onEnter,
      borderColor: AppColors.primary.withValues(alpha: 0.4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(discipline.icon, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('${AppSettings.tr('DISCIPLINE', 'المجال')} 0$number',
                        style: const TextStyle(
                            fontFamily: monoFont,
                            letterSpacing: 1,
                            color: AppColors.primary)),
                    const Spacer(),
                    PfPill(
                        text: AppSettings.tr('Available', 'متاح'),
                        textColor: AppColors.green,
                        background:
                            AppColors.soft(context, AppColors.greenLight)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(discipline.name,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(discipline.about,
                    style: const TextStyle(color: AppColors.grey)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text(
                        number == 1
                            ? AppSettings.tr('9 Career Tracks Ready', '9 تراكات جاهزة')
                            : AppSettings.tr('Gemini builds your roadmap', 'Gemini بيعملك الخريطة'),
                        style: const TextStyle(
                            color: AppColors.green, fontSize: 13)),
                    Text(
                        number == 1
                            ? AppSettings.tr('Enter Tracks Hub →', 'ادخل على التراكات ←')
                            : AppSettings.tr('Build my roadmap →', 'اعملي الخريطة ←'),
                        style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Shows how many days in a row the user finished a topic.
class _StreakCard extends StatelessWidget {
  final int streak;

  const _StreakCard({required this.streak});

  @override
  Widget build(BuildContext context) {
    return PfCard(
      color: AppColors.soft(context, AppColors.orangeLight),
      borderColor: AppColors.orange.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.local_fire_department, color: AppColors.orange),
          const SizedBox(height: 6),
          Text(
            AppSettings.tr('$streak ${streak == 1 ? 'day' : 'days'}', '$streak يوم'),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          Text(
            streak == 0
                ? AppSettings.tr('Finish a topic to start', 'خلص موضوع عشان تبدأ')
                : AppSettings.tr('Study streak', 'أيام ورا بعض'),
            style: const TextStyle(fontSize: 12, color: AppColors.grey),
          ),
        ],
      ),
    );
  }
}

// Opens the "What should I study today?" page.
class _TodayCard extends StatelessWidget {
  final VoidCallback onTap;

  const _TodayCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return PfCard(
      onTap: onTap,
      color: AppColors.soft(context, AppColors.primaryLight),
      borderColor: AppColors.primary.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.today, color: AppColors.primary),
          const SizedBox(height: 6),
          Text(AppSettings.tr('Study today', 'ذاكر النهارده'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text(AppSettings.tr('Ask Gemini for a plan', 'Gemini يعملك خطة'),
              style: const TextStyle(fontSize: 12, color: AppColors.grey)),
        ],
      ),
    );
  }
}