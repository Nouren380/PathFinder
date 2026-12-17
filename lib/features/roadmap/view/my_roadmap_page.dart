import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../cubit/roadmaps_cubit.dart';
import '../cubit/roadmaps_state.dart';
import 'roadmap_details_page.dart';

// The "Roadmap" tab: all my roadmaps at the top (tap one to switch),
// and the chosen one below in the "My Roadmap" design.
class MyRoadmapPage extends StatelessWidget {
  final void Function(int index) onOpenTab;

  const MyRoadmapPage({super.key, required this.onOpenTab});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RoadmapsCubit, RoadmapsState>(
      builder: (context, state) {
        if (state is RoadmapsError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(state.message,
                  style: const TextStyle(color: AppColors.red)),
            ),
          );
        }
        if (state is! RoadmapsLoaded) {
          return const Center(child: CircularProgressIndicator());
        }
        final roadmap = state.active;
        if (roadmap != null) {
          return RoadmapTemplate(
            roadmap: roadmap,
            topWidget: _myRoadmaps(context, state),
          );
        }

        // No roadmap yet
        return ListView(
          children: [
            PfHeader(title: AppSettings.tr('My Roadmap', 'خريطتي')),
            Padding(
              padding: const EdgeInsets.all(16),
              child: PfCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(Icons.route_outlined,
                        size: 48, color: AppColors.primary),
                    const SizedBox(height: 12),
                    Text(AppSettings.tr('No roadmaps yet', 'لسه معندكش خرايط'),
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text(
                      AppSettings.tr(
                          'Pick a track, or ask the AI Advisor about any field, and Gemini will build your roadmap.',
                          'اختار تراك، أو اسأل المساعد عن أي مجال، و Gemini هيعملك الخريطة.'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.grey),
                    ),
                    const SizedBox(height: 16),
                    PfButton(
                      text: AppSettings.tr('Choose a track', 'اختار تراك'),
                      arrow: true,
                      onPressed: () => onOpenTab(1),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // The list of my roadmaps as chips, with their progress.
  Widget _myRoadmaps(BuildContext context, RoadmapsLoaded state) {
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        children: [
          for (final roadmap in state.roadmaps)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text('${roadmap.title} • ${roadmap.percent}%'),
                selected: roadmap.id == state.active?.id,
                showCheckmark: false,
                selectedColor: AppColors.primary,
                labelStyle: TextStyle(
                    color:
                        roadmap.id == state.active?.id ? Colors.white : null),
                shape: const StadiumBorder(),
                onSelected: (_) =>
                    context.read<RoadmapsCubit>().setActive(roadmap.id),
              ),
            ),
          ActionChip(
            avatar: const Icon(Icons.add, size: 18),
            label: Text(AppSettings.tr('New', 'جديدة')),
            shape: const StadiumBorder(),
            onPressed: () => onOpenTab(3),
          ),
        ],
      ),
    );
  }
}
