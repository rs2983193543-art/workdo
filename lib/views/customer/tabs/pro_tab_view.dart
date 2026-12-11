import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/models/pro_project_model.dart';
import 'package:workdo/services/workdo_sync_service.dart';
import 'package:workdo/widgets/custom_button.dart';
import 'package:workdo/widgets/custom_text_field.dart';
import 'package:workdo/widgets/pro_lead_credits_sheet.dart';

class ProTabView extends StatefulWidget {
  const ProTabView({super.key});

  @override
  State<ProTabView> createState() => _ProTabViewState();
}

class _ProTabViewState extends State<ProTabView> {
  final WorkDoSyncService _syncService = WorkDoSyncService();

  String _selectedCategory = 'All';
  final List<String> _categories = [
    'All',
    'Civil Engineer',
    'Home/Interior Designer',
    'House Painter',
    'Building Contractor',
  ];

  List<ProPortfolioModel> get _filteredPortfolios {
    if (_selectedCategory == 'All') return _syncService.proPortfolios;
    return _syncService.proPortfolios.where((p) => p.category == _selectedCategory).toList();
  }

  void _showPostRfqModal() {
    final titleController = TextEditingController(text: '1200 sq.ft 2BHK Renovation & 3D Interior');
    final areaController = TextEditingController(text: '1200');
    final budgetController = TextEditingController(text: '₹3.5 Lakh - ₹5 Lakh');
    final timelineController = TextEditingController(text: '45 Days');
    String selectedCat = 'Home/Interior Designer';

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
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Post a Project (Request Quotes)',
                      style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Get competitive itemized quotes from top Gwalior engineers & designers',
                      style: TextStyle(color: AppColors.mutedTaupe, fontSize: 12),
                    ),
                    const SizedBox(height: 16),

                    // Project Title
                    CustomTextField(
                      controller: titleController,
                      hintText: 'Project Title (e.g. 2BHK Interior)',
                      prefixIcon: Icons.home_work_rounded,
                    ),
                    const SizedBox(height: 12),

