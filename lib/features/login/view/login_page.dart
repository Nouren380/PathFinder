import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/app_settings.dart';
import '../cubit/login_cubit.dart';
import '../cubit/login_state.dart';
import '../data/auth_repository.dart';
import 'auth_widgets.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => LoginCubit(AuthRepository()),
      child: const LoginForm(),
    );
  }
}

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<LoginCubit, LoginState>(
          listener: (context, state) {
            if (state is LoginSuccess) {
              Navigator.pushReplacementNamed(context, '/home');
            }
            if (state is LoginResetSent) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(AppSettings.tr('Reset link sent to your email.', 'بعتنالك لينك على الإيميل تغيّر بيه الباسورد.'))),
              );
            }
            if (state is LoginError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.message)),
              );
            }
          },
          builder: (context, state) {
            return AuthCard(
              title: AppSettings.tr('Welcome Back', 'أهلاً بيك تاني'),
              subtitle: AppSettings.tr('Continue your personalized learning roadmap.',
                  'كمّل خريطة التعلّم بتاعتك.'),
              children: [
                AuthField(
                  label: AppSettings.tr('Email', 'الإيميل'),
                  controller: _emailController,
                  hint: 'you@university.edu',
                ),
                AuthField(
                  label: AppSettings.tr('Password', 'الباسورد'),
                  controller: _passwordController,
                  hint: AppSettings.tr('Enter your password', 'اكتب الباسورد'),
                  isPassword: true,
                  labelAction: TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () => context
                        .read<LoginCubit>()
                        .resetPassword(_emailController.text),
                    child: Text(AppSettings.tr('Forgot password?', 'نسيت الباسورد؟')),
                  ),
                ),
                const SizedBox(height: 6),
                AuthButton(
                  text: AppSettings.tr('Sign In', 'تسجيل الدخول'),
                  isLoading: state is LoginLoading,
                  onPressed: () => context.read<LoginCubit>().login(
                        _emailController.text,
                        _passwordController.text,
                      ),
                ),
                AuthSwitchLine(
                  question: AppSettings.tr("Don't have an account?", 'معندكش حساب؟'),
                  action: AppSettings.tr('Sign Up', 'اعمل حساب'),
                  onTap: () => Navigator.pushNamed(context, '/signup'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
