import 'dart:async';
import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/models/instant_job_model.dart';
import 'package:workdo/services/workdo_sync_service.dart';
import 'package:workdo/widgets/custom_button.dart';
import 'package:workdo/widgets/customer_payment_checkout_sheet.dart';
import 'package:workdo/widgets/in_job_material_store_sheet.dart';
import 'package:workdo/widgets/warm_minimalist_map.dart';

class InstantTabView extends StatefulWidget {
  const InstantTabView({super.key});

  @override
  State<InstantTabView> createState() => _InstantTabViewState();
}

class _InstantTabViewState extends State<InstantTabView> {
  final WorkDoSyncService _syncService = WorkDoSyncService();

  String _selectedService = 'Plumber';
  int _offerPrice = 150;
  final String _problemText = 'Bathroom pipe burst and continuous leaking';
  bool _isPlayingVoiceNote = false;
  Timer? _voicePlaybackTimer;
  int _voiceSecondsLeft = 15;
  String? _selectedPhotoTag = 'Leaking Pipe (Water Burst)';

  final List<Map<String, dynamic>> _instantServices = [
    {'title': 'Plumber', 'icon': Icons.plumbing_rounded, 'desc': 'Tap leaks, pipe burst, tank valve'},
    {'title': 'Electrician', 'icon': Icons.bolt_rounded, 'desc': 'Switchboard fix, fan, wiring'},
    {'title': '1-Day Labour', 'icon': Icons.construction_rounded, 'desc': 'Mistri & helper for day repair'},
    {'title': 'Key Maker', 'icon': Icons.vpn_key_rounded, 'desc': 'Emergency lock & key duplication'},
    {'title': 'Instant Cleaner', 'icon': Icons.cleaning_services_rounded, 'desc': 'Quick post-event scrub'},
  ];

  final List<String> _photoPresets = [
    'Leaking Pipe (Water Burst)',
    'Broken Switchboard',
    'Wall Seepage Damage',
    'Door Lock Jammed',
  ];

  @override
  void dispose() {
    _voicePlaybackTimer?.cancel();
    super.dispose();
  }

