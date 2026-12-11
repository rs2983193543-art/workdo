import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/models/booking_model.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.icon,
  });

  factory StatusBadge.fromBookingStatus(BookingStatus status) {
    switch (status) {
      case BookingStatus.upcoming:
        return const StatusBadge(
          label: 'Upcoming',
          backgroundColor: AppColors.infoLight,
          textColor: AppColors.info,
          icon: Icons.schedule_rounded,
        );
      case BookingStatus.inProgress:
        return const StatusBadge(
          label: 'In Progress',
          backgroundColor: AppColors.warningLight,
          textColor: AppColors.warning,
          icon: Icons.electric_bolt_rounded,
        );
      case BookingStatus.completed:
        return const StatusBadge(
          label: 'Completed',
          backgroundColor: AppColors.successLight,
          textColor: AppColors.success,
          icon: Icons.check_circle_rounded,
        );
      case BookingStatus.cancelled:
        return const StatusBadge(
          label: 'Cancelled',
          backgroundColor: Color(0xFFFEE2E2),
          textColor: AppColors.error,
          icon: Icons.cancel_rounded,
        );
    }
  }

  factory StatusBadge.online({required bool isOnline}) {
    if (isOnline) {
      return const StatusBadge(
        label: 'Online & Ready',
        backgroundColor: AppColors.successLight,
        textColor: AppColors.success,
        icon: Icons.fiber_manual_record_rounded,
      );
    } else {
      return const StatusBadge(
        label: 'Offline',
        backgroundColor: Color(0xFFF3F4F6),
        textColor: Color(0xFF6B7280),
        icon: Icons.fiber_manual_record_outlined,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              fontFamily: 'Roboto',
            ),
          ),
        ],
      ),
    );
  }
}

class WorkDoSafeBadge extends StatelessWidget {
  final double size;

  const WorkDoSafeBadge({super.key, this.size = 14});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.successLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_user_rounded, size: size, color: AppColors.success),
          const SizedBox(width: 4),
          Text(
            'WorkDo Safe™',
            style: TextStyle(
              color: AppColors.success,
              fontSize: size * 0.85,
              fontWeight: FontWeight.w800,
              fontFamily: 'Roboto',
            ),
          ),
        ],
      ),
    );
  }
}
