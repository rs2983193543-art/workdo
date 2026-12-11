import 'dart:async';
import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/models/instant_job_model.dart';
import 'package:workdo/services/workdo_sync_service.dart';
import 'package:workdo/widgets/custom_button.dart';
import 'package:workdo/widgets/custom_text_field.dart';
import 'package:workdo/widgets/in_job_material_store_sheet.dart';
import 'package:workdo/widgets/partner_pass_subscription_sheet.dart';
import 'package:workdo/widgets/warm_minimalist_map.dart';

class PartnerDashboardView extends StatefulWidget {
  const PartnerDashboardView({super.key});

  @override
  State<PartnerDashboardView> createState() => _PartnerDashboardViewState();
}

class _PartnerDashboardViewState extends State<PartnerDashboardView> {
  final WorkDoSyncService _syncService = WorkDoSyncService();
  final TextEditingController _pinController = TextEditingController();

  bool _isPlayingVoice = false;
  bool _playOriginalVoice = false;
  Timer? _voiceTimer;
  int _voiceSeconds = 15;
  String? _pinErrorMessage;

  @override
  void dispose() {
    _pinController.dispose();
    _voiceTimer?.cancel();
    super.dispose();
  }

  void _toggleVoicePlayback() {
    if (_isPlayingVoice) {
      _voiceTimer?.cancel();
      setState(() {
        _isPlayingVoice = false;
        _voiceSeconds = 15;
      });
    } else {
      setState(() {
        _isPlayingVoice = true;
        _voiceSeconds = 15;
      });
      _voiceTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (_voiceSeconds > 1) {
          setState(() => _voiceSeconds--);
        } else {
          t.cancel();
          setState(() {
            _isPlayingVoice = false;
            _voiceSeconds = 15;
          });
        }
      });
    }
  }

  void _verifyPin(InstantJobModel job) {
    final enteredPin = _pinController.text.trim();
    final isValid = _syncService.verifySecurityPin(enteredPin);
    if (!isValid) {
      setState(() {
        _pinErrorMessage = 'Galat PIN! Customer se unka 4-digit PIN puchiye (e.g. 4829).';
      });
    } else {
      setState(() {
        _pinErrorMessage = null;
        _pinController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Security PIN Verified! Kaam shuru ho gaya hai.'),
          backgroundColor: AppColors.statusOnlineSuccess,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showKycOnboardingModal() {
    final nameCtrl = TextEditingController(text: 'Dharmendra Yadav');
    final phoneCtrl = TextEditingController(text: '98267 11445');
    final aadhaarCtrl = TextEditingController(text: '6743 2891 4452');
    final expCtrl = TextEditingController(text: '11');
    String selectedTrade = 'Plumber & Sanitary Specialist';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final bg = isDark ? AppColors.darkCard : AppColors.pureWarmWhite;
        final fg = isDark ? AppColors.darkTextPrimary : AppColors.deepEspresso;

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
              padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(2))),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Partner KYC & WorkDo Safe Verification',
                      style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Zero Commission Pass se Gwalior me direct orders paayein',
                      style: TextStyle(color: AppColors.mutedTaupe, fontSize: 12),
                    ),
                    const SizedBox(height: 16),

                    CustomTextField(controller: nameCtrl, hintText: 'Full Name', prefixIcon: Icons.person_rounded),
                    const SizedBox(height: 12),
                    CustomTextField(controller: phoneCtrl, hintText: 'Mobile Number', prefixIcon: Icons.phone_android_rounded),
                    const SizedBox(height: 12),
                    CustomTextField(controller: aadhaarCtrl, hintText: '12-Digit Aadhaar Number', prefixIcon: Icons.badge_rounded),
                    const SizedBox(height: 12),
                    CustomTextField(controller: expCtrl, hintText: 'Years of Experience', prefixIcon: Icons.history_rounded),
                    const SizedBox(height: 14),

                    // Voice Intro Note
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.softSand,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderWarm),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.mic_rounded, color: AppColors.burntTerracotta, size: 24),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Voice Intro Recorded (10s)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                                Text('"Namaskar, main 11 saal se plumbing aur repair ka kaam karta hoon..."', style: TextStyle(color: AppColors.mutedTaupe, fontSize: 11)),
                              ],
                            ),
                          ),
                          const Icon(Icons.check_circle_rounded, color: AppColors.statusOnlineSuccess, size: 18),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),
                    CustomButton(
                      text: 'Submit KYC for Admin Approval',
                      icon: Icons.upload_file_rounded,
                      onPressed: () {
                        _syncService.submitNewWorkerKyc(
                          name: nameCtrl.text.trim(),
                          phone: phoneCtrl.text.trim(),
                          trade: selectedTrade,
                          aadhaar: aadhaarCtrl.text.trim(),
                          exp: int.tryParse(expCtrl.text.trim()) ?? 5,
                          area: AppState.currentLocationNotifier.value,
                          voiceIntro: 'Namaskar, main verified partner banna chahta hoon.',
                        );
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('KYC Submitted! Admin HQ will verify your documents within 1 hour.'),
                            backgroundColor: AppColors.statusOnlineSuccess,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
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
        final partner = _syncService.currentPartner;
        final isOnline = _syncService.isPartnerOnline;
        final incomingJob = _syncService.activeInstantJob;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.burntTerracotta,
                  child: const Text('RS', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          partner.name,
                          style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.verified_rounded, size: 14, color: AppColors.statusOnlineSuccess),
                      ],
                    ),
                    Text(
                      '${partner.trade} • ${partner.gwaliorArea}',
                      style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              IconButton(
                onPressed: _showKycOnboardingModal,
                tooltip: 'KYC & Profile',
                icon: const Icon(Icons.badge_rounded, color: AppColors.burntTerracotta),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Big Online / Offline Toggle
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isOnline ? AppColors.successLight : const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: isOnline ? AppColors.statusOnlineSuccess : AppColors.statusErrorCancel,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isOnline ? AppColors.statusOnlineSuccess : AppColors.statusErrorCancel,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isOnline ? Icons.power_rounded : Icons.power_off_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isOnline
                                  ? (AppState.isHinglish ? 'Aap Online Hain • Kaam Aane Wala Hai' : 'You are Online • Ready for Orders')
                                  : (AppState.isHinglish ? 'Aap Offline Hain' : 'You are Offline'),
                              style: TextStyle(
                                color: isOnline ? AppColors.statusOnlineSuccess : AppColors.statusErrorCancel,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isOnline
                                  ? 'Active in 5 km Gwalior Zone • Instant orders arriving'
                                  : 'Switch on to receive direct customer orders',
                              style: const TextStyle(color: AppColors.deepEspresso, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: isOnline,
                        activeThumbColor: AppColors.statusOnlineSuccess,
                        inactiveThumbColor: AppColors.statusErrorCancel,
                        onChanged: (val) => _syncService.togglePartnerOnline(),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // 2. Zero-Commission Pass Wallet Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.deepEspresso,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.warmOchre,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.workspace_premium_rounded, color: Colors.white, size: 20),
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    '0% Commission Pass',
                                    style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                                  ),
                                  Text(
                                    'Daily: ${AppState.formatCurrency(19)}/day • Monthly: ${AppState.formatCurrency(299)}/mo',
                                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          InkWell(
                            onTap: () => PartnerPassSubscriptionSheet.show(context),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.statusOnlineSuccess,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _syncService.activePartnerPass.formattedRemaining,
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.refresh_rounded, color: Colors.white, size: 12),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Buy / Renew Pass CTA Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.bolt_rounded, color: AppColors.warmOchre, size: 14),
                              SizedBox(width: 4),
                              Text(
                                'Zero deductions on all Gwalior jobs',
                                style: TextStyle(color: Colors.white70, fontSize: 11),
                              ),
                            ],
                          ),
                          ElevatedButton.icon(
                            onPressed: () => PartnerPassSubscriptionSheet.show(context),
                            icon: const Icon(Icons.credit_card_rounded, size: 12),
                            label: const Text('Buy / Renew Pass'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.warmOchre,
                              foregroundColor: AppColors.deepEspresso,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Divider(color: Colors.white24),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              Text(
                                AppState.formatCurrency(_syncService.partnerTodayEarnings),
                                style: const TextStyle(color: AppColors.warmOchre, fontSize: 24, fontWeight: FontWeight.w900),
                              ),
                              const Text("Today's Earnings", style: TextStyle(color: Colors.white70, fontSize: 11)),
                            ],
                          ),
                          Container(width: 1, height: 35, color: Colors.white24),
                          Column(
                            children: [
                              Text(
                                '${_syncService.partnerCompletedJobs}',
                                style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
                              ),
                              const Text('Jobs Completed', style: TextStyle(color: Colors.white70, fontSize: 11)),
                            ],
                          ),
                          Container(width: 1, height: 35, color: Colors.white24),
                          Column(
                            children: [
                              Text(
                                '${partner.rating} ★',
                                style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
                              ),
                              const Text('Partner Rating', style: TextStyle(color: Colors.white70, fontSize: 11)),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // 3. INCOMING JOB ALERT POPUP (Synced in real time with Customer Tab 1)
                if (incomingJob != null && isOnline) ...[
                  Text(
                    '🔴 LIVE INCOMING ORDER REQUEST',
                    style: const TextStyle(
                      color: AppColors.statusErrorCancel,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),

                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.burntTerracotta, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.burntTerracotta.withValues(alpha: 0.25),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Customer Offer Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.mode1InstantBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                AppState.getLocalizedServiceName(incomingJob.serviceType),
                                style: const TextStyle(color: AppColors.burntTerracotta, fontSize: 12, fontWeight: FontWeight.w800),
                              ),
                            ),
                            Row(
                              children: [
                                const Text('Customer Offer: ', style: TextStyle(color: AppColors.mutedTaupe, fontSize: 12)),
                                Text(
                                  AppState.formatCurrency(incomingJob.customerOfferPrice),
                                  style: const TextStyle(color: AppColors.burntTerracotta, fontSize: 24, fontWeight: FontWeight.w900),
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 10),
                        Text(
                          '${incomingJob.customerName} • 1.2 km away',
                          style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          incomingJob.address,
                          style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 12),
                        ),

                        const SizedBox(height: 14),

                        // 🤖 AI AUTO-TRANSLATED VOICE NOTE CARD
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.softSand,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.burntTerracotta.withValues(alpha: 0.35)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // AI Badge & Language Translation Pair
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.burntTerracotta.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.auto_awesome_rounded, size: 13, color: AppColors.burntTerracotta),
                                        SizedBox(width: 4),
                                        Text(
                                          'AI Auto-Translated Voice Note',
                                          style: TextStyle(
                                            color: AppColors.burntTerracotta,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.pureWarmWhite,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: AppColors.borderWarm),
                                    ),
                                    child: Text(
                                      '${incomingJob.customerSpokenLanguage} ➔ ${incomingJob.workerPreferredLanguage}',
                                      style: const TextStyle(
                                        color: AppColors.deepEspresso,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),

                              // Audio Playback Bar
                              InkWell(
                                onTap: _toggleVoicePlayback,
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: _isPlayingVoice ? AppColors.burntTerracotta : AppColors.pureWarmWhite,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: _isPlayingVoice ? AppColors.burntTerracotta : AppColors.borderWarm,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        _isPlayingVoice ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
                                        color: _isPlayingVoice ? Colors.white : AppColors.burntTerracotta,
                                        size: 28,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _isPlayingVoice
                                                  ? (_playOriginalVoice ? 'Original Audio Play ho raha hai (${_voiceSeconds}s)' : 'AI Hindi Voice Play ho rahi hai (${_voiceSeconds}s)')
                                                  : (_playOriginalVoice ? 'Play Original (${incomingJob.customerSpokenLanguage})' : '🔊 Sunane Ke Liye Dabayein (Hindi MP)'),
                                              style: TextStyle(
                                                color: _isPlayingVoice ? Colors.white : fg,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            Text(
                                              _isPlayingVoice ? 'Voice synthesis audio streaming' : 'Tap to listen with ultra-low latency',
                                              style: TextStyle(
                                                color: _isPlayingVoice ? Colors.white70 : AppColors.mutedTaupe,
                                                fontSize: 10,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Simulated Animated Audio Wave
                                      Row(
                                        children: List.generate(
                                          5,
                                          (i) => Container(
                                            margin: const EdgeInsets.symmetric(horizontal: 1.5),
                                            width: 3,
                                            height: _isPlayingVoice ? (8.0 + (i % 3) * 6.0) : 6.0,
                                            decoration: BoxDecoration(
                                              color: _isPlayingVoice ? Colors.white : AppColors.burntTerracotta,
                                              borderRadius: BorderRadius.circular(2),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 10),

                              // Prominent Translated Transcript in Worker's preferred language
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.pureWarmWhite,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.translate_rounded, size: 14, color: AppColors.statusOnlineSuccess),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Aapki Bhasha (${incomingJob.workerPreferredLanguage}):',
                                          style: const TextStyle(
                                            color: AppColors.statusOnlineSuccess,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      incomingJob.aiTranslatedTranscript,
                                      style: TextStyle(
                                        color: fg,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        height: 1.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 8),

                              // Customer's original spoken text toggle
                              InkWell(
                                onTap: () => setState(() => _playOriginalVoice = !_playOriginalVoice),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AppColors.borderWarm),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        _playOriginalVoice ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                        size: 14,
                                        color: _playOriginalVoice ? AppColors.burntTerracotta : AppColors.mutedTaupe,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Original: "${incomingJob.originalTranscript}"',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: AppColors.mutedTaupe,
                                            fontSize: 11,
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        _playOriginalVoice ? 'Audio: Original' : 'Switch Audio',
                                        style: const TextStyle(
                                          color: AppColors.burntTerracotta,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        if (incomingJob.problemPhotoUrl != null) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Icon(Icons.photo_camera_rounded, size: 14, color: AppColors.mutedTaupe),
                              const SizedBox(width: 6),
                              Text(
                                'Photo Attached: ${incomingJob.problemPhotoUrl}',
                                style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ],

                        const SizedBox(height: 16),

                        // If not accepted yet, show Accept & Counter-Bidding Buttons
                        if (incomingJob.status == InstantJobStatus.searching || incomingJob.status == InstantJobStatus.counterOffered) ...[
                          Row(
                            children: [
                              // Giant Accept Button
                              Expanded(
                                flex: 2,
                                child: ElevatedButton.icon(
                                  onPressed: () => _syncService.acceptInstantJobByWorker(),
                                  icon: const Icon(Icons.check_circle_rounded),
                                  label: Text('Accept ${AppState.formatCurrency(incomingJob.customerOfferPrice)}'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.statusOnlineSuccess,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              // Skip Button
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _syncService.resetInstantJob(),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.statusErrorCancel,
                                    side: const BorderSide(color: AppColors.statusErrorCancel),
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                  ),
                                  child: const Text('Skip'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Counter Bid Options
                          Row(
                            children: [
                              const Text('Counter Bid: ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mutedTaupe)),
                              const SizedBox(width: 6),
                              ElevatedButton(
                                onPressed: () => _syncService.workerCounterBid(incomingJob.customerOfferPrice + 30),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.statusWarningCounter,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                ),
                                child: Text('+${AppState.formatCurrency(30)} (${AppState.formatCurrency(incomingJob.customerOfferPrice + 30)})', style: const TextStyle(fontSize: 11)),
                              ),
                              const SizedBox(width: 6),
                              ElevatedButton(
                                onPressed: () => _syncService.workerCounterBid(incomingJob.customerOfferPrice + 50),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.statusWarningCounter,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                ),
                                child: Text('+${AppState.formatCurrency(50)} (${AppState.formatCurrency(incomingJob.customerOfferPrice + 50)})', style: const TextStyle(fontSize: 11)),
                              ),
                            ],
                          ),
                        ],

                        // 4. ACTIVE JOB NAVIGATION MAP & 4-DIGIT PIN VERIFICATION BOX
                        if (incomingJob.status == InstantJobStatus.accepted || incomingJob.status == InstantJobStatus.inProgress) ...[
                          const SizedBox(height: 16),

                          // Live Road Navigation Map to Customer's Gate
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                AppState.isHinglish ? 'LIVE ROAD NAVIGATION (CUSTOMER GATE)' : 'LIVE ROAD NAVIGATION TO CUSTOMER',
                                style: const TextStyle(
                                  color: AppColors.burntTerracotta,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const Text('OSRM Live Route', style: TextStyle(color: AppColors.statusOnlineSuccess, fontSize: 11, fontWeight: FontWeight.w700)),
                            ],
                          ),
                          const SizedBox(height: 8),

                          Container(
                            height: 280,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: AppColors.burntTerracotta, width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 14,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const ClipRRect(
                              borderRadius: BorderRadius.all(Radius.circular(22)),
                              child: WarmMinimalistMap(
                                isTrackingActive: true,
                                isBroadcasting: false,
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.softSand,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.burntTerracotta),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.pin_rounded, color: AppColors.burntTerracotta, size: 20),
                                    const SizedBox(width: 8),
                                    Text(
                                      AppState.isHinglish ? 'Customer ka 4-Digit Security PIN Daalein' : 'Enter Customer Security PIN',
                                      style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w800),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Ask customer for the 4-digit code shown on their screen (Demo PIN: 4829)',
                                  style: TextStyle(color: AppColors.mutedTaupe, fontSize: 11),
                                ),
                                const SizedBox(height: 12),

                                if (incomingJob.status == InstantJobStatus.accepted) ...[
                                  Row(
                                    children: [
                                      Expanded(
                                        child: CustomTextField(
                                          controller: _pinController,
                                          hintText: 'Enter 4-digit PIN (4829)',
                                          keyboardType: TextInputType.number,
                                          prefixIcon: Icons.lock_outline_rounded,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      ElevatedButton(
                                        onPressed: () => _verifyPin(incomingJob),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.burntTerracotta,
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                        ),
                                        child: const Text('Verify PIN'),
                                      ),
                                    ],
                                  ),
                                  if (_pinErrorMessage != null) ...[
                                    const SizedBox(height: 6),
                                    Text(_pinErrorMessage!, style: const TextStyle(color: AppColors.statusErrorCancel, fontSize: 11)),
                                  ],
                                ],

                                if (incomingJob.status == InstantJobStatus.inProgress) ...[
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.successLight,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Center(
                                      child: Text(
                                        '✓ PIN Verified! Work In Progress',
                                        style: TextStyle(color: AppColors.statusOnlineSuccess, fontWeight: FontWeight.w800, fontSize: 13),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  // In-Job Hardware & Paint Material Request Section
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.pureWarmWhite,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: AppColors.burntTerracotta.withValues(alpha: 0.3)),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            const Row(
                                              children: [
                                                Icon(Icons.storefront_rounded, size: 16, color: AppColors.burntTerracotta),
                                                SizedBox(width: 6),
                                                Text(
                                                  'Need Hardware / Paint?',
                                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.deepEspresso),
                                                ),
                                              ],
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: AppColors.successLight,
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: const Text('15-Min Delivery', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.statusOnlineSuccess)),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        const Text(
                                          'Directly order pipes, wires, cement or tapes to customer location.',
                                          style: TextStyle(fontSize: 10, color: AppColors.mutedTaupe),
                                        ),
                                        const SizedBox(height: 8),
                                        ElevatedButton.icon(
                                          onPressed: () => InJobMaterialStoreSheet.show(
                                            context,
                                            requestedByRole: 'Partner (${_syncService.partnerWorker.name})',
                                          ),
                                          icon: const Icon(Icons.shopping_bag_outlined, size: 14),
                                          label: const Text('Request Material From Partner Store'),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.burntTerracotta,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                            textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                          ),
                                        ),
                                        if (incomingJob.materialOrders.isNotEmpty) ...[
                                          const SizedBox(height: 8),
                                          const Divider(color: AppColors.borderWarm),
                                          Text(
                                            'ORDERED MATERIALS (${incomingJob.materialOrders.length}):',
                                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.mutedTaupe),
                                          ),
                                          const SizedBox(height: 4),
                                          ...incomingJob.materialOrders.map((ord) => Padding(
                                            padding: const EdgeInsets.only(bottom: 2),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text('• ${ord.quantity}x ${ord.itemName}', style: const TextStyle(fontSize: 11, color: AppColors.deepEspresso)),
                                                Text(AppState.formatCurrency(ord.totalCostInr), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.burntTerracotta)),
                                              ],
                                            ),
                                          )),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  CustomButton(
                                    text: 'Kaam Ho Gaya • Collect ${AppState.formatCurrency(incomingJob.customerOfferPrice)}',
                                    icon: Icons.payments_rounded,
                                    onPressed: () {
                                      _syncService.completeInstantJob();
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Job Completed! ${AppState.formatCurrency(incomingJob.customerOfferPrice)} credited to your wallet.'),
                                          backgroundColor: AppColors.statusOnlineSuccess,
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],

                        if (incomingJob.status == InstantJobStatus.completed) ...[
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.successLight,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              children: [
                                const Icon(Icons.verified_rounded, color: AppColors.statusOnlineSuccess, size: 32),
                                const SizedBox(height: 6),
                                const Text(
                                  'Kaam Safalta Se Pura Hua!',
                                  style: TextStyle(color: AppColors.statusOnlineSuccess, fontSize: 16, fontWeight: FontWeight.w900),
                                ),
                                Text(
                                  '${AppState.formatCurrency(incomingJob.customerOfferPrice)} cash/digital payment recorded.',
                                  style: const TextStyle(color: AppColors.deepEspresso, fontSize: 12),
                                ),
                                const SizedBox(height: 10),
                                TextButton(
                                  onPressed: () => _syncService.resetInstantJob(),
                                  child: const Text('Dismiss & Ready for Next Order'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ] else if (isOnline) ...[
                  // 4. LIVE 5 KM SERVICE ZONE & COVERAGE MAP
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppState.isHinglish ? 'AAPKA LIVE GWALIOR ZONE (5 KM)' : 'YOUR LIVE GWALIOR ZONE (5 KM)',
                        style: const TextStyle(
                          color: AppColors.mutedTaupe,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const Text('GPS Active', style: TextStyle(color: AppColors.statusOnlineSuccess, fontSize: 11, fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 10),

                  Container(
                    height: 240,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.borderWarm),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 3)),
                      ],
                    ),
                    child: const ClipRRect(
                      borderRadius: BorderRadius.all(Radius.circular(22)),
                      child: WarmMinimalistMap(
                        isBroadcasting: false,
                        isTrackingActive: false,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Waiting for order pulse
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.borderWarm),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.radar_rounded, size: 38, color: AppColors.statusOnlineSuccess),
                        const SizedBox(height: 8),
                        Text(
                          'Waiting for Incoming Gwalior Orders...',
                          style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Tip: Switch to Customer App tab above to post an Instant job and watch it appear here live!',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.mutedTaupe, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }
}
