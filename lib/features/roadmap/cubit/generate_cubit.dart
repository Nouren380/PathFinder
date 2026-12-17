import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/roadmap_repository.dart';
import 'generate_state.dart';

// Asks Gemini for a new roadmap (used by the AI Advisor page).
class GenerateCubit extends Cubit<GenerateState> {
  final RoadmapRepository repository;

  GenerateCubit(this.repository) : super(GenerateInitial());

  Future<void> generate(String topic, String level) async {
    if (topic.trim().isEmpty) {
      emit(GenerateError('Write what you want to learn first.'));
      return;
    }
    emit(GenerateLoading());
    try {
      final roadmap = await repository.generateRoadmap(topic.trim(), level);
      // Remember which track this roadmap is for (e.g. "Backend Development").
      emit(GenerateSuccess(roadmap.withTrack(topic.trim())));
    } catch (e) {
      emit(GenerateError(e.toString().replaceFirst('Exception: ', '')));
    }
  }

  void reset() => emit(GenerateInitial());
}
