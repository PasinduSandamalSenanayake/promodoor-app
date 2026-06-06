import 'package:flutter/material.dart';
import 'package:promodoor/screens/welcome/guest_mode_screen.dart';
import '../../core/constants.dart';
import '../../widgets/primary_button.dart';
import '../auth/sign_in_screen.dart';
import '../auth/sign_up_screen.dart';
import '../dashboard/dashboard_screen.dart';


class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            children: [
              const Spacer(flex: 2),

              // 1. The Circular Logo
              Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: RichText(
                  text: const TextSpan(
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 1.0,
                    ),
                    children: [
                      TextSpan(
                          text: 'Pro',
                          style: TextStyle(color: AppColors.background, fontWeight: FontWeight.w500)
                      ),
                      TextSpan(
                          text: 'modoor',
                          style: TextStyle(color: Colors.white)
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 48),

              // 2. The Slogan
              RichText(
                textAlign: TextAlign.center,
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                  children: [
                    TextSpan(text: 'Focus. '),
                    TextSpan(text: 'Revise. ', style: TextStyle(color: AppColors.primary)),
                    TextSpan(text: 'Master'),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // 3. The Description
              RichText(
                textAlign: TextAlign.center,
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                    height: 1.6,
                    fontWeight: FontWeight.w300,
                  ),
                  children: [
                    TextSpan(text: 'The first productivity timer\nbuilt with scientifically\nproven '),
                    TextSpan(text: 'revision', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w400)),
                    TextSpan(text: ' phases to\nhelp you retain more'),
                  ],
                ),
              ),

              const Spacer(flex: 3),

              // 4. Action Buttons
              CustomButton(
                text: 'Sign In',
                backgroundColor: Colors.white,
                textColor: Colors.black87,
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignInScreen())),
              ),
              const SizedBox(height: 16),

              CustomButton(
                text: 'Create an Account',
                backgroundColor: AppColors.primary,
                textColor: Colors.white,
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignUpScreen())),
              ),
              const SizedBox(height: 16),

              CustomButton(
                text: 'Continue as Guest',
                isOutlined: true,
                textColor: Colors.white,
                onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const GuestModeScreen())),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}