import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_constants.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/models/service_model.dart';
import 'package:workdo/services/booking_service.dart';
import 'package:workdo/widgets/custom_button.dart';
import 'package:workdo/widgets/status_badge.dart';

class ServiceDetailsScreen extends StatefulWidget {
  final ServiceModel service;

  const ServiceDetailsScreen({super.key, required this.service});

  @override
  State<ServiceDetailsScreen> createState() => _ServiceDetailsScreenState();
}

class _ServiceDetailsScreenState extends State<ServiceDetailsScreen> {
  String _selectedSlot = 'Morning (9:00 AM - 12:00 PM)';
  String? _appliedCouponCode = 'WORKDO20';
  late TextEditingController _addressController;

  final List<String> _slots = [
    'Morning (9:00 AM - 12:00 PM)',
    'Afternoon (12:00 PM - 4:00 PM)',
    'Evening (4:00 PM - 8:00 PM)',
  ];

  @override
  void initState() {
    super.initState();
    _addressController = TextEditingController(
      text: AppState.currentLocationNotifier.value,
    );
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  int get _basePrice => widget.service.startingPrice;

  int get _discountAmount {
    if (_appliedCouponCode == 'WORKDO20') {
      final discount = (_basePrice * 0.20).round();
      return discount > 150 ? 150 : discount;
    } else if (_appliedCouponCode == 'FIRST50') {
      return 50;
    } else if (_appliedCouponCode == 'GWALIOR15') {
      final discount = (_basePrice * 0.15).round();
      return discount > 100 ? 100 : discount;
    }
    return 0;
  }

  int get _taxAmount => (((_basePrice - _discountAmount) * 0.18)).round();
  int get _finalTotal => (_basePrice - _discountAmount) + _taxAmount;

  void _applyCoupon(String code) {
    setState(() {
      _appliedCouponCode = code;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Coupon "$code" applied successfully!'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showCheckoutSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkCharcoal : Colors.white;
    final fg = isDark ? AppColors.warmCream : AppColors.darkCharcoal;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white24 : Colors.black12,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Booking Summary',
                        style: TextStyle(
                          color: fg,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Roboto',
                        ),
                      ),
                      const WorkDoSafeBadge(),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Service Overview Pill
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF262320) : AppColors.warmCream,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: widget.service.iconBgColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(widget.service.icon, color: widget.service.iconBgColor, size: 24),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.service.title,
                                style: TextStyle(
                                  color: fg,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'Roboto',
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _selectedSlot,
                                style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '₹$_basePrice',
                          style: TextStyle(
                            color: fg,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),
                  Text(
                    'BILL BREAKDOWN',
                    style: TextStyle(
                      color: isDark ? AppColors.textMuted : AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      fontFamily: 'Roboto',
                    ),
                  ),
                  const SizedBox(height: 8),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Item Total', style: TextStyle(color: fg, fontSize: 13)),
                      Text('₹$_basePrice', style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  if (_discountAmount > 0) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Promo Discount ($_appliedCouponCode)', style: const TextStyle(color: AppColors.success, fontSize: 13)),
                        Text('-₹$_discountAmount', style: const TextStyle(color: AppColors.success, fontSize: 13, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Taxes & Convenience Fee (18%)', style: TextStyle(color: fg, fontSize: 13)),
                      Text('₹$_taxAmount', style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total Payable', style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w700)),
                      Text('₹$_finalTotal', style: const TextStyle(color: AppColors.warmTerracotta, fontSize: 18, fontWeight: FontWeight.w800)),
                    ],
                  ),

                  const SizedBox(height: 20),
                  CustomButton(
                    text: 'Confirm & Book Now • ₹$_finalTotal',
                    onPressed: () {
                      Navigator.pop(context); // close sheet
                      _completeBooking();
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _completeBooking() {
    final address = _addressController.text.trim().isEmpty
        ? AppState.currentLocationNotifier.value
        : _addressController.text.trim();

    BookingService().addBooking(
      serviceTitle: widget.service.title,
      category: widget.service.category,
      dateTimeSlot: _selectedSlot,
      userAddress: address,
      price: _finalTotal,
      originalPrice: _basePrice,
      discount: _discountAmount,
      workerName: 'Suresh Verma (WorkDo Safe)',
      workerPhone: '+91 98260 12345',
    );

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? AppColors.darkCharcoal : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppColors.successLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 48),
              ),
              const SizedBox(height: 16),
              Text(
                'Booking Confirmed!',
                style: TextStyle(
                  color: isDark ? AppColors.warmCream : AppColors.darkCharcoal,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'Roboto',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your service expert has been assigned and is preparing to head towards "$address".',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 20),
              CustomButton(
                text: 'View in My Bookings',
                onPressed: () {
                  Navigator.pop(context); // close dialog
                  Navigator.pop(context); // return to home/bookings
                },
              ),
            ],
          ),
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
        title: Text(widget.service.title),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(child: WorkDoSafeBadge()),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardBg,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '₹$_finalTotal',
                    style: TextStyle(
                      color: fg,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'Roboto',
                    ),
                  ),
                  if (_discountAmount > 0)
                    Text(
                      'Saved ₹$_discountAmount with $_appliedCouponCode',
                      style: const TextStyle(
                        color: AppColors.success,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 20),
              Expanded(
                child: CustomButton(
                  text: 'Select Slot & Book',
                  onPressed: _showCheckoutSheet,
                ),
              ),
            ],
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Service Hero Card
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
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: widget.service.iconBgColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(widget.service.icon, color: widget.service.iconBgColor, size: 32),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.service.title,
                          style: TextStyle(
                            color: fg,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Roboto',
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 18),
                            const SizedBox(width: 4),
                            Text(
                              '${widget.service.rating}',
                              style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '(${widget.service.reviewsCount} reviews)',
                              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '• ${widget.service.duration}',
                              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),
            Text(
              'DESCRIPTION',
              style: TextStyle(
                color: isDark ? AppColors.textMuted : AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                fontFamily: 'Roboto',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.service.description,
              style: TextStyle(
                color: fg.withValues(alpha: 0.85),
                fontSize: 14,
                height: 1.5,
                fontFamily: 'Roboto',
              ),
            ),

            const SizedBox(height: 22),
            Text(
              "WHAT'S INCLUDED",
              style: TextStyle(
                color: isDark ? AppColors.textMuted : AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                fontFamily: 'Roboto',
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight,
                ),
              ),
              child: Column(
                children: widget.service.inclusions.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item,
                            style: TextStyle(
                              color: fg,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 22),
            Text(
              'APPLY PROMO CODE',
              style: TextStyle(
                color: isDark ? AppColors.textMuted : AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                fontFamily: 'Roboto',
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: AppConstants.promoCoupons.entries.map((entry) {
                  final code = entry.key;
                  final info = entry.value;
                  final isApplied = _appliedCouponCode == code;

                  return GestureDetector(
                    onTap: () => _applyCoupon(code),
                    child: Container(
                      margin: const EdgeInsets.only(right: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: isApplied ? AppColors.lightTerracotta : cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isApplied ? AppColors.warmTerracotta : (isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight),
                          width: isApplied ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                code,
                                style: TextStyle(
                                  color: isApplied ? AppColors.warmTerracotta : fg,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 6),
                              if (isApplied)
                                const Icon(Icons.check_circle_rounded, color: AppColors.warmTerracotta, size: 16),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            info['description'] as String,
                            style: TextStyle(
                              color: isApplied ? AppColors.darkCharcoal : AppColors.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 22),
            Text(
              'SELECT TIME SLOT',
              style: TextStyle(
                color: isDark ? AppColors.textMuted : AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                fontFamily: 'Roboto',
              ),
            ),
            const SizedBox(height: 10),
            Column(
              children: _slots.map((slot) {
                final isSelected = _selectedSlot == slot;
                return GestureDetector(
                  onTap: () => setState(() => _selectedSlot = slot),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.lightTerracotta : cardBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected ? AppColors.warmTerracotta : (isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight),
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 18,
                              color: isSelected ? AppColors.warmTerracotta : AppColors.textMuted,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              slot,
                              style: TextStyle(
                                color: isSelected ? AppColors.darkCharcoal : fg,
                                fontSize: 13,
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        if (isSelected)
                          const Icon(Icons.radio_button_checked_rounded, color: AppColors.warmTerracotta, size: 18)
                        else
                          const Icon(Icons.radio_button_off_rounded, color: AppColors.textMuted, size: 18),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 22),
            Text(
              'SERVICE ADDRESS IN GWALIOR',
              style: TextStyle(
                color: isDark ? AppColors.textMuted : AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                fontFamily: 'Roboto',
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _addressController,
              style: TextStyle(color: fg, fontSize: 14),
              decoration: InputDecoration(
                filled: true,
                fillColor: cardBg,
                prefixIcon: const Icon(Icons.location_on_rounded, color: AppColors.warmTerracotta, size: 20),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.warmTerracotta, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
