// lib/pages/home_page.dart

import 'package:flutter/material.dart';
import 'package:room/constants/app_colors.dart';
import 'package:room/pages/login_page.dart' show LoginPage;
import 'package:room/widgets/custom_button.dart';
import 'package:room/pages/register_page.dart';

class HomePage extends StatelessWidget {
  static const String routeName = '/home_page';

  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final theme = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.primary.withOpacity(0.06),
              theme.scaffoldBackgroundColor,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: size.width * 0.08,
                vertical: size.height * 0.03,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Logo / app mark
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary.withOpacity(0.12),
                    ),
                    child: Icon(
                      Icons.meeting_room_outlined,
                      color: AppColors.primary,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Title
                  Text(
                    'Welcome to Roomy',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Subtitle
                  Text(
                    'Create rooms, bring your people together,\n'
                    'and stay connected in one simple place.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.textTheme.bodyMedium?.color?.withOpacity(0.75),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Illustration
                  SizedBox(
                    height: size.height * 0.3,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: Image.asset(
                        'assets/images/HomePageImg.png',
                        height: size.height * 0.28,
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Quick value props
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _FeatureChip(
                        icon: Icons.flash_on_outlined,
                        label: 'Instant rooms',
                      ),
                      const SizedBox(width: 8),
                      _FeatureChip(
                        icon: Icons.lock_outline,
                        label: 'Private or public',
                      ),
                      const SizedBox(width: 8),
                      _FeatureChip(
                        icon: Icons.shield_outlined,
                        label: 'Safe by design',
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),

                  // Primary CTA: login
                  SizedBox(
                    width: double.infinity,
                    child: CustomButton(
                      label: 'Log in',
                      onPressed: () =>
                          Navigator.pushNamed(context, LoginPage.routeName),
                      backgroundColor: AppColors.primary,
                      textColor: AppColors.onPrimary,
                      borderRadius: 32,
                      padding: EdgeInsets.symmetric(
                        vertical: size.height * 0.018,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Secondary CTA: register
                  SizedBox(
                    width: double.infinity,
                    child: CustomButton(
                      label: 'Create an account',
                      onPressed: () =>
                          Navigator.pushNamed(context, RegisterPage.routeName),
                      backgroundColor: theme.colorScheme.surface,
                      textColor: theme.colorScheme.primary,
                      borderRadius: 32,
                      padding: EdgeInsets.symmetric(
                        vertical: size.height * 0.018,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Small helper text
                  Text(
                    'By continuing, you agree to our terms and privacy policy.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeatureChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withOpacity(0.9),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withOpacity(0.6),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
