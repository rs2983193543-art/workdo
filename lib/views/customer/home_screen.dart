import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/models/service_model.dart';
import 'package:workdo/views/customer/service_details_screen.dart';
import 'package:workdo/widgets/custom_text_field.dart';
import 'package:workdo/widgets/gwalior_location_picker_sheet.dart';
import 'package:workdo/widgets/status_badge.dart';

class HomeScreen extends StatefulWidget {
  final Function(String serviceName, String address, String timeSlot, int price)? onBookService;

  const HomeScreen({super.key, this.onBookService});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final List<ServiceModel> _allServices = [
    const ServiceModel(
      id: 'srv_elec',
      title: 'Electrician Repair',
      category: 'Electrician',
      icon: Icons.electrical_services_rounded,
      iconBgColor: Color(0xFFF59E0B),
      rating: 4.9,
      reviewsCount: 380,
      startingPrice: 199,
      duration: '45 mins',
      tag: 'Trending',
      description:
          'Expert certified electricians for fan repair, switchboard replacement, MCB tripping issues, and complete house wiring check in Gwalior.',
      inclusions: [
        'Complete diagnostic of wiring & load balance',
        'Switchboard / socket replacement or repair',
        'Ceiling fan regulator & wiring setup',
        'Post-service testing & 30-day warranty',
      ],
      whyChoosePoints: [
        'Certified ITI diploma holders',
        'Standard rate card with zero hidden charges',
      ],
    ),
    const ServiceModel(
      id: 'srv_plumb',
      title: 'Plumber Services',
      category: 'Plumbing',
      icon: Icons.plumbing_rounded,
      iconBgColor: Color(0xFF3B82F6),
      rating: 4.8,
      reviewsCount: 295,
      startingPrice: 249,
      duration: '60 mins',
      tag: 'Essential',
      description:
          'Fast resolution for tap leaks, water tank overflow, pipeline blockage, basin installation, and motor repair across Gwalior.',
      inclusions: [
        'Leakage repair with heavy-duty teflon seal',
        'Water pressure check & blockage removal',
        'Sanitary fitting replacement',
        '30-day leak-free guarantee',
      ],
      whyChoosePoints: [
        'Equipped with modern pipeline tools',
        'Verified background and police check',
      ],
    ),
    const ServiceModel(
      id: 'srv_ac',
      title: 'AC Repair & Service',
      category: 'AC Repair',
      icon: Icons.ac_unit_rounded,
      iconBgColor: Color(0xFF06B6D4),
      rating: 4.9,
      reviewsCount: 520,
      startingPrice: 399,
      duration: '75 mins',
      tag: 'Popular',
      description:
          'Comprehensive jet-pump deep cleaning, cooling gas check, compressor diagnosis, and filter washing for Split & Window ACs.',
      inclusions: [
        'High-pressure power jet foam cleaning',
        'Indoor cooling coil & outdoor condenser wash',
        'Gas pressure check & electrical testing',
        'Prevents water leakage from indoor unit',
      ],
      whyChoosePoints: [
        'Up to 2x better cooling guaranteed',
        '30-day cooling assurance',
      ],
    ),
    const ServiceModel(
      id: 'srv_clean',
      title: 'Deep Home Cleaning',
      category: 'Cleaning',
      icon: Icons.cleaning_services_rounded,
      iconBgColor: Color(0xFF10B981),
      rating: 4.9,
      reviewsCount: 410,
      startingPrice: 499,
      duration: '120 mins',
      tag: 'Top Rated',
      description:
          'Intensive sanitization and scrubbing for bathrooms, kitchens, sofas, and full apartments with non-toxic chemical agents.',
      inclusions: [
        'Tile scrubbing & hard-water stain removal',
        'Exhaust fan & chimney degreasing',
        'Mirror buffing & germicidal floor mop',
        'Eco-friendly child & pet safe disinfectants',
      ],
      whyChoosePoints: [
        'Commercial grade scrubbing equipment',
        'Trained professional cleaning crew',
      ],
    ),
    const ServiceModel(
      id: 'srv_appliance',
      title: 'Appliance Repair',
      category: 'Appliances',
      icon: Icons.microwave_rounded,
      iconBgColor: Color(0xFF8B5CF6),
      rating: 4.7,
      reviewsCount: 230,
      startingPrice: 299,
      duration: '50 mins',
      tag: 'Quick Fix',
      description:
          'Repair for washing machines, refrigerators, microwaves, water purifiers (RO), and geysers with genuine spare parts.',
      inclusions: [
        'Detailed electrical & mechanical diagnostic',
        'Genuine manufacturer-approved spare parts',
        'PCB board checking & heating element test',
        '90-day spare warranty on replacement',
      ],
      whyChoosePoints: [
        'Multi-brand expertise (LG, Samsung, Whirlpool)',
        'Upfront transparent spare parts price',
      ],
    ),
    const ServiceModel(
      id: 'srv_carpenter',
      title: 'Carpenter Services',
      category: 'Carpentry',
      icon: Icons.handyman_rounded,
      iconBgColor: Color(0xFFD97706),
      rating: 4.8,
      reviewsCount: 190,
      startingPrice: 349,
      duration: '60 mins',
      tag: 'Craftsman',
      description:
          'Door lock replacement, modular furniture assembly, drawer slider repair, bed hinge fixing, and custom woodwork.',
      inclusions: [
        'Door lock & latch installation',
        'Cupboard hinge tightening & slider realignment',
        'Precision wood drilling and surface smoothing',
        'Dust-free clean up after work',
      ],
      whyChoosePoints: [
        'Master carpenters with 10+ years experience',
        'Guaranteed precision fitting',
      ],
    ),
  ];

