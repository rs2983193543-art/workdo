import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/services/workdo_sync_service.dart';

class RoleSwitcherBar extends StatelessWidget {
  const RoleSwitcherBar({super.key});

  @override
  Widget build(BuildContext context) {
    final syncService = WorkDoSyncService();

    return ListenableBuilder(
      listenable: Listenable.merge([AppState.currentRoleNotifier, AppState.currentLanguageNotifier, syncService]),
      builder: (context, _) {
        final currentRole = AppState.currentRoleNotifier.value;
        final currentLang = AppState.currentLanguageNotifier.value;
        final hasIncomingJob = syncService.activeInstantJob != null;
        final pendingKycCount = syncService.kycApplications.where((k) => k.status.name == 'pending').length;

        return Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.deepEspresso.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 1. Role: Customer
                  _buildRolePill(
                    label: 'Customer',
                    icon: Icons.person_rounded,
                    isSelected: currentRole == AppRole.customer,
                    accentColor: AppColors.burntTerracotta,
                    onTap: () => AppState.setRole(AppRole.customer),
                  ),
                  const SizedBox(width: 4),

                  // 2. Role: Worker Partner
                  _buildRolePill(
                    label: 'Partner',
                    icon: Icons.handyman_rounded,
                    isSelected: currentRole == AppRole.partner,
                    accentColor: AppColors.warmOchre,
                    badgeCount: hasIncomingJob ? 1 : null,
                    onTap: () => AppState.setRole(AppRole.partner),
                  ),
                  const SizedBox(width: 4),

                  // 3. Role: Admin HQ
                  _buildRolePill(
                    label: 'HQ Admin',
                    icon: Icons.admin_panel_settings_rounded,
                    isSelected: currentRole == AppRole.admin,
                    accentColor: AppColors.statusOnlineSuccess,
                    badgeCount: pendingKycCount > 0 ? pendingKycCount : null,
                    onTap: () => AppState.setRole(AppRole.admin),
                  ),

                  const SizedBox(width: 6),
                  Container(width: 1, height: 16, color: Colors.white24),
                  const SizedBox(width: 6),

                  // 4. Language Toggle (EN / Hinglish)
                  InkWell(
                    onTap: () => AppState.toggleLanguage(),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.translate_rounded, size: 12, color: Colors.white70),
                          const SizedBox(width: 4),
                          Text(
                            currentLang == AppLanguage.hinglish ? 'Hinglish' : 'EN',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRolePill({
    required String label,
    required IconData icon,
    required bool isSelected,
    required Color accentColor,
    int? badgeCount,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? accentColor : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? Colors.white : Colors.white70,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
            if (badgeCount != null && badgeCount > 0) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: const BoxDecoration(
                  color: AppColors.statusErrorCancel,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
