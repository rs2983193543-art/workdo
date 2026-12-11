import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_constants.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/models/worker_model.dart';
import 'package:workdo/services/worker_service.dart';
import 'package:workdo/widgets/custom_button.dart';
import 'package:workdo/widgets/custom_text_field.dart';
import 'package:workdo/widgets/status_badge.dart';

class WorkerRegistrationScreen extends StatefulWidget {
  const WorkerRegistrationScreen({super.key});

  @override
  State<WorkerRegistrationScreen> createState() => _WorkerRegistrationScreenState();
}

class _WorkerRegistrationScreenState extends State<WorkerRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController(text: 'Ramesh Sharma');
  final TextEditingController _phoneController = TextEditingController(text: '9826299887');
  final TextEditingController _expController = TextEditingController(text: '8');
  final TextEditingController _aadhaarController = TextEditingController(text: '7823 4591 0023');

  String _selectedTrade = 'Electrician';
  String _selectedArea = 'Lashkar, Gwalior';
  bool _isSubmitting = false;

  final List<String> _trades = [
    'Electrician',
    'Plumber',
    'AC Technician',
    'Deep Cleaner',
    'Appliance Repair',
    'Carpenter',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _expController.dispose();
    _aadhaarController.dispose();
    super.dispose();
  }

  void _submitRegistration() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    await Future.delayed(const Duration(milliseconds: 1200));

    final newWorker = WorkerModel(
      id: 'WK-GWL-${DateTime.now().millisecondsSinceEpoch.toString().substring(9)}',
      name: _nameController.text.trim(),
      phone: '+91 ${_phoneController.text.trim()}',
      trade: _selectedTrade,
      experienceYears: int.tryParse(_expController.text.trim()) ?? 5,
      gwaliorArea: _selectedArea,
      isVerified: true,
      isOnline: true,
      rating: 5.0,
      completedJobs: 1,
      aadhaarNumber: _aadhaarController.text.trim(),
    );

    WorkerService().updateWorkerProfile(newWorker);
    AppState.setRole(AppRole.partner);

    if (mounted) {
      setState(() => _isSubmitting = false);
      Navigator.pop(context); // close registration
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Congratulations! "WorkDo Safe" Partner Verified. Switched to Partner Dashboard.'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? AppColors.warmCream : AppColors.darkCharcoal;
    final cardBg = isDark ? AppColors.darkCharcoal : Colors.white;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Partner Registration'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(child: WorkDoSafeBadge()),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Partner Header Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.darkCharcoal,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Grow Your Business in Gwalior',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'Roboto',
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Join 450+ verified service pros earning ₹25,000+ monthly with guaranteed weekly payouts and zero commission on your first 10 orders.',
                      style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),
              Text(
                'PERSONAL & TRADE DETAILS',
                style: TextStyle(
                  color: isDark ? AppColors.textMuted : AppColors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  fontFamily: 'Roboto',
                ),
              ),
              const SizedBox(height: 12),

              // Full Name
              CustomTextField(
                controller: _nameController,
                hintText: 'Full Name (as per Aadhaar)',
                prefixIcon: Icons.person_rounded,
                validator: (v) => v == null || v.isEmpty ? 'Please enter your name' : null,
              ),
              const SizedBox(height: 14),

              // Phone Number
              CustomTextField(
                controller: _phoneController,
                hintText: '10-digit Mobile Number',
                prefixIcon: Icons.phone_android_rounded,
                keyboardType: TextInputType.phone,
                validator: (v) => v == null || v.length < 10 ? 'Enter valid 10-digit number' : null,
              ),
              const SizedBox(height: 14),

              // Primary Trade Dropdown
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedTrade,
                    isExpanded: true,
                    dropdownColor: cardBg,
                    items: _trades.map((t) {
                      return DropdownMenuItem(
                        value: t,
                        child: Text(t, style: TextStyle(color: fg, fontSize: 14)),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedTrade = val);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Years of Experience
              CustomTextField(
                controller: _expController,
                hintText: 'Years of Experience (e.g. 5)',
                prefixIcon: Icons.history_rounded,
                keyboardType: TextInputType.number,
                validator: (v) => v == null || v.isEmpty ? 'Please enter experience' : null,
              ),
              const SizedBox(height: 14),

              // Preferred Gwalior Hub
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedArea,
                    isExpanded: true,
                    dropdownColor: cardBg,
                    items: AppConstants.gwaliorHubs.map((h) {
                      return DropdownMenuItem(
                        value: h,
                        child: Text(h, style: TextStyle(color: fg, fontSize: 14)),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedArea = val);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Aadhaar / ID
              CustomTextField(
                controller: _aadhaarController,
                hintText: 'Aadhaar / Voter ID Number for Verification',
                prefixIcon: Icons.badge_rounded,
                validator: (v) => v == null || v.isEmpty ? 'Required for WorkDo Safe badge' : null,
              ),

              const SizedBox(height: 24),
              // WorkDo Safe Guarantee Checklist
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.successLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.security_rounded, color: AppColors.success, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'WorkDo Safe™ Onboarding Protocols',
                          style: TextStyle(
                            color: AppColors.success,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(Icons.check_circle_rounded, color: AppColors.success, size: 16),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Police criminal record clearance check',
                            style: TextStyle(fontSize: 12, color: AppColors.darkCharcoal),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.check_circle_rounded, color: AppColors.success, size: 16),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Skill proficiency & diagnostic test assessment',
                            style: TextStyle(fontSize: 12, color: AppColors.darkCharcoal),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.check_circle_rounded, color: AppColors.success, size: 16),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Official WorkDo Partner badge & uniform kit',
                            style: TextStyle(fontSize: 12, color: AppColors.darkCharcoal),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 26),
              CustomButton(
                text: 'Submit Application & Get Verified',
                isLoading: _isSubmitting,
                onPressed: _submitRegistration,
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}
