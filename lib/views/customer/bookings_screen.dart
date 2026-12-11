import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/models/booking_model.dart';
import 'package:workdo/services/booking_service.dart';
import 'package:workdo/views/customer/live_tracking_screen.dart';
import 'package:workdo/widgets/custom_button.dart';
import 'package:workdo/widgets/status_badge.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final BookingService _bookingService = BookingService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _navigateToTracking(BookingModel booking) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LiveTrackingScreen(booking: booking),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? AppColors.warmCream : AppColors.darkCharcoal;
    final cardBg = isDark ? AppColors.darkCharcoal : Colors.white;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.warmTerracotta,
          unselectedLabelColor: isDark ? AppColors.textMuted : AppColors.textMuted,
          indicatorColor: AppColors.warmTerracotta,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontFamily: 'Roboto'),
          tabs: const [
            Tab(text: 'Upcoming'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: _bookingService,
        builder: (context, _) {
          final upcomingList = _bookingService.upcomingBookings;
          final completedList = _bookingService.completedBookings;

          return TabBarView(
            controller: _tabController,
            children: [
              // 1. Upcoming Bookings Tab
              upcomingList.isEmpty
                  ? _buildEmptyState(
                      icon: Icons.calendar_today_rounded,
                      title: 'No Active Bookings',
                      subtitle: 'Book an expert electrician, cleaner, or technician in Gwalior today!',
                      fg: fg,
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: upcomingList.length,
                      itemBuilder: (context, index) {
                        final booking = upcomingList[index];
                        return _buildBookingCard(booking, isUpcoming: true, isDark: isDark, cardBg: cardBg, fg: fg);
                      },
                    ),

              // 2. History Bookings Tab
              completedList.isEmpty
                  ? _buildEmptyState(
                      icon: Icons.history_rounded,
                      title: 'No Completed Bookings Yet',
                      subtitle: 'Your past service records in Gwalior will appear here.',
                      fg: fg,
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: completedList.length,
                      itemBuilder: (context, index) {
                        final booking = completedList[index];
                        return _buildBookingCard(booking, isUpcoming: false, isDark: isDark, cardBg: cardBg, fg: fg);
                      },
                    ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color fg,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.warmTerracotta.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 48, color: AppColors.warmTerracotta),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                color: fg,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                fontFamily: 'Roboto',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingCard(
    BookingModel booking, {
    required bool isUpcoming,
    required bool isDark,
    required Color cardBg,
    required Color fg,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                booking.id,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              StatusBadge.fromBookingStatus(booking.status),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            booking.serviceTitle,
            style: TextStyle(
              color: fg,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              fontFamily: 'Roboto',
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.schedule_rounded, size: 15, color: AppColors.warmTerracotta),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  booking.dateTimeSlot,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.location_on_rounded, size: 15, color: AppColors.warmTerracotta),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  booking.userAddress,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight),
          const SizedBox(height: 8),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total Amount', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                  Text(
                    '₹${booking.price}',
                    style: TextStyle(
                      color: fg,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              if (isUpcoming) ...[
                CustomButton(
                  text: 'Track Expert Live',
                  icon: Icons.navigation_rounded,
                  height: 42,
                  borderRadius: 12,
                  isFullWidth: false,
                  onPressed: () => _navigateToTracking(booking),
                ),
              ] else ...[
                OutlinedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Rating dialog for ${booking.serviceTitle}'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: fg,
                    side: BorderSide(
                      color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Rate Service'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
