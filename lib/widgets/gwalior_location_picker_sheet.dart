import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_constants.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/services/location_service.dart';

class GwaliorLocationPickerSheet extends StatefulWidget {
  const GwaliorLocationPickerSheet({super.key});

  static Future<String?> show(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const GwaliorLocationPickerSheet(),
    );
  }

  @override
  State<GwaliorLocationPickerSheet> createState() => _GwaliorLocationPickerSheetState();
}

class _GwaliorLocationPickerSheetState extends State<GwaliorLocationPickerSheet> {
  bool _isDetectingGps = false;
  String? _errorMessage;

  Future<void> _detectLiveGps() async {
    setState(() {
      _isDetectingGps = true;
      _errorMessage = null;
    });

    try {
      final position = await LocationService.getCurrentPosition();
      final address = await LocationService.getAddressFromCoordinates(
        position.latitude,
        position.longitude,
      );

      AppState.setLocation(address);
      if (mounted) {
        Navigator.pop(context, address);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDetectingGps = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkCharcoal : Colors.white;
    final fg = isDark ? AppColors.warmCream : AppColors.darkCharcoal;

    return Material(
      color: bg,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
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
                'Select Gwalior Location',
                style: TextStyle(
                  color: fg,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Roboto',
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Icon(Icons.close_rounded, color: fg),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Live GPS Detection Button
          InkWell(
            onTap: _isDetectingGps ? null : _detectLiveGps,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.lightTerracotta,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.warmTerracotta.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.warmTerracotta,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: _isDetectingGps
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Icon(Icons.my_location_rounded, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isDetectingGps ? 'Detecting high-precision GPS...' : 'Use Current Live Location',
                          style: const TextStyle(
                            color: AppColors.darkCharcoal,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Roboto',
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Detects exact coordinates in Gwalior',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                            fontFamily: 'Roboto',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.warmTerracotta),
                ],
              ),
            ),
          ),

          if (_errorMessage != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: AppColors.error, fontSize: 12),
              ),
            ),
          ],

          const SizedBox(height: 18),
          Text(
            'POPULAR SERVICE HUBS IN GWALIOR',
            style: TextStyle(
              color: isDark ? AppColors.textMuted : AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              fontFamily: 'Roboto',
            ),
          ),
          const SizedBox(height: 10),

          // List of Gwalior Hubs
          Expanded(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: AppConstants.gwaliorHubs.length,
              separatorBuilder: (context, index) => Divider(
                height: 1,
                color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight,
              ),
              itemBuilder: (context, index) {
                final hub = AppConstants.gwaliorHubs[index];
                final isSelected = hub == AppState.currentLocationNotifier.value;

                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.warmTerracotta.withValues(alpha: 0.15)
                          : (isDark ? const Color(0xFF3D3A35) : const Color(0xFFF3F0E9)),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.location_on_rounded,
                      size: 18,
                      color: isSelected ? AppColors.warmTerracotta : AppColors.textMuted,
                    ),
                  ),
                  title: Text(
                    hub,
                    style: TextStyle(
                      color: fg,
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      fontFamily: 'Roboto',
                    ),
                  ),
                  trailing: isSelected
                      ? const Icon(Icons.check_circle_rounded, color: AppColors.warmTerracotta, size: 20)
                      : null,
                  onTap: () {
                    AppState.setLocation(hub);
                    Navigator.pop(context, hub);
                  },
                );
              },
            ),
          ),
        ],
      ),
    ),);
  }
}
