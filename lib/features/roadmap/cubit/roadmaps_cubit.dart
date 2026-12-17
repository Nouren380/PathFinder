import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/app_settings.dart';
import '../data/roadmap_model.dart';
import '../data/roadmap_repository.dart';
import '../data/study_repository.dart';
import 'roadmaps_state.dart';

// Holds the list of the user's saved roadmaps and the study streak.
class RoadmapsCubit extends Cubit<RoadmapsState> {
  final RoadmapRepository repository;
  final StudyRepository studyRepository = StudyRepository();

  RoadmapsCubit(this.repository) : super(RoadmapsInitial());

  List<Roadmap> get _currentList {
    final current = state;
    return current is RoadmapsLoaded ? current.roadmaps : [];
  }

  int get _currentStreak {
    final current = state;
    return current is RoadmapsLoaded ? current.streak : 0;
  }

  // Saves the total topics done to the public leaderboard.
  Future<void> _updateLeaderboard(List<Roadmap> roadmaps) async {
    int topicsDone = 0;
    for (final roadmap in roadmaps) {
      topicsDone += roadmap.doneModules;
    }
    try {
      await studyRepository.updateLeaderboard(topicsDone);
    } catch (e) {
      // The leaderboard is extra; the app keeps working without it.
    }
  }

  String get _activeId {
    final current = state;
    return current is RoadmapsLoaded ? current.activeId : '';
  }

  // Emits the new list and keeps the streak and the active track.
  void _emitList(List<Roadmap> roadmaps, {int? streak, String? activeId}) {
    emit(RoadmapsLoaded(
      roadmaps,
      streak ?? _currentStreak,
      activeId: activeId ?? _activeId,
    ));
  }

  // Replaces one roadmap in the list after it was updated.
  List<Roadmap> _replace(Roadmap updated) {
    return _currentList.map((r) => r.id == updated.id ? updated : r).toList();
  }

  Future<void> loadRoadmaps() async {
    emit(RoadmapsLoading());
    try {
      await studyRepository.loadLanguage();
      final roadmaps = await repository.getRoadmaps();
      final streak = await repository.getStreak();
      final activeId = await repository.getActiveId();
      emit(RoadmapsLoaded(roadmaps, streak, activeId: activeId));
      _updateLeaderboard(roadmaps);
      translateRoadmaps();
    } catch (e) {
      emit(RoadmapsError('Could not load roadmaps: $e'));
    }
  }

  // Makes a roadmap the active track (shown in the "Roadmap" tab).
  Future<void> setActive(String id) async {
    _emitList(_currentList, activeId: id);
    await repository.saveActiveId(id);
  }

  // Saves a roadmap from Gemini, makes it active and returns its new id.
  Future<String> addRoadmap(Roadmap roadmap) async {
    final id = await repository.saveRoadmap(roadmap);
    final saved = Roadmap.fromMap(roadmap.toMap(), id);
    _emitList([saved, ..._currentList], activeId: id);
    await repository.saveActiveId(id);
    return id;
  }

  // Marks a module as done / not done.
  Future<void> toggleModule(
      Roadmap roadmap, int sectionIndex, int moduleIndex) async {
    final data = roadmap.toMap();
    final module = data['sections'][sectionIndex]['modules'][moduleIndex];
    module['done'] = !module['done'];
    final updated = Roadmap.fromMap(data, roadmap.id);

    try {
      await repository.updateRoadmap(updated);

      // Finishing a topic counts as a study day for the streak.
      int streak = _currentStreak;
      if (module['done'] == true) {
        streak = await repository.recordStudyDay();
      }

      final newList = _replace(updated);
      _emitList(newList, streak: streak);
      _updateLeaderboard(newList);
    } catch (e) {
      emit(RoadmapsError('Could not update roadmap: $e'));
    }
  }

  // The student passed the final exam of a phase (after all its topics).
  // This opens the next phase.
  Future<void> passPhaseExam(Roadmap roadmap, int sectionIndex,
      {int score = 0}) async {
    final data = roadmap.toMap();
    final section = data['sections'][sectionIndex];
    section['examPassed'] = true;
    section['quizScore'] = score;
    final updated = Roadmap.fromMap(data, roadmap.id);

    try {
      await repository.updateRoadmap(updated);
      final streak = await repository.recordStudyDay();
      final newList = _replace(updated);
      _emitList(newList, streak: streak);
      _updateLeaderboard(newList);
    } catch (e) {
      emit(RoadmapsError('Could not update roadmap: $e'));
    }
  }

  // The roadmaps written in another language are translated by Gemini,
  // so English mode is all English and Arabic mode is all Arabic.
  // The progress (done topics, passed exams) stays the same.
  bool _isTranslating = false;

  Future<void> translateRoadmaps() async {
    if (_isTranslating) return;
    _isTranslating = true;
    try {
      for (final roadmap in _currentList) {
        if (roadmap.language == AppSettings.language) continue;
        try {
          final translated = await repository.translateRoadmap(roadmap);
          await repository.updateRoadmap(translated);
          _emitList(_replace(translated));
        } catch (e) {
          // Keep the old text if Gemini fails; we try again next time.
        }
      }
    } finally {
      _isTranslating = false;
    }
    // The language changed again while we were translating.
    if (_currentList.any((r) => r.language != AppSettings.language)) {
      translateRoadmaps();
    }
  }

  Future<void> deleteRoadmap(String id) async {
    await repository.deleteRoadmap(id);
    _emitList(_currentList.where((r) => r.id != id).toList());
  }
}