                    // Category Dropdown
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF262320) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.borderWarm),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedCat,
                          isExpanded: true,
                          dropdownColor: bg,
                          items: _categories.where((c) => c != 'All').map((c) {
                            return DropdownMenuItem(value: c, child: Text(c, style: TextStyle(fontSize: 13, color: fg)));
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) setModalState(() => selectedCat = val);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Plot Area (sq.ft)
                    CustomTextField(
                      controller: areaController,
                      hintText: 'Plot / Built-up Area in Sq.Ft',
                      prefixIcon: Icons.square_foot_rounded,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),

                    // Budget Range
                    CustomTextField(
                      controller: budgetController,
                      hintText: 'Estimated Budget (e.g. ₹3 Lakh - ₹5 Lakh)',
                      prefixIcon: Icons.currency_rupee_rounded,
                    ),
                    const SizedBox(height: 12),

                    // Timeline
                    CustomTextField(
                      controller: timelineController,
                      hintText: 'Expected Timeline (e.g. 45 Days)',
                      prefixIcon: Icons.timer_outlined,
                    ),
                    const SizedBox(height: 20),

                    CustomButton(
                      text: 'Broadcast Project to Gwalior Pros',
                      icon: Icons.send_rounded,
                      onPressed: () {
                        _syncService.submitProjectRFQ(
                          projectTitle: titleController.text.trim(),
                          category: selectedCat,
                          plotAreaSqFt: int.tryParse(areaController.text.trim()) ?? 1200,
                          budgetRange: budgetController.text.trim(),
                          timeline: timelineController.text.trim(),
                          location: AppState.currentLocationNotifier.value,
                        );
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Project posted! Nearby Pros have received your RFQ specifications.'),
                            backgroundColor: AppColors.burntTerracotta,
                            behavior: SnackBarBehavior.floating,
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
        final activeRfqs = _syncService.projectRFQs;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero Mode 3 Banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.mode3ProBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.mode3ProText.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.mode3ProText,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.architecture_rounded, color: Colors.white, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'WorkDo Pro',
                                style: TextStyle(
                                  color: AppColors.mode3ProText,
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
                                  'Portfolio & Quotes',
                                  style: TextStyle(
                                    color: AppColors.mode3ProText,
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
                                ? 'Civil Engineers, Designers, Thekedar • Before/After galleries & RFQs'
                                : 'High-ticket residential projects with itemized quotes & verified portfolios',
                            style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Pro Partner Monetization & Growth Card (Built-in Revenue Stream 2)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.mode3ProBg,
                      isDark ? const Color(0xFF2D253A) : AppColors.softSand,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.mode3ProAccent.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: AppColors.mode3ProAccent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Pro Lead & Boost Portal',
                                style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.warmOchre,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${_syncService.proLeadCreditsBalance} LEADS',
                                  style: const TextStyle(color: AppColors.deepEspresso, fontSize: 9, fontWeight: FontWeight.w900),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _syncService.isProProfileBoosted
                                ? 'Status: ⚡ Ranked #1 in Gwalior (Boost Active)'
                                : 'Access direct RFQ leads & pin firm to top placement',
                            style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () => ProLeadCreditsSheet.show(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.mode3ProAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Manage'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // "Post a Project" Action Bar
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.deepEspresso,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Renovating or Building a Home?',
                            style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppState.isHinglish
                                ? 'Apna plot size aur budget dalo, 3 top professionals se quotes paao.'
                                : 'Post specifications to receive itemized quotes from Gwalior experts.',
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: _showPostRfqModal,
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('Post Project'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.burntTerracotta,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                    ),
                  ],
                ),
              ),

              // Active Project RFQs Dashboard (if posted)
              if (activeRfqs.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text(
                  'YOUR ACTIVE RFQ PROJECTS (${activeRfqs.length})',
                  style: const TextStyle(
                    color: AppColors.mutedTaupe,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 10),

                ...activeRfqs.map((rfq) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.burntTerracotta.withValues(alpha: 0.4), width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.mode3ProBg,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                rfq.category,
                                style: const TextStyle(color: AppColors.mode3ProText, fontSize: 11, fontWeight: FontWeight.w700),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.successLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                rfq.status,
                                style: const TextStyle(color: AppColors.statusOnlineSuccess, fontSize: 11, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          rfq.projectTitle,
                          style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${rfq.plotAreaSqFt} Sq.Ft • Budget: ${rfq.budgetRange} • Target: ${rfq.timeline}',
                          style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 12),
                        ),
                        const SizedBox(height: 12),
                        Divider(color: AppColors.borderWarm),
                        const SizedBox(height: 6),

                        // Quotes List
                        const Text(
                          'Quotes Received:',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.mutedTaupe),
                        ),
                        const SizedBox(height: 6),
                        ...rfq.receivedQuotes.map((q) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.softSand,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${q['proName']} (${q['firm']})',
                                      style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      q['inclusions'] as String,
                                      style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 10),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      q['bidAmount'] as String,
                                      style: const TextStyle(color: AppColors.burntTerracotta, fontSize: 13, fontWeight: FontWeight.w800),
                                    ),
                                    Text(
                                      q['timeline'] as String,
                                      style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 10),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  );
                }),
              ],

              const SizedBox(height: 22),

              // Category Pills
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _categories.map((c) {
                    final isSelected = _selectedCategory == c;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(c),
                        selected: isSelected,
                        selectedColor: AppColors.mode3ProText,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : fg,
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        ),
                        backgroundColor: cardBg,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        side: BorderSide(color: isSelected ? AppColors.mode3ProText : AppColors.borderWarm),
                        onSelected: (val) => setState(() => _selectedCategory = c),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 18),

              // Explore Pro Portfolios
              Text(
                '${_filteredPortfolios.length} VERIFIED PRO FIRMS IN GWALIOR',
                style: const TextStyle(
                  color: AppColors.mutedTaupe,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 12),

              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _filteredPortfolios.length,
                itemBuilder: (context, index) {
                  final pro = _filteredPortfolios[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.borderWarm),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: AppColors.mode3ProBg,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(Icons.domain_rounded, color: AppColors.mode3ProText, size: 28),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        pro.name,
                                        style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w800),
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(Icons.verified_rounded, size: 16, color: AppColors.statusOnlineSuccess),
                                    ],
                                  ),
                                  Text(
                                    '${pro.firmName} • ${pro.gwaliorArea}',
                                    style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 12),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(Icons.star_rounded, color: AppColors.warmOchre, size: 15),
                                      const SizedBox(width: 3),
                                      Text(
                                        '${pro.rating}',
                                        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '(${pro.completedProjects} Completed Projects)',
                                        style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.softSand,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                pro.rateMetric,
                                style: const TextStyle(color: AppColors.deepEspresso, fontSize: 11, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),
                        Text(
                          pro.description,
                          style: TextStyle(color: fg.withValues(alpha: 0.85), fontSize: 12, height: 1.4),
                        ),

                        const SizedBox(height: 12),

                        // Project Highlights Tags
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: pro.highlights.map((h) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.mode3ProBg,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                h,
                                style: const TextStyle(color: AppColors.mode3ProText, fontSize: 11, fontWeight: FontWeight.w700),
                              ),
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 14),

                        // Portfolio Projects Carousel/List
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.softSand,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Recent Completed Portfolios:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppColors.mutedTaupe)),
                              const SizedBox(height: 6),
                              ...pro.portfolioProjects.map((p) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.check_circle_outline_rounded, size: 14, color: AppColors.statusOnlineSuccess),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          '${p['title']} • ${p['type']} (${p['duration']})',
                                          style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),

                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Opening detailed blueprint portfolio of ${pro.name}...')),
                                  );
                                },
                                icon: const Icon(Icons.photo_library_outlined, size: 14),
                                label: const Text('View 2D/3D Plans'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: fg,
                                  side: BorderSide(color: AppColors.borderWarm),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Consultation booked with ${pro.name}! They will call you within 2 hours.'),
                                      backgroundColor: AppColors.burntTerracotta,
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 14),
                                label: const Text('Book Consultation'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.burntTerracotta,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 30),
            ],
          ),
        );
      },
    );
  }
}
