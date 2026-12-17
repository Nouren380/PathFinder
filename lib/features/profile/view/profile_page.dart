import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/theme_cubit.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../../login/data/auth_repository.dart';
import '../../roadmap/cubit/roadmaps_cubit.dart';
import '../../roadmap/cubit/roadmaps_state.dart';
import '../../roadmap/data/roadmap_model.dart';
import '../../roadmap/data/study_repository.dart';
import '../../roadmap/view/certificate_page.dart';
import '../../roadmap/view/widgets/leaderboard_card.dart';

// Profile & Settings (same layout as the design).
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final AuthRepository _authRepository = AuthRepository();
  final StudyRepository _studyRepository = StudyRepository();
  Map<String, dynamic> _profile = {};
  int _trackScore = 0; // average score of all quizzes, in %

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await _authRepository.getProfile();
      final exams = await _studyRepository.getExamResults();
      int sum = 0;
      for (final exam in exams) {
        sum += exam.percent;
      }
      setState(() {
        _profile = profile;
        _trackScore = exams.isEmpty ? 0 : (sum / exams.length).round();
      });
    } catch (e) {
      // Keep the empty profile if Firestore fails.
    }
  }

  void _changeLanguage(String language) async {
    setState(() {
      AppSettings.language = language;
    });
    AppSettings.refreshScreens();
    await _studyRepository.saveLanguage(language);
  }

  Future<void> _logout() async {
    await _authRepository.logout();
    if (!mounted) return;
    // The login page is outside the bottom bar, so use the main navigator.
    Navigator.of(context, rootNavigator: true)
        .pushNamedAndRemoveUntil('/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final name = user?.displayName ?? '';
    final goal = '${_profile['goal'] ?? ''}';

    return BlocBuilder<RoadmapsCubit, RoadmapsState>(
      builder: (context, state) {
        final loaded = state is RoadmapsLoaded ? state : null;
        int skillsDone = 0;
        for (final roadmap in loaded?.roadmaps ?? const <Roadmap>[]) {
          skillsDone += roadmap.doneModules;
        }

        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            PfHeader(
              logo: true,
              onLanguageChanged: () => setState(() {}),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  PfLabel(AppSettings.tr('Account Center', 'حسابك')),
                  Text(AppSettings.tr('Profile & Settings', 'البروفايل والإعدادات'),
                      style:
                          const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 14),

                  // Avatar + stats
                  PfCard(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const ProfileCircle(size: 64),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name,
                                      style: const TextStyle(
                                          fontSize: 19,
                                          fontWeight: FontWeight.bold)),
                                  Text(
                                      goal.isEmpty
                                          ? AppSettings.tr('Student', 'طالب')
                                          : goal,
                                      style: const TextStyle(
                                          color: AppColors.primary)),
                                  Text(user?.email ?? '',
                                      style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.grey)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _stat('$skillsDone', AppSettings.tr('Skills Done', 'مهارات خلصت')),
                            _stat('$_trackScore%', AppSettings.tr('Track Score', 'درجتك')),
                            _stat('${loaded?.streak ?? 0} 🔥', AppSettings.tr('Streak', 'أيام ورا بعض')),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Appearance mode
                  BlocBuilder<ThemeCubit, bool>(
                    builder: (context, isDark) {
                      return PfCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: Icon(
                              isDark ? Icons.dark_mode : Icons.light_mode,
                              color: AppColors.primary),
                          title: Text(AppSettings.tr('Appearance Mode', 'شكل الأبلكيشن'),
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(isDark
                              ? AppSettings.tr('Dark', 'غامق')
                              : AppSettings.tr('Light', 'فاتح')),
                          value: isDark,
                          onChanged: (value) =>
                              context.read<ThemeCubit>().setDarkMode(value),
                        ),
                      );
                    },
                  ),

                  _certificateCard(loaded),
                  const LeaderboardCard(bigTitle: true),
                  _preferencesCard(),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _stat(String value, String label) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(value,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(label,
                style: const TextStyle(fontSize: 11, color: AppColors.grey)),
          ],
        ),
      ),
    );
  }

  // The certificate of the active track.
  Widget _certificateCard(RoadmapsLoaded? state) {
    final roadmap = state?.active;
    final total = roadmap?.sections.length ?? 0;
    final percent = roadmap == null || total == 0
        ? 0
        : (roadmap.passedSections * 100 / total).round();
    final done = percent == 100;

    return PfCard(
      onTap: done
          ? () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => CertificatePage(roadmap: roadmap!)),
              )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.workspace_premium, color: AppColors.orange),
              const SizedBox(width: 8),
              Expanded(
                  child: PfLabel(AppSettings.tr('Certificate of Completion', 'شهادة الإتمام'),
                      color: AppColors.grey)),
              done
                  ? PfPill(
                      text: AppSettings.tr('Unlocked', 'مفتوحة'),
                      textColor: AppColors.green,
                      background: AppColors.soft(context, AppColors.greenLight))
                  : PfPill(
                      text: AppSettings.tr('Locked', 'مقفولة'),
                      icon: Icons.lock_outline,
                      textColor: AppColors.grey,
                      background: AppColors.line(context)),
            ],
          ),
          const SizedBox(height: 10),
          Text(roadmap?.title ?? AppSettings.tr('No track yet', 'لسه مفيش تراك'),
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: percent / 100,
                    minHeight: 8,
                    color: AppColors.orange,
                    backgroundColor: AppColors.line(context),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('$percent%',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: AppColors.orange)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _preferencesCard() {
    final isArabic = AppSettings.language == 'Arabic';
    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PfLabel(AppSettings.tr('Account & AI Preferences', 'إعدادات الحساب والـ AI'),
              color: AppColors.grey),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.translate, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(AppSettings.tr('Language', 'اللغة'),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // EN / عربي عامية switch
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              children: [
                _languageTab('EN', !isArabic, () => _changeLanguage('English')),
                _languageTab(
                    'عربي', isArabic, () => _changeLanguage('Arabic')),
              ],
            ),
          ),
          const Divider(height: 28),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.flag, color: AppColors.primary),
            title: Text(AppSettings.tr('Career goal', 'هدفك'),
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('${_profile['goal'] ?? '-'}'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.bar_chart, color: AppColors.primary),
            title: Text(AppSettings.tr('Experience level', 'مستواك'),
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('${_profile['level'] ?? '-'}'),
          ),
          const Divider(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.auto_awesome, color: AppColors.primary),
            title: Text(AppSettings.tr('Gemini AI', 'Gemini AI'),
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(AppSettings.tr(
                'Level: ${_profile['level'] ?? 'Beginner'} · lessons, quizzes and roadmaps are made for you',
                'المستوى: ${_profile['level'] ?? 'Beginner'} · الدروس والكويزات والخرايط بتتعمل ليك')),
          ),
          const Divider(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.logout, color: AppColors.red),
            title: Text(AppSettings.tr('Log Out', 'تسجيل الخروج'),
                style: const TextStyle(
                    color: AppColors.red, fontWeight: FontWeight.w600)),
            onTap: _logout,
          ),
        ],
      ),
    );
  }

  Widget _languageTab(String text, bool selected, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : null,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Text(text,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.grey,
              )),
        ),
      ),
    );
  }
}
