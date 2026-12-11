import 'package:flutter/material.dart';

enum AppRole {
  customer,
  partner,
  admin,
}

enum AppLanguage {
  english,
  hinglish,
}

enum AppRegion {
  india,
  usa,
  uae,
  uk,
}

class RegionConfig {
  final AppRegion region;
  final String name;
  final String countryCode;
  final String flagEmoji;
  final String currencyCode;
  final String currencySymbol;
  final double inrMultiplier;
  final int safetyFeeInr;
  final String safetyFeeFormatted;

  const RegionConfig({
    required this.region,
    required this.name,
    required this.countryCode,
    required this.flagEmoji,
    required this.currencyCode,
    required this.currencySymbol,
    required this.inrMultiplier,
    required this.safetyFeeInr,
    required this.safetyFeeFormatted,
  });
}

class AppState {
  static final ValueNotifier<bool> isDarkModeNotifier = ValueNotifier<bool>(false);

  static final ValueNotifier<String> currentLocationNotifier =
      ValueNotifier<String>('5 km Hyperlocal Zone (Gwalior Central)');

  static final ValueNotifier<AppRole> currentRoleNotifier =
      ValueNotifier<AppRole>(AppRole.customer);

  static final ValueNotifier<AppLanguage> currentLanguageNotifier =
      ValueNotifier<AppLanguage>(AppLanguage.hinglish);

  // --------------------------------------------------------------------------
  // GLOBAL REGION & CURRENCY ENGINE
  // --------------------------------------------------------------------------
  static final Map<AppRegion, RegionConfig> regionConfigs = {
    AppRegion.india: const RegionConfig(
      region: AppRegion.india,
      name: 'India (Bharat)',
      countryCode: 'IN',
      flagEmoji: '🇮🇳',
      currencyCode: 'INR',
      currencySymbol: '₹',
      inrMultiplier: 1.0,
      safetyFeeInr: 19,
      safetyFeeFormatted: '₹19',
    ),
    AppRegion.usa: const RegionConfig(
      region: AppRegion.usa,
      name: 'United States',
      countryCode: 'US',
      flagEmoji: '🇺🇸',
      currencyCode: 'USD',
      currencySymbol: r'$',
      inrMultiplier: 0.015,
      safetyFeeInr: 140, // converts to ~$2.00
      safetyFeeFormatted: r'$2.00',
    ),
    AppRegion.uae: const RegionConfig(
      region: AppRegion.uae,
      name: 'United Arab Emirates',
      countryCode: 'AE',
      flagEmoji: '🇦🇪',
      currencyCode: 'AED',
      currencySymbol: 'AED ',
      inrMultiplier: 0.055,
      safetyFeeInr: 150, // converts to ~AED 8
      safetyFeeFormatted: 'AED 8',
    ),
    AppRegion.uk: const RegionConfig(
      region: AppRegion.uk,
      name: 'United Kingdom',
      countryCode: 'GB',
      flagEmoji: '🇬🇧',
      currencyCode: 'GBP',
      currencySymbol: '£',
      inrMultiplier: 0.012,
      safetyFeeInr: 165, // converts to ~£2.00
      safetyFeeFormatted: '£2.00',
    ),
  };

  static final ValueNotifier<AppRegion> currentRegionNotifier =
      ValueNotifier<AppRegion>(AppRegion.india);

  static AppRegion get currentRegion => currentRegionNotifier.value;

  static RegionConfig get currentRegionConfig =>
      regionConfigs[currentRegionNotifier.value] ?? regionConfigs[AppRegion.india]!;

  static void setRegion(AppRegion newRegion) {
    currentRegionNotifier.value = newRegion;
  }

  static void toggleTheme() {
    isDarkModeNotifier.value = !isDarkModeNotifier.value;
  }

  static void setLocation(String newLocation) {
    currentLocationNotifier.value = newLocation;
  }

  static void setRole(AppRole role) {
    currentRoleNotifier.value = role;
  }

  static void toggleLanguage() {
    if (currentLanguageNotifier.value == AppLanguage.english) {
      currentLanguageNotifier.value = AppLanguage.hinglish;
    } else {
      currentLanguageNotifier.value = AppLanguage.english;
    }
  }

  static bool get isHinglish => currentLanguageNotifier.value == AppLanguage.hinglish;

