import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../cubit/generate_cubit.dart';
import '../cubit/generate_state.dart';
import '../cubit/roadmaps_cubit.dart';
import '../data/roadmap_model.dart';
import '../data/roadmap_repository.dart';
import '../data/study_repository.dart';
import 'roadmap_details_page.dart';

// AI Advisor — Track Setup: the student picks the level and the language,
// then Gemini generates the roadmap of the track.
class AiAdvisorPage extends StatelessWidget {
  final String initialTopic;

  const AiAdvisorPage({super.key, this.initialTopic = ''});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => GenerateCubit(RoadmapRepository()),
      child: AiAdvisorView(initialTopic: initialTopic),
    );
  }
}

class AiAdvisorView extends StatefulWidget {
  final String initialTopic;

  const AiAdvisorView({super.key, required this.initialTopic});

  @override
  State<AiAdvisorView> createState() => _AiAdvisorViewState();
}

class _AiAdvisorViewState extends State<AiAdvisorView> {
  late final TextEditingController _topicController =
      TextEditingController(text: widget.initialTopic);
  String _level = 'Beginner';

  // Opened from a track (it has a back arrow) or from the bottom bar.
  bool get _isPushed => widget.initialTopic.isNotEmpty;

  @override
  void dispose() {
    _topicController.dispose();
    super.dispose();
  }

  void _setLanguage(String language) async {
    setState(() {
      AppSettings.language = language;
    });
    await StudyRepository().saveLanguage(language);
  }

  void _generate() {
    context.read<GenerateCubit>().generate(_topicController.text, _level);
  }

  // Shows the generated roadmap in the "My Roadmap" design,
  // with "Regenerate" and "Save & start" at the bottom.
  void _openPreview(Roadmap roadmap) {
    final generateCubit = context.read<GenerateCubit>();
    final roadmapsCubit = context.read<RoadmapsCubit>();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (previewContext) => RoadmapPreviewPage(
          roadmap: roadmap,
          onRegenerate: () {
            Navigator.pop(previewContext);
            _generate();
          },
          onSave: () async {
            final id = await roadmapsCubit.addRoadmap(roadmap);
            generateCubit.reset();
            if (!previewContext.mounted) return;
            Navigator.pushReplacement(
              previewContext,
              MaterialPageRoute(
                builder: (context) => RoadmapDetailsPage(roadmapId: id),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = BlocConsumer<GenerateCubit, GenerateState>(
      listener: (context, state) {
        if (state is GenerateSuccess) _openPreview(state.roadmap);
      },
      builder: (context, state) {
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            PfHeader(
              logo: !_isPushed,
              title: widget.initialTopic,
              subtitle: _isPushed ? AppSettings.tr('Track Setup', 'تجهيز التراك') : '',
              showBack: _isPushed,
              onLanguageChanged: () => setState(() {}),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: PfCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: 28,
                        backgroundColor:
                            AppColors.soft(context, AppColors.primaryLight),
                        child: const Icon(Icons.auto_awesome,
                            color: AppColors.primary, size: 28),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: Text(
                        AppSettings.tr(
                            'Tell Gemini what you want to learn and it will build '
                                'a step-by-step roadmap for you.',
                            'قول لـ Gemini عايز تتعلم إيه، وهو هيعملك خريطة خطوة بخطوة.'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _topicController,
                      decoration: InputDecoration(
                        hintText: AppSettings.tr('e.g. Frontend Development', 'مثلاً: Frontend Development'),
                        filled: true,
                        fillColor: Theme.of(context).scaffoldBackgroundColor,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(AppSettings.tr('Your level', 'مستواك'),
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final level in [
                          'Beginner',
                          'Intermediate',
                          'Advanced'
                        ])
                          _chip(level, _level == level,
                              () => setState(() => _level = level)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(AppSettings.tr('AI explanation language', 'لغة الشرح'),
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        _chip('English', AppSettings.language == 'English',
                            () => _setLanguage('English')),
                        _chip('عربي (عامية)', AppSettings.language == 'Arabic',
                            () => _setLanguage('Arabic')),
                      ],
                    ),
                    const SizedBox(height: 20),
                    PfButton(
                      text: AppSettings.tr('Generate roadmap', 'اعمل الخريطة'),
                      icon: Icons.auto_awesome,
                      // Disabled during loading to prevent duplicate requests
                      onPressed: state is GenerateLoading ? null : _generate,
                    ),
                    if (state is GenerateLoading) ...[
                      const SizedBox(height: 16),
                      const Center(child: CircularProgressIndicator()),
                      const SizedBox(height: 8),
                      Center(
                        child: Text(AppSettings.tr('Gemini is building your roadmap...', 'Gemini بيعملك الخريطة...'),
                            style: const TextStyle(color: AppColors.grey)),
                      ),
                    ],
                    if (state is GenerateError) ...[
                      const SizedBox(height: 12),
                      Text(state.message,
                          style: const TextStyle(color: AppColors.red)),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );

    // In the bottom bar the page is inside MainPage; when pushed it needs
    // its own Scaffold.
    if (!_isPushed) return body;
    return Scaffold(body: SafeArea(child: body));
  }

  Widget _chip(String text, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(text),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(color: selected ? Colors.white : null),
      shape: const StadiumBorder(),
      onSelected: (_) => onTap(),
    );
  }
}