  List<ServiceModel> get _filteredServices {
    if (_searchQuery.trim().isEmpty) return _allServices;
    final q = _searchQuery.toLowerCase();
    return _allServices
        .where((s) => s.title.toLowerCase().contains(q) || s.category.toLowerCase().contains(q))
        .toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openLocationPicker() {
    GwaliorLocationPickerSheet.show(context);
  }

  void _openServiceDetails(ServiceModel service) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ServiceDetailsScreen(service: service),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? AppColors.warmCream : AppColors.darkCharcoal;
    final cardBg = isDark ? AppColors.darkCharcoal : Colors.white;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Location Header with live tap & picker
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.warmTerracotta.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.location_on_rounded,
                      color: AppColors.warmTerracotta,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: _openLocationPicker,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'SERVICE AT',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.6,
                                  fontFamily: 'Roboto',
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 16,
                                color: fg,
                              ),
                            ],
                          ),
                          ValueListenableBuilder<String>(
                            valueListenable: AppState.currentLocationNotifier,
                            builder: (context, location, _) {
                              return Text(
                                location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: fg,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'Roboto',
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const WorkDoSafeBadge(size: 13),
                ],
              ),

              const SizedBox(height: 18),

              // 2. Search Field
              CustomTextField(
                controller: _searchController,
                hintText: 'Search "Electrician", "AC Repair", "Cleaning"...',
                prefixIcon: Icons.search_rounded,
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                onChanged: (val) {
                  setState(() => _searchQuery = val);
                },
              ),

              const SizedBox(height: 18),

              // 3. Hero Promo Banner (20% OFF)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFC86D51), Color(0xFFB3563A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.warmTerracotta.withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'GWALIOR EXCLUSIVE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Flat 20% OFF\non First Service',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                              fontFamily: 'Roboto',
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'WORKDO20',
                                  style: TextStyle(
                                    color: AppColors.warmTerracotta,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Tap service to apply',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.home_repair_service_rounded,
                        color: Colors.white,
                        size: 38,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // 4. Categories Section Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'All Home Services in Gwalior',
                    style: TextStyle(
                      color: fg,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Roboto',
                    ),
                  ),
                  Text(
                    '${_filteredServices.length} available',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 5. 6-Service Grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _filteredServices.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.88,
                ),
                itemBuilder: (context, index) {
                  final s = _filteredServices[index];
                  return GestureDetector(
                    onTap: () => _openServiceDetails(s),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 8,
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
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: s.iconBgColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(s.icon, color: s.iconBgColor, size: 24),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF262320) : AppColors.warmCream,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  s.tag,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.warmTerracotta,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            s.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: fg,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Roboto',
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 14),
                              const SizedBox(width: 3),
                              Text(
                                '${s.rating}',
                                style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '• ${s.duration}',
                                style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'From ₹${s.startingPrice}',
                                style: TextStyle(
                                  color: fg,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: AppColors.warmTerracotta,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 12),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 28),

              // 6. Why WorkDo Gwalior Section
              Text(
                'WHY WORKDO GWALIOR?',
                style: TextStyle(
                  color: isDark ? AppColors.textMuted : AppColors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  fontFamily: 'Roboto',
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight,
                  ),
                ),
                child: Column(
                  children: [
                    _buildTrustPoint(
                      icon: Icons.verified_user_rounded,
                      color: AppColors.success,
                      title: 'WorkDo Safe™ Certified',
                      subtitle: '100% Police & ID verified technicians in Gwalior',
                      fg: fg,
                    ),
                    Divider(color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight),
                    _buildTrustPoint(
                      icon: Icons.currency_rupee_rounded,
                      color: AppColors.warmTerracotta,
                      title: 'Upfront Transparent Pricing',
                      subtitle: 'Standardized rates with no hidden doorstep surcharges',
                      fg: fg,
                    ),
                    Divider(color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight),
                    _buildTrustPoint(
                      icon: Icons.security_update_good_rounded,
                      color: AppColors.info,
                      title: '30-Day Workmanship Warranty',
                      subtitle: 'Free rework if you are not 100% satisfied',
                      fg: fg,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrustPoint({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required Color fg,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: fg,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Roboto',
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