  // --------------------------------------------------------------------------
  // DYNAMIC CURRENCY & PRICE FORMATTING
  // --------------------------------------------------------------------------
  static String formatCurrency(num inrAmount) {
    final cfg = currentRegionConfig;
    switch (cfg.region) {
      case AppRegion.india:
        return '₹${inrAmount.round()}';
      case AppRegion.usa:
        final val = (inrAmount * cfg.inrMultiplier).clamp(1.5, 999999.0);
        return val >= 500 ? r'$' + val.round().toString() : r'$' + val.toStringAsFixed(2);
      case AppRegion.uae:
        final val = (inrAmount * cfg.inrMultiplier).clamp(5.0, 999999.0);
        return 'AED ${val.round()}';
      case AppRegion.uk:
        final val = (inrAmount * cfg.inrMultiplier).clamp(1.5, 999999.0);
        return val >= 500 ? '£${val.round()}' : '£${val.toStringAsFixed(2)}';
    }
  }

  static String get safetyFeeText => currentRegionConfig.safetyFeeFormatted;

  // --------------------------------------------------------------------------
  // DYNAMIC SERVICE NAME ADAPTATION (GLOBAL VS BHARAT LOCAL)
  // --------------------------------------------------------------------------
  static String getLocalizedServiceName(String rawName) {
    final r = currentRegionNotifier.value;
    final lower = rawName.trim().toLowerCase();

    if (r == AppRegion.india) {
      return rawName; // Keep genuine local Gwalior / Indian names
    }

    if (r == AppRegion.usa) {
      if (lower.contains('plumber')) return 'Licensed Master Plumber';
      if (lower.contains('electrician')) return 'Certified Electrician';
      if (lower.contains('labour') || lower.contains('mistri')) return 'Day Laborer / Handyman';
      if (lower.contains('cleaner') || lower.contains('cleaning')) return 'Rapid House Cleaning';
      if (lower.contains('maid')) return 'Professional Housekeeper';
      if (lower.contains('cook')) return 'Private Chef / Meal Prep';
      if (lower.contains('babysitter')) return 'Certified Nanny';
      if (lower.contains('elderly')) return 'Senior Companion Care';
      if (lower.contains('civil') || lower.contains('engineer')) return 'Structural / Civil Engineer';
      if (lower.contains('interior') || lower.contains('designer')) return 'Interior Architectural Designer';
      if (lower.contains('turnkey') || lower.contains('contractor')) return 'General Contractor';
      return rawName;
    }

    if (r == AppRegion.uae) {
      if (lower.contains('plumber')) return 'Plumbing & Sanitary Tech';
      if (lower.contains('electrician')) return 'DEWA Certified Electrician';
      if (lower.contains('labour') || lower.contains('mistri')) return 'General Maintenance Handyman';
      if (lower.contains('cleaner') || lower.contains('cleaning')) return 'Villa & Apt Deep Cleaning';
      if (lower.contains('maid')) return 'Verified Maid (Full/Part Time)';
      if (lower.contains('cook')) return 'Gourmet / Home Chef';
      if (lower.contains('babysitter')) return 'Childcare Specialist';
      if (lower.contains('elderly')) return 'Home Health Assistant';
      if (lower.contains('civil') || lower.contains('engineer')) return 'Consulting Civil Engineer';
      if (lower.contains('interior') || lower.contains('designer')) return 'Luxury Interior Designer';
      if (lower.contains('turnkey') || lower.contains('contractor')) return 'Fit-Out & Contracting Partner';
      return rawName;
    }

    if (r == AppRegion.uk) {
      if (lower.contains('plumber')) return 'Gas Safe / Master Plumber';
      if (lower.contains('electrician')) return 'NICEIC Approved Electrician';
      if (lower.contains('labour') || lower.contains('mistri')) return 'Tradesperson / Handyman';
      if (lower.contains('cleaner') || lower.contains('cleaning')) return 'Domestic Deep Cleaner';
      if (lower.contains('maid')) return 'Housekeeper & Domestic Help';
      if (lower.contains('cook')) return 'Private Domestic Cook';
      if (lower.contains('babysitter')) return 'Qualified Nanny / Au Pair';
      if (lower.contains('elderly')) return 'Domiciliary Carer';
      if (lower.contains('civil') || lower.contains('engineer')) return 'Chartered Civil Engineer';
      if (lower.contains('interior') || lower.contains('designer')) return 'Interior Architect';
      if (lower.contains('turnkey') || lower.contains('contractor')) return 'Design & Build Contractor';
      return rawName;
    }

    return rawName;
  }
}
