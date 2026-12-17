import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/app_settings.dart';
import '../cubit/login_cubit.dart';
import '../cubit/login_state.dart';
import '../data/auth_repository.dart';
import 'auth_widgets.dart';

class SignupPage extends StatelessWidget {
  const SignupPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => LoginCubit(AuthRepository()),
      child: const SignupForm(),
    );
  }
}

class SignupForm extends StatefulWidget {
  const SignupForm({super.key});

  @override
  State<SignupForm> createState() => _SignupFormState();
}

class _SignupFormState extends State<SignupForm> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _goalController = TextEditingController();
  String _level = 'Beginner';

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _goalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<LoginCubit, LoginState>(
          listener: (context, state) {
            if (state is LoginSuccess) {
              Navigator.pushNamedAndRemoveUntil(context, '/home', (r) => false);
            }
            if (state is LoginError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.message)),
              );
            }
          },
          builder: (context, state) {
            return AuthCard(
              title: AppSettings.tr('Create Account', 'اعمل حساب جديد'),
              subtitle: AppSettings.tr('Start learning with your Gemini AI mentor.',
                  'ابدأ اتعلّم مع المدرس بتاعك Gemini AI.'),
              children: [
                AuthField(
                  label: AppSettings.tr('Full Name', 'اسمك'),
                  controller: _nameController,
                  hint: AppSettings.tr('Your name', 'اكتب اسمك'),
                ),
                AuthField(
                  label: AppSettings.tr('Email', 'الإيميل'),
                  controller: _emailController,
                  hint: 'you@university.edu',
                ),
                AuthField(
                  label: AppSettings.tr('Password', 'الباسورد'),
                  controller: _passwordController,
                  hint: AppSettings.tr('Create a strong password', 'اختار باسورد قوي'),
                  isPassword: true,
                ),
                AuthField(
                  label: AppSettings.tr('Job or goal', 'شغلك أو هدفك'),
                  controller: _goalController,
                  hint: AppSettings.tr('e.g. Student, Data Analyst', 'مثلاً: طالب، Data Analyst'),
                ),
                Text(AppSettings.tr('Experience level', 'مستواك'),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final level in ['Beginner', 'Intermediate', 'Advanced'])
                      ChoiceChip(
                        label: Text(level),
                        selected: _level == level,
                        onSelected: (_) => setState(() => _level = level),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                AuthButton(
                  text: AppSettings.tr('Create Account', 'اعمل الحساب'),
                  isLoading: state is LoginLoading,
                  onPressed: () => context.read<LoginCubit>().signUp(
                        name: _nameController.text,
                        email: _emailController.text,
                        password: _passwordController.text,
                        goal: _goalController.text,
                        level: _level,
                      ),
                ),
                AuthSwitchLine(
                  question: AppSettings.tr('Already have an account?', 'عندك حساب؟'),
                  action: AppSettings.tr('Sign In', 'سجّل دخول'),
                  onTap: () => Navigator.pop(context),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
