import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/tracks.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../cubit/roadmaps_cubit.dart';
import '../cubit/roadmaps_state.dart';
import 'ai_advisor_page.dart';
import 'skill_matcher_page.dart';

// Home — Software Engineering Paths.
// The 9 tracks are fixed (from the design). Opening a track that the
// student has not started yet asks Gemini to build its roadmap.
class TracksPage extends StatefulWidget {
  final void Function(int index) onOpenTab;

  const TracksPage({super.key, required this.onOpenTab});

  @override
  State<TracksPage> createState() => _TracksPageState();
}

class _TracksPageState extends State<TracksPage> {
  String _filter = 'all'; // 'all', 'web' or 'cloud'

  void _openTrack(SoftwareTrack track, RoadmapsLoaded? state) {
    final saved = state?.roadmapOfTrack(track.name);
    if (saved != null) {
      // Already started: show its roadmap in the "Roadmap" tab.
      context.read<RoadmapsCubit>().setActive(saved.id);
      widget.onOpenTab(2);
      return;
    }
    // New track: Track Setup, then Gemini generates the roadmap.
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AiAdvisorPage(initialTopic: track.name),
      ),
    );
  }

  void _openMatcher() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SkillMatcherPage(
          onPick: (trackName) {
            final track =
                softwareTracks.firstWhere((t) => t.name == trackName);
            final state = context.read<RoadmapsCubit>().state;
            _openTrack(track, state is RoadmapsLoaded ? state : null);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tracks = softwareTracks
        .where((t) => _filter == 'all' || t.group == _filter)
        .toList();

    return BlocBuilder<RoadmapsCubit, RoadmapsState>(
      builder: (context, state) {
        final loaded = state is RoadmapsLoaded ? state : null;
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            PfHeader(title: AppSettings.tr('Software Engineering Paths', 'تراكات البرمجة')),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _matcherCard(),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(AppSettings.tr('Software Engineering Paths', 'تراكات البرمجة'),
                            style: const TextStyle(
                                fontSize: 19, fontWeight: FontWeight.bold)),
                      ),
                      PfPill(text: '${softwareTracks.length} ${AppSettings.tr('Tracks', 'تراكات')}'),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                      AppSettings.tr('Select any track to see its roadmap and time',
                          'اختار أي تراك عشان تشوف الخريطة والوقت بتاعه'),
                      style: const TextStyle(color: AppColors.grey)),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _filterChip('all', AppSettings.tr('All Tracks', 'الكل')),
                        const SizedBox(width: 8),
                        _filterChip('web', AppSettings.tr('Web & Apps', 'ويب وأبلكيشنز')),
                        const SizedBox(width: 8),
                        _filterChip('cloud', AppSettings.tr('Cloud & Data', 'كلاود وداتا')),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final track in tracks)
                    _TrackCard(
                      number: softwareTracks.indexOf(track) + 1,
                      track: track,
                      state: loaded,
                      onTap: () => _openTrack(track, loaded),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _filterChip(String value, String label) {
    final selected = _filter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(color: selected ? Colors.white : null),
      shape: const StadiumBorder(),
      onSelected: (_) => setState(() => _filter = value),
    );
  }

  Widget _matcherCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF5B3DF5), Color(0xFF7C3AED)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PfPill(
            text: AppSettings.tr('AI SKILL MATCHER', 'اختار التراك بالـ AI'),
            icon: Icons.auto_awesome,
            textColor: Colors.white,
            background: Color(0x33FFFFFF),
          ),
          const SizedBox(height: 10),
          Text(AppSettings.tr('Find Your Ideal Software Track', 'اعرف أنسب تراك ليك'),
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(
              AppSettings.tr('Answer 3 fun questions and Gemini will pick the best track for you.',
                  'جاوب على 3 أسئلة و Gemini هيختارلك أحسن تراك.'),
              style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
            ),
            onPressed: _openMatcher,
            child: Text(AppSettings.tr('Start Matcher →', 'ابدأ ←')),
          ),
        ],
      ),
    );
  }
}

class _TrackCard extends StatelessWidget {
  final int number;
  final SoftwareTrack track;
  final RoadmapsLoaded? state;
  final VoidCallback onTap;

  const _TrackCard({
    required this.number,
    required this.track,
    required this.state,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final saved = state?.roadmapOfTrack(track.name);
    final isActive = saved != null && state?.active?.id == saved.id;

    return PfCard(
      onTap: onTap,
      borderColor: isActive ? AppColors.primary : null,
      borderWidth: isActive ? 1.5 : 1,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: track.color,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(track.icon, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text('$number. ${track.name}',
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.bold)),
                        ),
                        if (isActive)
                          PfPill(
                              text: AppSettings.tr('Active Track', 'التراك الحالي'),
                              textColor: Colors.white,
                              background: AppColors.primary)
                        else if (saved != null)
                          PfPill(
                              text: AppSettings.tr('Started', 'بدأته'),
                              textColor: AppColors.green,
                              background: AppColors.soft(
                                  context, AppColors.greenLight))
                        else
                          PfPill(
                              text: AppSettings.tr('Available', 'متاح'),
                              textColor: AppColors.grey,
                              background: AppColors.card(context),
                              borderColor: AppColors.line(context)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(track.skills,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.grey)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.schedule, size: 16, color: track.color),
                        const SizedBox(width: 4),
                        Text(track.duration,
                            style: TextStyle(
                                color: track.color, fontFamily: monoFont)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (saved != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: saved.progress,
                      minHeight: 6,
                      color: AppColors.primary,
                      backgroundColor: AppColors.line(context),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text('${saved.percent}% ${AppSettings.tr('Done', 'خلص')}',
                    style: const TextStyle(
                        color: AppColors.primary, fontWeight: FontWeight.w600)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
