import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// Holds the dark mode switch.
// State: true = dark mode, false = light mode.
// Saved in Firestore: users/{uid}.darkMode
class ThemeCubit extends Cubit<bool> {
  ThemeCubit() : super(false);

  // Reads the saved choice of the signed-in user.
  Future<void> loadSaved() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      emit(doc.data()?['darkMode'] ?? false);
    } catch (e) {
      // Keep light mode if Firestore fails.
    }
  }

  Future<void> setDarkMode(bool isDark) async {
    emit(isDark);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .set({'darkMode': isDark}, SetOptions(merge: true));
  }
}