  void _toggleVoicePlayback() {
    if (_isPlayingVoiceNote) {
      _voicePlaybackTimer?.cancel();
      setState(() {
        _isPlayingVoiceNote = false;
        _voiceSecondsLeft = 15;
      });
    } else {
      setState(() {
        _isPlayingVoiceNote = true;
        _voiceSecondsLeft = 15;
      });
      _voicePlaybackTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (_voiceSecondsLeft > 1) {
          setState(() => _voiceSecondsLeft--);
        } else {
          t.cancel();
          setState(() {
            _isPlayingVoiceNote = false;
            _voiceSecondsLeft = 15;
          });
        }
      });
    }
  }

  void _broadcastInstantJob() {
    CustomerPaymentCheckoutSheet.show(
      context,
      orderId: 'INST-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
      serviceTitle: '${AppState.getLocalizedServiceName(_selectedService)} Instant Service',
      customerName: 'Aditya Sharma',
      hardwareHubAmount: 0,
      platformFee: AppState.currentRegionConfig.safetyFeeInr,
      workerLabourAmount: _offerPrice,
      onPaymentComplete: () {
        _syncService.createInstantJobRequest(
          serviceType: AppState.getLocalizedServiceName(_selectedService),
          problemText: _problemText,
          customerOfferPrice: _offerPrice,
          safetyFee: AppState.currentRegionConfig.safetyFeeInr,
          problemPhotoUrl: _selectedPhotoTag,
          voiceTranscript: AppState.isHinglish
              ? "Bhaiya bathroom ka pipe phat gaya hai, paani ruk nahi raha. Jaldi aao!"
              : "Brother, the bathroom pipe has burst and water is overflowing. Please come quickly!",
          originalTranscript: "Hello, our master bathroom flush pipe has cracked and water is continuously leaking. Please come quickly with plumbing tools!",
          aiTranslatedTranscript: "नमस्ते भैया, हमारे मास्टर बाथरूम का पाइप फट गया है और पानी लगातार बह रहा है। कृपया प्लंबिंग टूल्स के साथ जल्दी आएं!",
        );

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppState.isHinglish
                  ? '5 km radar broadcast shuru! Nearby partners ko alert bhej diya gaya hai.'
                  : 'Broadcasting to nearby verified workers within 5 km zone!',
            ),
            backgroundColor: AppColors.burntTerracotta,
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? AppColors.darkTextPrimary : AppColors.deepEspresso;
    final cardBg = isDark ? AppColors.darkCard : AppColors.pureWarmWhite;

    return ListenableBuilder(
      listenable: _syncService,
      builder: (context, _) {
        final activeJob = _syncService.activeInstantJob;

        // If an active job exists, render the live status / radar / PIN screen with WarmMinimalistMap
        if (activeJob != null) {
          return _buildActiveJobFlow(activeJob, isDark: isDark, fg: fg, cardBg: cardBg);
        }

        // Standard Instant Booking Form with Embedded Real Interactive Map Engine
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero Mode 1 Banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.mode1InstantBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.burntTerracotta.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.burntTerracotta,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.flash_on_rounded, color: Colors.white, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'WorkDo Instant',
                                style: TextStyle(
                                  color: AppColors.burntTerracotta,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  '15-30 Min Arrival',
                                  style: TextStyle(
                                    color: AppColors.burntTerracotta,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppState.isHinglish
                                ? 'Rapido & InDrive jaisa instant bidding • Direct verified local workers'
                                : 'Hyperlocal price bidding with 15-30 min doorstep arrival',
                            style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // 1. Service Selection Pills
              Text(
                AppState.isHinglish ? '1. SERVICE CHUNEIN' : '1. SELECT SERVICE',
                style: const TextStyle(
                  color: AppColors.mutedTaupe,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),

              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _instantServices.map((s) {
                    final isSelected = _selectedService == s['title'];
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: InkWell(
                        onTap: () => setState(() => _selectedService = s['title'] as String),
                        borderRadius: BorderRadius.circular(16),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.burntTerracotta : cardBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected ? AppColors.burntTerracotta : AppColors.borderWarm,
                              width: 1.5,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppColors.burntTerracotta.withValues(alpha: 0.25),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                s['icon'] as IconData,
                                size: 20,
                                color: isSelected ? Colors.white : AppColors.burntTerracotta,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                AppState.getLocalizedServiceName(s['title'] as String),
                                style: TextStyle(
                                  color: isSelected ? Colors.white : fg,
                                  fontSize: 13,
                                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 18),

              // 2. LIVE INTERACTIVE MAP: DRAGGABLE PIN & NEARBY WORKERS
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppState.isHinglish ? '2. LIVE LOCATION & NEARBY PARTNERS' : '2. LIVE MAP & NEARBY WORKERS (5 KM)',
                    style: const TextStyle(
                      color: AppColors.mutedTaupe,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const Text('4 Online Nearby', style: TextStyle(color: AppColors.statusOnlineSuccess, fontSize: 11, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 10),

              Container(
                height: 250,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.borderWarm),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 3)),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: WarmMinimalistMap(
                    isBroadcasting: false,
                    isTrackingActive: false,
                    onSelectWorker: (marker) {
                      if (marker.trade.toLowerCase().contains('plumber')) {
                        setState(() => _selectedService = 'Plumber');
                      } else if (marker.trade.toLowerCase().contains('electrician')) {
                        setState(() => _selectedService = 'Electrician');
                      } else if (marker.trade.toLowerCase().contains('labour') || marker.trade.toLowerCase().contains('mistri')) {
                        setState(() => _selectedService = '1-Day Labour');
                      } else if (marker.trade.toLowerCase().contains('cleaner')) {
                        setState(() => _selectedService = 'Instant Cleaner');
                      }
                    },
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // 3. Bharat-Friendly Problem Input: Voice Note + Photo
              Text(
                AppState.isHinglish ? '3. SAMASYA BATAYEIN (VOICE / PHOTO)' : '3. DESCRIBE PROBLEM (VOICE / PHOTO)',
                style: const TextStyle(
                  color: AppColors.mutedTaupe,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.borderWarm),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Voice Note Card
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.softSand,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.borderWarm),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              InkWell(
                                onTap: _toggleVoicePlayback,
                                borderRadius: BorderRadius.circular(30),
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: const BoxDecoration(
                                    color: AppColors.burntTerracotta,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _isPlayingVoiceNote ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _isPlayingVoiceNote ? 'Playing Voice Note...' : '15-Sec Voice Note Attached',
                                          style: TextStyle(
                                            color: fg,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          '0:${_voiceSecondsLeft.toString().padLeft(2, '0')}',
                                          style: const TextStyle(
                                            color: AppColors.burntTerracotta,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    // Animated Waveform Simulation
                                    Row(
                                      children: List.generate(24, (i) {
                                        final height = _isPlayingVoiceNote
                                            ? ((i % 5 + 2) * 4.0 + (i % 2 == 0 ? 4 : 0))
                                            : ((i % 4 + 1) * 3.5);
                                        return Expanded(
                                          child: Container(
                                            margin: const EdgeInsets.symmetric(horizontal: 1),
                                            height: height,
                                            decoration: BoxDecoration(
                                              color: _isPlayingVoiceNote ? AppColors.burntTerracotta : AppColors.mutedTaupe.withValues(alpha: 0.4),
                                              borderRadius: BorderRadius.circular(2),
                                            ),
                                          ),
                                        );
                                      }),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            AppState.isHinglish
                                ? '"Bhaiya bathroom ka pipe phat gaya hai, paani ruk nahi raha. Jaldi aao!"'
                                : '"Brother, the bathroom pipe has burst and water is overflowing. Come quickly!"',
                            style: const TextStyle(
                              color: AppColors.mutedTaupe,
                              fontStyle: FontStyle.italic,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Photo Attachment Preset Chips
                    Row(
                      children: [
                        const Icon(Icons.photo_camera_rounded, size: 16, color: AppColors.burntTerracotta),
                        const SizedBox(width: 6),
                        Text(
                          AppState.isHinglish ? 'Problem Photo Tag:' : 'Attach Problem Photo:',
                          style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _photoPresets.map((tag) {
                        final isTagSelected = _selectedPhotoTag == tag;
                        return ChoiceChip(
                          label: Text(tag, style: TextStyle(fontSize: 11, color: isTagSelected ? Colors.white : fg)),
                          selected: isTagSelected,
                          selectedColor: AppColors.deepEspresso,
                          backgroundColor: AppColors.softSand,
                          onSelected: (val) => setState(() => _selectedPhotoTag = val ? tag : null),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // 4. InDrive-Style Price Bidding
              Text(
                AppState.isHinglish ? '4. APNA OFFER PRICE SET KAREIN' : '4. SET YOUR OFFER PRICE (INDRIVE STYLE)',
                style: const TextStyle(
                  color: AppColors.mutedTaupe,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),

              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.borderWarm),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Recommended Visiting Estimate', style: TextStyle(color: AppColors.mutedTaupe, fontSize: 12)),
                            const SizedBox(height: 2),
                            Text(
                              AppState.formatCurrency(150),
                              style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.mode1InstantBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Negotiable Bid',
                            style: TextStyle(color: AppColors.burntTerracotta, fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Minus 10
                        IconButton.filled(
                          onPressed: _offerPrice > 80 ? () => setState(() => _offerPrice -= 10) : null,
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.softSand,
                            foregroundColor: AppColors.deepEspresso,
                          ),
                          icon: const Icon(Icons.remove_rounded),
                        ),
                        const SizedBox(width: 20),
                        Column(
                          children: [
                            Text(
                              AppState.formatCurrency(_offerPrice),
                              style: const TextStyle(
                                color: AppColors.burntTerracotta,
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Roboto',
                              ),
                            ),
                            const Text('Your Direct Offer', style: TextStyle(color: AppColors.mutedTaupe, fontSize: 11)),
                          ],
                        ),
                        const SizedBox(width: 20),
                        // Plus 10
                        IconButton.filled(
                          onPressed: () => setState(() => _offerPrice += 10),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.burntTerracotta,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.add_rounded),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Built-in Revenue Stream 1: WorkDo Safety & Platform Fee
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.softSand,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderWarm),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.shield_outlined, size: 16, color: AppColors.statusOnlineSuccess),
                                  const SizedBox(width: 6),
                                  Text(
                                    'WorkDo Safety & Insurance Fee',
                                    style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.mode1InstantBg,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  AppState.safetyFeeText,
                                  style: const TextStyle(color: AppColors.burntTerracotta, fontSize: 12, fontWeight: FontWeight.w800),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Divider(color: AppColors.borderWarm, height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Total Checkout Estimate:', style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w800)),
                                  const Text('Includes 24/7 dispute coverage & verified worker', style: TextStyle(color: AppColors.mutedTaupe, fontSize: 10)),
                                ],
                              ),
                              Text(
                                AppState.formatCurrency(_offerPrice + AppState.currentRegionConfig.safetyFeeInr),
                                style: const TextStyle(
                                  color: AppColors.burntTerracotta,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Broadcast Button
              CustomButton(
                text: AppState.isHinglish
                    ? 'Find Nearby Partner • ${AppState.formatCurrency(_offerPrice + AppState.currentRegionConfig.safetyFeeInr)} me Bhejo'
                    : 'Find Nearby Partner • Broadcast ${AppState.formatCurrency(_offerPrice + AppState.currentRegionConfig.safetyFeeInr)}',
                icon: Icons.radar_rounded,
                height: 54,
                onPressed: _broadcastInstantJob,
              ),
              const SizedBox(height: 30),
            ],
          ),
        );
      },
    );
  }

  // --------------------------------------------------------------------------
  // LIVE RADAR / COUNTER-BID / 4-DIGIT PIN TRACKING SCREEN (WITH INTERACTIVE MAP)
  // --------------------------------------------------------------------------
  Widget _buildActiveJobFlow(
    InstantJobModel job, {
    required bool isDark,
    required Color fg,
    required Color cardBg,
  }) {
    final status = job.status;
    final isBroadcasting = status == InstantJobStatus.searching;
    final isTracking = status == InstantJobStatus.accepted || status == InstantJobStatus.inProgress || status == InstantJobStatus.completed;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Status Pill & Cancel
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isBroadcasting
                      ? AppColors.mode1InstantBg
                      : (status == InstantJobStatus.counterOffered
                          ? AppColors.warningLight
                          : AppColors.successLight),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(
                      isBroadcasting
                          ? Icons.radar_rounded
                          : (status == InstantJobStatus.counterOffered ? Icons.compare_arrows_rounded : Icons.verified_rounded),
                      size: 16,
                      color: isBroadcasting
                          ? AppColors.burntTerracotta
                          : (status == InstantJobStatus.counterOffered ? AppColors.statusWarningCounter : AppColors.statusOnlineSuccess),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      job.status.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: isBroadcasting
                            ? AppColors.burntTerracotta
                            : (status == InstantJobStatus.counterOffered ? AppColors.statusWarningCounter : AppColors.statusOnlineSuccess),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => _syncService.resetInstantJob(),
                icon: const Icon(Icons.cancel_outlined, size: 16, color: AppColors.statusErrorCancel),
                label: const Text('Cancel Request', style: TextStyle(color: AppColors.statusErrorCancel, fontSize: 12)),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // 1. Counter-Bid Banner (If worker sent a counter-offer)
          if (status == InstantJobStatus.counterOffered) ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.warningLight,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.statusWarningCounter, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'COUNTER-OFFER RECEIVED',
                        style: TextStyle(
                          color: AppColors.statusWarningCounter,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '₹${job.workerCounterOffer}',
                        style: const TextStyle(
                          color: AppColors.statusWarningCounter,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Rameshwar Sharma (4.88★, 1.2 km away) offered to fix this for ₹${job.workerCounterOffer}.',
                    style: const TextStyle(color: AppColors.deepEspresso, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _syncService.resetInstantJob(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.statusErrorCancel,
                            side: const BorderSide(color: AppColors.statusErrorCancel),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Reject'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _syncService.customerAcceptCounterBid(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.statusOnlineSuccess,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text('Accept ₹${job.workerCounterOffer}'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // 2. REAL-TIME INTERACTIVE MAP ENGINE (RADAR PULSE OR OSRM ROUTE & SCOOTER TRACKING)
          Container(
            height: isTracking ? 340 : 280,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.borderWarm),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, 4)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: WarmMinimalistMap(
                isBroadcasting: isBroadcasting,
                isTrackingActive: isTracking,
                activeSecurityPin: job.securityPin,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 3. BROADCAST RADAR DETAILS & TEST SHORTCUTS
          if (isBroadcasting) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.borderWarm),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: AppColors.mode1InstantBg,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.wifi_tethering_rounded, color: AppColors.burntTerracotta, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Broadcasting ₹${job.customerOfferPrice} to 4 Online Partners',
                              style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w800),
                            ),
                            const Text(
                              'Nearby Plumbers & Technicians pinging in 5 km zone...',
                              style: TextStyle(color: AppColors.mutedTaupe, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Test Shortcuts
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.softSand,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          '⚡ 1-Click Simulation (Or switch to "Partner" tab below):',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.deepEspresso),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => _syncService.acceptInstantJobByWorker(),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.statusOnlineSuccess,
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                ),
                                child: const Text('Partner Accepts', style: TextStyle(fontSize: 11)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => _syncService.workerCounterBid(180),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.statusWarningCounter,
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                ),
                                child: const Text('Partner Counters ₹180', style: TextStyle(fontSize: 11)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          // 4. ACTIVE TRACKING PARTNER PROFILE CARD
          if (isTracking) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.borderWarm),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.mode1InstantBg,
                    child: const Icon(Icons.person_rounded, size: 30, color: AppColors.burntTerracotta),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              job.assignedWorker?.name ?? 'Rameshwar Sharma',
                              style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 15),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.verified_rounded, size: 14, color: AppColors.statusOnlineSuccess),
                          ],
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Hero Splendor (MP 07 EB 4521) • 4.88★',
                          style: TextStyle(color: AppColors.mutedTaupe, fontSize: 12),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Offer Agreed: ₹${job.customerOfferPrice}',
                          style: const TextStyle(color: AppColors.burntTerracotta, fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filled(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Calling ${job.assignedWorker?.name} at ${job.assignedWorker?.phone}...')),
                      );
                    },
                    style: IconButton.styleFrom(backgroundColor: AppColors.burntTerracotta),
                    icon: const Icon(Icons.phone_rounded, color: Colors.white, size: 20),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Revenue Stream 3: In-Job Hardware & Paint Material Store
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.burntTerracotta.withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: AppColors.burntTerracotta,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 18),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'In-Job Material Store',
                                style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 14),
                              ),
                              const Text(
                                'Pipes, Valves, MCBs & Paint (10m delivery)',
                                style: TextStyle(color: AppColors.mutedTaupe, fontSize: 11),
                              ),
                            ],
                          ),
                        ],
                      ),
                      ElevatedButton.icon(
                        onPressed: () => InJobMaterialStoreSheet.show(context, requestedByRole: 'Customer (Aditya)'),
                        icon: const Icon(Icons.add_shopping_cart_rounded, size: 14),
                        label: const Text('Add Parts'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.burntTerracotta,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                  if (_syncService.materialOrders.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Divider(color: AppColors.borderWarm),
                    const SizedBox(height: 6),
                    Text(
                      'ACTIVE MATERIAL DISPATCHES (${_syncService.materialOrders.length})',
                      style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 10, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    ..._syncService.materialOrders.take(2).map((order) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            const Icon(Icons.local_shipping_rounded, size: 14, color: AppColors.statusOnlineSuccess),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${order.itemName} (${order.brand})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ),
                            Text(
                              AppState.formatCurrency(order.totalCostInr),
                              style: const TextStyle(color: AppColors.burntTerracotta, fontSize: 12, fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
