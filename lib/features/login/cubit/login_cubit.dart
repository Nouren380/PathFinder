import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../data/auth_repository.dart';
import 'login_state.dart';

class LoginCubit extends Cubit<LoginState> {
  final AuthRepository repository;

  LoginCubit(this.repository) : super(LoginInitial());

  Future<void> login(String email, String password) async {
    if (email.trim().isEmpty || password.isEmpty) {
      emit(LoginError('Please enter your email and password.'));
      return;
    }
    emit(LoginLoading());
    try {
      await repository.login(email.trim(), password);
      emit(LoginSuccess());
    } on FirebaseAuthException catch (e) {
      emit(LoginError(e.message ?? 'Login failed.'));
    } catch (e) {
      emit(LoginError('Login failed: $e'));
    }
  }

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    required String goal,
    required String level,
  }) async {
    if (name.trim().isEmpty || email.trim().isEmpty || password.isEmpty) {
      emit(LoginError('Please fill in your name, email and password.'));
      return;
    }
    emit(LoginLoading());
    try {
      await repository.signUp(
        name: name.trim(),
        email: email.trim(),
        password: password,
        goal: goal.trim(),
        level: level,
      );
      emit(LoginSuccess());
    } on FirebaseAuthException catch (e) {
      emit(LoginError(e.message ?? 'Sign up failed.'));
    } catch (e) {
      emit(LoginError('Sign up failed: $e'));
    }
  }

  Future<void> resetPassword(String email) async {
    if (email.trim().isEmpty) {
      emit(LoginError('Write your email first.'));
      return;
    }
    try {
      await repository.resetPassword(email.trim());
      emit(LoginResetSent());
    } catch (e) {
      emit(LoginError('Could not send reset email: $e'));
    }
  }
}
