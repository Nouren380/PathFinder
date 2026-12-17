import '../data/roadmap_model.dart';

abstract class GenerateState {}

class GenerateInitial extends GenerateState {}

class GenerateLoading extends GenerateState {}

class GenerateSuccess extends GenerateState {
  final Roadmap roadmap;
  GenerateSuccess(this.roadmap);
}

class GenerateError extends GenerateState {
  final String message;
  GenerateError(this.message);
}
