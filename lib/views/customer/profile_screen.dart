import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_constants.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/views/partner/worker_registration_screen.dart';
import 'package:workdo/widgets/status_badge.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _showHelpSupportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.headset_mic_rounded, color: AppColors.warmTerracotta),
              SizedBox(width: 8),
              Text('WorkDo Gwalior Support'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Our dedicated support team in Gwalior is available 24/7 to help you.'),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(Icons.phone_rounded, size: 18, color: AppColors.warmTerracotta),
                  const SizedBox(width: 8),
                  Text(AppConstants.supportHelpline, style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 8),
              const Row(
                children: [
                  Icon(Icons.email_rounded, size: 18, color: AppColors.warmTerracotta),
                  SizedBox(width: 8),
                  Text(AppConstants.supportEmail, style: TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? AppColors.warmCream : AppColors.darkCharcoal;
    final cardBg = isDark ? AppColors.darkCharcoal : Colors.white;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User Info Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight,
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppColors.warmTerracotta,
                    child: const Text(
                      'AS',
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Aditya Sharma',
                          style: TextStyle(
                            color: fg,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Roboto',
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          '+91 98260 55443 • Gwalior',
                          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                        ),
                        const SizedBox(height: 6),
                        const WorkDoSafeBadge(size: 11),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Mode Switcher Card: Switch to Partner/Worker Dashboard
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.lightTerracotta,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.warmTerracotta.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.warmTerracotta,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.handyman_rounded, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Switch to Partner Mode',
                          style: TextStyle(
                            color: AppColors.darkCharcoal,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Roboto',
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Manage incoming job orders & earnings',
                          style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      AppState.setRole(AppRole.partner);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.darkCharcoal,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                    child: const Text('Switch', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            Text(
              'PREFERENCES & SETTINGS',
              style: TextStyle(
                color: isDark ? AppColors.textMuted : AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                fontFamily: 'Roboto',
              ),
            ),
            const SizedBox(height: 10),

            // Settings Tiles
            Material(
              color: cardBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight,
                ),
              ),
              child: Column(
                children: [
                  // Real-time Dark Mode Toggle
                  ValueListenableBuilder<bool>(
                    valueListenable: AppState.isDarkModeNotifier,
                    builder: (context, isDarkMode, _) {
                      return SwitchListTile(
                        value: isDarkMode,
                        activeThumbColor: AppColors.warmTerracotta,
                        onChanged: (val) => AppState.toggleTheme(),
                        title: Text('Dark Charcoal Theme', style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w600)),
                        subtitle: const Text('Toggle warm dark / cream light theme', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                        secondary: Icon(isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded, color: AppColors.warmTerracotta),
                      );
                    },
                  ),
                  Divider(height: 1, color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight),

                  // Partner Registration Form
                  ListTile(
                    leading: const Icon(Icons.person_add_alt_1_rounded, color: AppColors.warmTerracotta),
                    title: Text('Register as WorkDo Partner', style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Join Gwalior network of verified service professionals', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const WorkerRegistrationScreen()),
                      );
                    },
                  ),
                  Divider(height: 1, color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight),

                  // Help & Support
                  ListTile(
                    leading: const Icon(Icons.help_outline_rounded, color: AppColors.warmTerracotta),
                    title: Text('Help & Customer Support', style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: const Text('24x7 Gwalior helpline and dispute resolution', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                    onTap: () => _showHelpSupportDialog(context),
                  ),
                  Divider(height: 1, color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight),

                  // App Version
                  ListTile(
                    leading: const Icon(Icons.info_outline_rounded, color: AppColors.warmTerracotta),
                    title: Text('About WorkDo Gwalior', style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: const Text('v1.0.0+1 • Hyperlocal Gwalior Edition', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
