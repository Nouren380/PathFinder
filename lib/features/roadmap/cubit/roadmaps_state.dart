import '../data/roadmap_model.dart';

abstract class RoadmapsState {}

class RoadmapsInitial extends RoadmapsState {}

class RoadmapsLoading extends RoadmapsState {}

class RoadmapsLoaded extends RoadmapsState {
  final List<Roadmap> roadmaps;
  final int streak; // days in a row the user studied
  final String activeId; // the roadmap shown in the "Roadmap" tab

  RoadmapsLoaded(this.roadmaps, this.streak, {this.activeId = ''});

  // The active track (the chosen one, or the newest one).
  Roadmap? get active {
    if (roadmaps.isEmpty) return null;
    for (final roadmap in roadmaps) {
      if (roadmap.id == activeId) return roadmap;
    }
    return roadmaps.first;
  }

  // The saved roadmap of a track (null if the user has not started it).
  Roadmap? roadmapOfTrack(String track) {
    for (final roadmap in roadmaps) {
      if (roadmap.track == track) return roadmap;
    }
    return null;
  }
}

class RoadmapsError extends RoadmapsState {
  final String message;
  RoadmapsError(this.message);
}
