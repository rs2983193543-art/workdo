import 'package:flutter/material.dart';
import 'package:workdo/models/daily_worker_model.dart';
import 'package:workdo/models/instant_job_model.dart';
import 'package:workdo/models/kyc_model.dart';
import 'package:workdo/models/lead_credit_model.dart';
import 'package:workdo/models/material_item_model.dart';
import 'package:workdo/models/partner_pass_model.dart';
import 'package:workdo/models/payment_transaction_model.dart';
import 'package:workdo/models/pro_project_model.dart';
import 'package:workdo/models/worker_model.dart';

class WorkDoSyncService extends ChangeNotifier {
  static final WorkDoSyncService _instance = WorkDoSyncService._internal();
  factory WorkDoSyncService() => _instance;
  WorkDoSyncService._internal();

  // --------------------------------------------------------------------------
  // WORKER PARTNER STATE & ZERO-COMMISSION PASS
  // --------------------------------------------------------------------------
  WorkerModel currentPartner = const WorkerModel(
    id: 'WK-GWL-108',
    name: 'Rameshwar Sharma',
    phone: '+91 98262 99887',
    trade: 'Plumber & Sanitary Specialist',
    experienceYears: 8,
    gwaliorArea: 'Lashkar & MITS Area',
    isVerified: true,
    isOnline: true,
    rating: 4.88,
    completedJobs: 542,
    vehicleNumber: 'MP 07 EB 4521',
  );

  WorkerModel get partnerWorker => currentPartner;

  bool isPartnerOnline = true;
  bool isDailyPassActive = true;
  String passValidity = 'Active (Expires in 18 hrs)';
  int partnerTodayEarnings = 1850;
  int partnerCompletedJobs = 4;

  late PartnerPassSubscription activePartnerPass = PartnerPassSubscription(
    id: 'PASS-GWL-904',
    type: PartnerPassType.daily,
    title: 'Daily Zero-Commission Pass',
    priceInr: 19,
    validityHours: 24,
    activatedAt: DateTime.now().subtract(const Duration(hours: 5, minutes: 18)),
    expiresAt: DateTime.now().add(const Duration(hours: 18, minutes: 42)),
    paymentMethod: 'UPI (GPay AutoPay)',
    paymentTxnId: 'TXN-PASS-8812',
    benefitHighlight: 'Unlimited orders in Gwalior 5km zone • 0% Platform cut',
  );

  final List<PartnerPassSubscription> partnerPassHistory = [
    PartnerPassSubscription(
      id: 'PASS-GWL-904',
      type: PartnerPassType.daily,
      title: 'Daily Zero-Commission Pass',
      priceInr: 19,
      validityHours: 24,
      activatedAt: DateTime.now().subtract(const Duration(hours: 5, minutes: 18)),
      expiresAt: DateTime.now().add(const Duration(hours: 18, minutes: 42)),
      paymentMethod: 'UPI (GPay)',
      paymentTxnId: 'TXN-PASS-8812',
      benefitHighlight: 'Unlimited orders • 0% cut',
    ),
    PartnerPassSubscription(
      id: 'PASS-GWL-891',
      type: PartnerPassType.daily,
      title: 'Daily Zero-Commission Pass',
      priceInr: 19,
      validityHours: 24,
      activatedAt: DateTime.now().subtract(const Duration(days: 1, hours: 4)),
      expiresAt: DateTime.now().subtract(const Duration(hours: 4)),
      paymentMethod: 'Razorpay (PhonePe UPI)',
      paymentTxnId: 'pay_99214A891',
      isActive: false,
      benefitHighlight: 'Completed 6 jobs yesterday',
    ),
    PartnerPassSubscription(
      id: 'PASS-GWL-760',
      type: PartnerPassType.monthly,
      title: 'Monthly Super Pass',
      priceInr: 299,
      validityHours: 720,
      activatedAt: DateTime.now().subtract(const Duration(days: 31)),
      expiresAt: DateTime.now().subtract(const Duration(days: 1)),
      paymentMethod: 'Razorpay UPI AutoPay',
      paymentTxnId: 'sub_rzp_99412',
      isActive: false,
      benefitHighlight: 'Saved ₹271 on daily passes + Priority Radar',
    ),
  ];

  void togglePartnerOnline() {
    isPartnerOnline = !isPartnerOnline;
    notifyListeners();
  }

  void activateDailyPass() {
    isDailyPassActive = true;
    passValidity = 'Active (24 Hours Unlimited)';
    notifyListeners();
  }

  void purchasePartnerPass(PartnerPassType type, PaymentMethod paymentMethod) {
    final now = DateTime.now();
    final isDaily = type == PartnerPassType.daily;
    final validityHours = isDaily ? 24 : 720;
    final price = isDaily ? 19 : 299;
    final title = isDaily ? 'Daily Zero-Commission Pass' : 'Monthly Super Pass';
    final highlight = isDaily
        ? 'Unlimited orders in Gwalior 5km zone • 0% Platform cut'
        : 'Priority Radar + Top Placement + 48% Savings for 30 Days';

    final txnId = 'TXN-PASS-${now.millisecondsSinceEpoch.toString().substring(7)}';

    activePartnerPass = PartnerPassSubscription(
      id: 'PASS-GWL-${now.millisecondsSinceEpoch.toString().substring(8)}',
      type: type,
      title: title,
      priceInr: price,
      validityHours: validityHours,
      activatedAt: now,
      expiresAt: now.add(Duration(hours: validityHours)),
      paymentMethod: paymentMethod.displayName,
      paymentTxnId: txnId,
      benefitHighlight: highlight,
    );

    partnerPassHistory.insert(0, activePartnerPass);
    isDailyPassActive = true;
    passValidity = 'Active (${activePartnerPass.formattedRemaining})';
    totalWorkerPassesRevenue += price;
    totalGmv += price;

    recordPaymentTransaction(PaymentTransactionModel(
      id: txnId,
      orderId: activePartnerPass.id,
      customerName: currentPartner.name,
      customerPhone: currentPartner.phone,
      serviceTitle: title,
      gwaliorAddress: currentPartner.gwaliorArea,
      totalAmount: price,
      hardwareHubAmount: 0,
      platformFee: price,
      workerLabourAmount: 0,
      paymentMethod: paymentMethod,
      paymentStatus: PaymentStatus.success,
      settlementStatus: SettlementStatus.settled,
      gatewayPaymentId: 'pay_${now.millisecondsSinceEpoch.toString().substring(6)}',
      invoiceNumber: 'INV-PASS-2026-${now.millisecondsSinceEpoch.toString().substring(7)}',
      cgstAmount: (price * 0.09).round(),
      sgstAmount: (price * 0.09).round(),
      createdAt: now,
    ));

    notifyListeners();
  }

  // --------------------------------------------------------------------------
  // PAYMENTS & SETTLEMENTS LEDGER
  // --------------------------------------------------------------------------
  late final List<PaymentTransactionModel> paymentTransactions = [
    PaymentTransactionModel(
      id: 'TXN-884920',
      orderId: 'ORD-INST-7841',
      customerName: 'Aditya Sharma',
      serviceTitle: 'Kitchen Sink Tap & CPVC Pipe Burst Repair',
      gwaliorAddress: 'Near MITS College Gate 2, Thatipur, Gwalior',
      totalAmount: 394,
      hardwareHubAmount: 225, // Prepaid to Lashkar Hardware Hub
      platformFee: 19,        // Prepaid WorkDo safety fee
      workerLabourAmount: 150,// Cash/UPI direct to Dharmendra
      paymentMethod: PaymentMethod.upi,
      paymentStatus: PaymentStatus.success,
      settlementStatus: SettlementStatus.pendingEscrow,
      gatewayPaymentId: 'UPI/502910384812',
      invoiceNumber: 'INV-WD-2026-9041',
      cgstAmount: 2,
      sgstAmount: 2,
      createdAt: DateTime.now().subtract(const Duration(minutes: 18)),
    ),
    PaymentTransactionModel(
      id: 'TXN-884918',
      orderId: 'ORD-TRL-901',
      customerName: 'Pooja Agarwal',
      serviceTitle: '3-Day Maid & Cook Trial Placement',
      gwaliorAddress: 'Govindpuri Main Road, Gwalior',
      totalAmount: 199,
      hardwareHubAmount: 0,
      platformFee: 99,
      workerLabourAmount: 100,
      paymentMethod: PaymentMethod.razorpay,
      paymentStatus: PaymentStatus.success,
      settlementStatus: SettlementStatus.settled,
      gatewayPaymentId: 'pay_Nq991048Af92',
      invoiceNumber: 'INV-WD-2026-9038',
      cgstAmount: 9,
      sgstAmount: 9,
      createdAt: DateTime.now().subtract(const Duration(hours: 2, minutes: 14)),
    ),
    PaymentTransactionModel(
      id: 'TXN-884915',
      orderId: 'ORD-PRO-442',
      customerName: 'Dr. Vikrant Tomar',
      serviceTitle: 'Structural Design & Architectural Consultation (1800 sq ft)',
      gwaliorAddress: 'City Centre Extension, Gwalior',
      totalAmount: 1500,
      hardwareHubAmount: 0,
      platformFee: 200,
      workerLabourAmount: 1300,
      paymentMethod: PaymentMethod.razorpay,
      paymentStatus: PaymentStatus.success,
      settlementStatus: SettlementStatus.settled,
      gatewayPaymentId: 'pay_Nq840194Bx71',
      invoiceNumber: 'INV-WD-2026-9031',
      cgstAmount: 18,
      sgstAmount: 18,
      createdAt: DateTime.now().subtract(const Duration(hours: 5, minutes: 40)),
    ),
    PaymentTransactionModel(
      id: 'TXN-884909',
      orderId: 'ORD-MAT-802',
      customerName: 'Shyam Sundar Bansal',
      serviceTitle: 'Berger Paint 20L + Brushes Delivery to Site',
      gwaliorAddress: 'Lashkar Sarafa, Gwalior',
      totalAmount: 3820,
      hardwareHubAmount: 3400,
      platformFee: 420,
      workerLabourAmount: 0,
      paymentMethod: PaymentMethod.upi,
      paymentStatus: PaymentStatus.success,
      settlementStatus: SettlementStatus.settled,
      gatewayPaymentId: 'UPI/502904819204',
      invoiceNumber: 'INV-WD-2026-9018',
      cgstAmount: 38,
      sgstAmount: 38,
      createdAt: DateTime.now().subtract(const Duration(hours: 8, minutes: 10)),
    ),
    PaymentTransactionModel(
      id: 'TXN-884901',
      orderId: 'ORD-GLB-108',
      customerName: 'Emily Watson (NRI Property Care)',
      serviceTitle: 'Deep Sanitization & Aircon Filter Overhaul',
      gwaliorAddress: 'Alkapuri Colony, Gwalior',
      totalAmount: 3200,
      hardwareHubAmount: 0,
      platformFee: 160,
      workerLabourAmount: 3040,
      paymentMethod: PaymentMethod.stripe,
      paymentStatus: PaymentStatus.success,
      settlementStatus: SettlementStatus.settled,
      gatewayPaymentId: 'pi_3MtwL2EZ8190Xy82',
      invoiceNumber: 'INV-WD-2026-8994',
      cgstAmount: 14,
      sgstAmount: 14,
      createdAt: DateTime.now().subtract(const Duration(days: 1, hours: 2)),
    ),
  ];

  void recordPaymentTransaction(PaymentTransactionModel txn) {
    paymentTransactions.insert(0, txn);
    totalGmv += txn.totalAmount.round();
    totalPlatformFeesRevenue += txn.platformFee.round();
    notifyListeners();
  }

  void settleHardwareHubPayout(String txnId) {
    final idx = paymentTransactions.indexWhere((t) => t.id == txnId);
    if (idx != -1) {
      paymentTransactions[idx].settlementStatus = SettlementStatus.settled;
      notifyListeners();
    }
  }

  // --------------------------------------------------------------------------
  // MODE 1: INSTANT JOB BIDDING & REAL-TIME SYNC
  // --------------------------------------------------------------------------
  InstantJobModel? activeInstantJob;

  void createInstantJobRequest({
    required String serviceType,
    required String problemText,
    required int customerOfferPrice,
    int safetyFee = 19,
    String? problemPhotoUrl,
    String voiceTranscript = "Bhaiya bathroom ka pipe phat gaya hai, paani ruk nahi raha. Jaldi aao!",
    String originalTranscript = "Hello, our master bathroom flush pipe has cracked and water is continuously leaking. Please come quickly with plumbing tools!",
    String aiTranslatedTranscript = "नमस्ते भैया, हमारे मास्टर बाथरूम का पाइप फट गया है और पानी लगातार बह रहा है। कृपया प्लंबिंग टूल्स के साथ जल्दी आएं!",
  }) {
    activeInstantJob = InstantJobModel(
      id: 'WD-INST-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
      serviceType: serviceType,
      customerName: 'Aditya Sharma',
      customerPhone: '+91 98260 55443',
      address: 'Near MITS College Gate 2, Gwalior',
      problemText: problemText,
      hasVoiceNote: true,
      voiceTranscript: voiceTranscript,
      originalTranscript: originalTranscript,
      aiTranslatedTranscript: aiTranslatedTranscript,
      customerSpokenLanguage: 'English (Customer)',
      workerPreferredLanguage: 'Hindi (Worker)',
      problemPhotoUrl: problemPhotoUrl,
      baseEstimatedPrice: 150,
      customerOfferPrice: customerOfferPrice,
      safetyFee: safetyFee,
      status: InstantJobStatus.searching,
      securityPin: '4829', // 4-digit PIN for verification
      assignedWorker: currentPartner,
      createdAt: DateTime.now(),
    );
    totalPlatformFeesRevenue += safetyFee;
    notifyListeners();
  }

  void acceptInstantJobByWorker() {
    if (activeInstantJob != null) {
      activeInstantJob!.status = InstantJobStatus.accepted;
      activeInstantJob!.assignedWorker = currentPartner;
      notifyListeners();
    }
  }

  void workerCounterBid(int counterAmount) {
    if (activeInstantJob != null) {
      activeInstantJob!.workerCounterOffer = counterAmount;
      activeInstantJob!.status = InstantJobStatus.counterOffered;
      notifyListeners();
    }
  }

  void customerAcceptCounterBid() {
    if (activeInstantJob != null && activeInstantJob!.workerCounterOffer != null) {
      activeInstantJob!.customerOfferPrice = activeInstantJob!.workerCounterOffer!;
      activeInstantJob!.status = InstantJobStatus.accepted;
      activeInstantJob!.assignedWorker = currentPartner;
      notifyListeners();
    }
  }

  bool verifySecurityPin(String pin) {
    if (activeInstantJob != null && activeInstantJob!.securityPin == pin.trim()) {
      activeInstantJob!.status = InstantJobStatus.inProgress;
      notifyListeners();
      return true;
    }
    return false;
  }

  void completeInstantJob() {
    if (activeInstantJob != null) {
      activeInstantJob!.status = InstantJobStatus.completed;
      partnerTodayEarnings += activeInstantJob!.customerOfferPrice;
      partnerCompletedJobs += 1;
      totalGmv += activeInstantJob!.customerOfferPrice;
      notifyListeners();
    }
  }

  void resetInstantJob() {
    activeInstantJob = null;
    notifyListeners();
  }

  // --------------------------------------------------------------------------
  // MODE 2: DAILY SUBSCRIPTION & TRIAL BOOKINGS
  // --------------------------------------------------------------------------
  final List<DailyWorkerModel> dailyWorkers = [
    const DailyWorkerModel(
      id: 'DW-101',
      name: 'Suman Devi',
      phone: '+91 94251 22334',
      role: 'Home Cook',
      experience: '7 Years Exp',
      rating: 4.9,
      reviewsCount: 164,
      monthlySalary: 3500,
      shiftTiming: 'Morning (7am-11am)',
      householdSizeFit: '3-4 Members',
      specialities: ['North Indian', 'Marwadi Thali', 'Healthy Diet Roti'],
      isAadhaarVerified: true,
      isPoliceVerified: true,
      freeReplacementGuarantee: true,
      languages: ['Hindi', 'Bundelkhandi'],
      distanceKm: 0.8,
      locationArea: 'City Center, Gwalior',
      bio: 'Expert in hygienic homemade vegetarian meals, round rotis, and low-oil diet recipes.',
    ),
    const DailyWorkerModel(
      id: 'DW-102',
      name: 'Sunita Ahirwar',
      phone: '+91 98263 11223',
      role: 'Daily Maid',
      experience: '5 Years Exp',
      rating: 4.8,
      reviewsCount: 118,
      monthlySalary: 2800,
      shiftTiming: 'Morning (7am-11am)',
      householdSizeFit: '3-4 Members',
      specialities: ['Deep Floor Mop', 'Utensils Scrubbing', 'Cloth Drying'],
      isAadhaarVerified: true,
      isPoliceVerified: true,
      freeReplacementGuarantee: true,
      languages: ['Hindi'],
      distanceKm: 1.2,
      locationArea: 'Lashkar, Gwalior',
      bio: 'Punctual, thorough, and trustworthy domestic helper with verified police antecedent report.',
    ),
    const DailyWorkerModel(
      id: 'DW-103',
      name: 'Pooja Kushwah',
      phone: '+91 98264 99881',
      role: 'Babysitter',
      experience: '4 Years Exp',
      rating: 4.95,
      reviewsCount: 82,
      monthlySalary: 5500,
      shiftTiming: 'Full Day (8am-6pm)',
      householdSizeFit: '1-2 Members',
      specialities: ['Toddler Care', 'Healthy Baby Meals', 'Homework Assist'],
      isAadhaarVerified: true,
      isPoliceVerified: true,
      freeReplacementGuarantee: true,
      languages: ['Hindi', 'English'],
      distanceKm: 1.5,
      locationArea: 'Thatipur, Gwalior',
      bio: 'Trained early-childhood caretaker, patient and loving with infants and school-going kids.',
    ),
    const DailyWorkerModel(
      id: 'DW-104',
      name: 'Mohan Lal Sharma',
      phone: '+91 94250 88776',
      role: 'Elderly Care',
      experience: '9 Years Exp',
      rating: 4.9,
      reviewsCount: 94,
      monthlySalary: 6000,
      shiftTiming: 'Full Day (8am-6pm)',
      householdSizeFit: '3-4 Members',
      specialities: ['Mobility Assistance', 'BP/Sugar Logging', 'Medication Timers'],
      isAadhaarVerified: true,
      isPoliceVerified: true,
      freeReplacementGuarantee: true,
      languages: ['Hindi', 'English'],
      distanceKm: 2.1,
      locationArea: 'Morar, Gwalior',
      bio: 'Certified nursing attendant specializing in patient mobility, routine therapy, and elder comfort.',
    ),
    const DailyWorkerModel(
      id: 'DW-105',
      name: 'Kamla Bai',
      phone: '+91 98265 44332',
      role: 'Home Cook',
      experience: '11 Years Exp',
      rating: 4.85,
      reviewsCount: 205,
      monthlySalary: 3800,
      shiftTiming: 'Evening (4pm-8pm)',
      householdSizeFit: '5+ Members',
      specialities: ['Punjabi Dishes', 'South Indian Dosa', 'Evening Snacks'],
      isAadhaarVerified: true,
      isPoliceVerified: true,
      freeReplacementGuarantee: true,
      languages: ['Hindi'],
      distanceKm: 1.8,
      locationArea: 'Maharaj Bada, Gwalior',
      bio: 'Master cook for large family dinners, parties, and daily multi-course meals.',
    ),
  ];

  final List<Map<String, dynamic>> bookedTrials = [
    {
      'id': 'TRL-901',
      'workerName': 'Suman Devi',
      'role': 'Home Cook',
      'trialFee': 199,
      'duration': '3-Day Trial (Starts Tomorrow)',
      'status': 'Confirmed',
      'address': 'MITS Campus, Gwalior',
    },
  ];

  void book3DayTrial(DailyWorkerModel worker) {
    bookedTrials.insert(0, {
      'id': 'TRL-${DateTime.now().millisecondsSinceEpoch.toString().substring(9)}',
      'workerName': worker.name,
      'role': worker.role,
      'trialFee': 199,
      'duration': '3-Day Trial (Starts Tomorrow)',
      'status': 'Confirmed',
      'address': 'Near MITS College, Gwalior',
    });
    pendingTrialBookingsCount += 1;
    totalGmv += 199;
    notifyListeners();
  }

  // --------------------------------------------------------------------------
  // MODE 3: PRO PROJECTS (PORTFOLIOS & RFQ BIDDING)
  // --------------------------------------------------------------------------
  final List<ProPortfolioModel> proPortfolios = [
    const ProPortfolioModel(
      id: 'PRO-201',
      name: 'Er. Rajesh Kushwah',
      firmName: 'Kushwah Structural & Civil Labs',
      category: 'Civil Engineer',
      rateMetric: '₹85 / sq.ft Planning',
      rating: 4.92,
      completedProjects: 44,
      experienceYears: 14,
      gwaliorArea: 'City Center, Gwalior',
      description:
          'Chartered Structural Engineer and Municipal Approved Valuer. Expertise in earthquake-resistant RCC frame designs, GDA map approvals, and structural audits.',
      highlights: ['MITS Gwalior Alum (B.Tech)', 'GDA Approved Chartered Engineer', 'Soil & Concrete Testing Lab'],
      portfolioProjects: [
        {'title': '4BHK Duplex Villa Structure', 'type': 'Civil RCC Design', 'duration': '6 Months'},
        {'title': 'Commercial Complex G+4', 'type': 'Structural Audit & Approval', 'duration': '12 Months'},
      ],
      clientReviews: [
        {'client': 'Sunil Tomar (City Center)', 'comment': 'Flawless steel reinforcement design and GDA sanctioning done in 10 days.', 'stars': '5'},
      ],
    ),
    const ProPortfolioModel(
      id: 'PRO-202',
      name: 'Ar. Sneha Bhargava',
      firmName: 'Aura Living Interior Studio',
      category: 'Home/Interior Designer',
      rateMetric: '₹120 / sq.ft Design & 3D',
      rating: 4.95,
      completedProjects: 38,
      experienceYears: 9,
      gwaliorArea: 'Lashkar, Gwalior',
      description:
          'Warm Minimalist & Contemporary home transformations. Specialized in space-saving modular kitchens, ambient lighting, and bespoke veneer woodwork.',
      highlights: ['3D Photorealistic VR walkthroughs', 'Turnkey Execution Guarantee', '10-Year Hardware Warranty'],
      portfolioProjects: [
        {'title': 'Modern 3BHK Apartment Makeover', 'type': 'Full Interior', 'duration': '45 Days'},
        {'title': 'Open Island Kitchen & Dining', 'type': 'Modular Interior', 'duration': '20 Days'},
      ],
      clientReviews: [
        {'client': 'Dr. Alok Saxena (Alkapuri)', 'comment': 'Transformed our ancestral home into a luxury haven while keeping budget tight.', 'stars': '5'},
      ],
    ),
    const ProPortfolioModel(
      id: 'PRO-203',
      name: 'Mukesh Thekedar',
      firmName: 'Gwalior Royal Painters & Waterproofing',
      category: 'House Painter',
      rateMetric: '₹18 / sq.ft (Putty + 2 Coats)',
      rating: 4.84,
      completedProjects: 86,
      experienceYears: 16,
      gwaliorArea: 'Morar & Thatipur',
      description:
          'Asian Paints & Dulux authorized applicator. Heavy-duty roof elastomeric waterproofing, Italian texture finishes, and dustless mechanized sanding.',
      highlights: ['Mechanized Airless Sprayers', '5-Year Seepage Guarantee', 'Eco-friendly Low VOC Paints'],
      portfolioProjects: [
        {'title': 'Exterior Elastomeric Waterproofing', 'type': 'Villa Painting', 'duration': '14 Days'},
        {'title': 'Velvet Metallic Accent Walls', 'type': 'Living Room Decor', 'duration': '4 Days'},
      ],
      clientReviews: [
        {'client': 'Vivek Rawat (Thatipur)', 'comment': 'Clean work with plastic sheets covering every furniture piece. No mess left.', 'stars': '5'},
      ],
    ),
    const ProPortfolioModel(
      id: 'PRO-204',
      name: 'Rameshwar Gurjar',
      firmName: 'Shri Ram Constructions & Contractors',
      category: 'Building Contractor',
      rateMetric: '₹1,450 / sq.ft Turnkey with Material',
      rating: 4.89,
      completedProjects: 52,
      experienceYears: 20,
      gwaliorArea: 'Maharaj Bada & Hazira',
      description:
          'A to Z turnkey home construction. Branded UltraTech cement, Kamdhenu TMT sariya, and experienced team of 30+ mistris and helpers.',
      highlights: ['Material Quality Guarantee', 'Fixed Price No Escalation Clause', 'Weekly Milestone CCTV Tracking'],
      portfolioProjects: [
        {'title': 'Turnkey 2000 sq.ft 3-Storey Home', 'type': 'Full Construction', 'duration': '9 Months'},
        {'title': 'Boundary Wall & RCC Roof Slab', 'type': 'Masonry Project', 'duration': '25 Days'},
      ],
      clientReviews: [
        {'client': 'Nitin Sharma (Deen Dayal Nagar)', 'comment': 'Delivered 2 weeks before the promised deadline. Zero cost overrun.', 'stars': '5'},
      ],
    ),
  ];

  final List<ProjectRFQModel> projectRFQs = [
    ProjectRFQModel(
      id: 'RFQ-801',
      projectTitle: '1200 sq.ft 2BHK Complete Interior & Kitchen Renovation',
      category: 'Home/Interior Designer',
      plotAreaSqFt: 1200,
      budgetRange: '₹3.5 Lakh - ₹5 Lakh',
      timeline: '45 Days',
      location: 'City Center, Gwalior',
      postedAt: DateTime.now().subtract(const Duration(days: 2)),
      status: '3 Quotes Received',
      receivedQuotes: [
        {
          'proName': 'Ar. Sneha Bhargava',
          'firm': 'Aura Living',
          'bidAmount': '₹4,10,000',
          'timeline': '40 Days',
          'inclusions': 'Modular Kitchen (Marine Ply), TV Unit, False Ceiling, LED Lighting',
        },
        {
          'proName': 'Er. Rajesh Kushwah',
          'firm': 'Kushwah Infra',
          'bidAmount': '₹3,85,000',
          'timeline': '45 Days',
          'inclusions': 'Complete civil modifications, kitchen slab, electrical rewiring',
        },
      ],
    ),
  ];

  void submitProjectRFQ({
    required String projectTitle,
    required String category,
    required int plotAreaSqFt,
    required String budgetRange,
    required String timeline,
    required String location,
  }) {
    projectRFQs.insert(
      0,
      ProjectRFQModel(
        id: 'RFQ-${DateTime.now().millisecondsSinceEpoch.toString().substring(9)}',
        projectTitle: projectTitle,
        category: category,
        plotAreaSqFt: plotAreaSqFt,
        budgetRange: budgetRange,
        timeline: timeline,
        location: location,
        postedAt: DateTime.now(),
        status: 'Active Bidding (2 Pros Viewing)',
        receivedQuotes: [
          {
            'proName': 'Er. Rajesh Kushwah',
            'firm': 'Kushwah Infra Solutions',
            'bidAmount': '₹${(plotAreaSqFt * 280)} Estimated',
            'timeline': timeline,
            'inclusions': 'Architectural consultation, material estimate & on-site inspection',
          },
        ],
      ),
    );
    notifyListeners();
  }

  // --------------------------------------------------------------------------
  // ADMIN HQ METRICS & KYC QUEUE
  // --------------------------------------------------------------------------
  int activeWorkersOnlineCount = 42;
  int pendingTrialBookingsCount = 3;
  int totalGmv = 98450;
  int subscriptionRevenue = 14250;

  // --------------------------------------------------------------------------
  // BUILT-IN MONETIZATION ENGINE & REVENUE STREAMS
  // --------------------------------------------------------------------------
  int totalWorkerPassesRevenue = 14250;      // Stream 1: Worker 0% Daily Passes (950 x ₹15)
  int totalPlatformFeesRevenue = 6460;       // Stream 2: Customer Safety & Platform Fees (340 x ₹19)
  int totalTrialPlacementsRevenue = 5940;    // Stream 3: Daily Staff 3-Day Trial Placements (60 x ₹99)
  int totalProLeadCreditsRevenue = 18450;    // Stream 4: Pro Lead Credits & Boost Purchases
  int totalMaterialAffiliatesRevenue = 4820; // Stream 5: 10% Affiliate Commission on In-Job Hardware Sales

  int get totalWorkDoNetProfit =>
      totalWorkerPassesRevenue +
      totalPlatformFeesRevenue +
      totalTrialPlacementsRevenue +
      totalProLeadCreditsRevenue +
      totalMaterialAffiliatesRevenue;

  // Pro Partner Lead Balance & Boost State
  int proLeadCreditsBalance = 12;
  bool isProProfileBoosted = true;

  final List<LeadCreditPack> leadCreditPacks = const [
    LeadCreditPack(
      id: 'LCP-STARTER',
      title: 'Starter Pack',
      leadCredits: 5,
      priceInr: 499,
      description: 'Ideal for solo engineers & interior freelancers.',
    ),
    LeadCreditPack(
      id: 'LCP-GROWTH',
      title: 'Growth Accelerator',
      leadCredits: 15,
      priceInr: 1299,
      description: 'Most popular among Gwalior contractors. Includes 1 free boost.',
      isPopular: true,
      bonusBadge: 'SAVE 20% + 1 FREE BOOST',
    ),
    LeadCreditPack(
      id: 'LCP-ENTERPRISE',
      title: 'Enterprise Unlimited',
      leadCredits: 40,
      priceInr: 2999,
      description: 'For turnkey architectural firms. Top placement for 30 days.',
      bonusBadge: 'SAVE 40% + TOP #1 BADGE',
    ),
  ];

  void buyProLeadPack(LeadCreditPack pack) {
    proLeadCreditsBalance += pack.leadCredits;
    totalProLeadCreditsRevenue += pack.priceInr;
    totalGmv += pack.priceInr;
    notifyListeners();
  }

  void toggleProProfileBoost() {
    if (!isProProfileBoosted) {
      if (proLeadCreditsBalance >= 2) {
        proLeadCreditsBalance -= 2;
        isProProfileBoosted = true;
      } else {
        totalProLeadCreditsRevenue += 299;
        totalGmv += 299;
        isProProfileBoosted = true;
      }
    } else {
      isProProfileBoosted = false;
    }
    notifyListeners();
  }

  // --------------------------------------------------------------------------
  // IN-JOB HARDWARE & PAINT MATERIAL STORE
  // --------------------------------------------------------------------------
  final List<MaterialStoreItem> materialCatalog = const [
    MaterialStoreItem(
      id: 'MAT-PL-01',
      name: '0.5" CPVC Heavy Pipe (10 ft)',
      category: 'Plumbing',
      priceInr: 280,
      unit: 'Piece',
      icon: Icons.plumbing_rounded,
      brand: 'Astral Pipes',
      partnerStoreName: 'Gwalior Sanitary & Hardware, Lashkar',
    ),
    MaterialStoreItem(
      id: 'MAT-PL-02',
      name: 'Brass Ball Valve 0.5" Heavy Duty',
      category: 'Plumbing',
      priceInr: 195,
      unit: 'Piece',
      icon: Icons.water_drop_rounded,
      brand: 'Jaquar Hardware',
      partnerStoreName: 'Gwalior Sanitary & Hardware, Lashkar',
    ),
    MaterialStoreItem(
      id: 'MAT-PL-03',
      name: 'Teflon Thread Seal Tape (Pack of 3)',
      category: 'Plumbing',
      priceInr: 45,
      unit: 'Pack',
      icon: Icons.handyman_rounded,
      brand: 'Champion Seal',
      partnerStoreName: 'Shree Ram Hardware, Morar',
    ),
    MaterialStoreItem(
      id: 'MAT-EL-01',
      name: 'Havells 16A Modular Switch & Socket',
      category: 'Electrical',
      priceInr: 165,
      unit: 'Set',
      icon: Icons.power_rounded,
      brand: 'Havells India',
      partnerStoreName: 'City Center Electricals, Thatipur',
    ),
    MaterialStoreItem(
      id: 'MAT-EL-02',
      name: 'Polycab 1.5 sq mm FR Wire (10m Roll)',
      category: 'Electrical',
      priceInr: 340,
      unit: 'Roll',
      icon: Icons.cable_rounded,
      brand: 'Polycab',
      partnerStoreName: 'City Center Electricals, Thatipur',
    ),
    MaterialStoreItem(
      id: 'MAT-EL-03',
      name: 'Anchor 32A Double Pole MCB Breaker',
      category: 'Electrical',
      priceInr: 290,
      unit: 'Piece',
      icon: Icons.electrical_services_rounded,
      brand: 'Anchor Panasonic',
      partnerStoreName: 'City Center Electricals, Thatipur',
    ),
    MaterialStoreItem(
      id: 'MAT-PT-01',
      name: 'Asian Paints Royal Shyne 1L (White)',
      category: 'Paints',
      priceInr: 520,
      unit: 'Can',
      icon: Icons.format_paint_rounded,
      brand: 'Asian Paints',
      partnerStoreName: 'Krishna Paint & Hardware, Phoolbagh',
    ),
    MaterialStoreItem(
      id: 'MAT-PT-02',
      name: 'Premium 9" Paint Roller & Brush Kit',
      category: 'Paints',
      priceInr: 180,
      unit: 'Kit',
      icon: Icons.brush_rounded,
      brand: 'Berger Tools',
      partnerStoreName: 'Krishna Paint & Hardware, Phoolbagh',
    ),
    MaterialStoreItem(
      id: 'MAT-HW-01',
      name: 'M-Seal Super Epoxy Steel Putty (100g)',
      category: 'Hardware',
      priceInr: 40,
      unit: 'Pack',
      icon: Icons.build_circle_rounded,
      brand: 'Pidilite',
      partnerStoreName: 'Shree Ram Hardware, Morar',
    ),
  ];

  final List<MaterialOrderModel> materialOrders = [
    MaterialOrderModel(
      id: 'MAT-ORD-901',
      jobId: 'WD-INST-4829',
      itemName: '0.5" CPVC Heavy Pipe (10 ft)',
      brand: 'Astral Pipes',
      quantity: 1,
      unitPriceInr: 280,
      totalCostInr: 280,
      affiliateCommissionInr: 28,
      partnerStoreName: 'Gwalior Sanitary & Hardware, Lashkar',
      requestedByRole: 'Partner (Rameshwar Sharma)',
      status: 'Delivered to Site',
      orderedAt: DateTime.now().subtract(const Duration(minutes: 25)),
    ),
    MaterialOrderModel(
      id: 'MAT-ORD-902',
      jobId: 'WD-INST-4829',
      itemName: 'Teflon Thread Seal Tape (Pack of 3)',
      brand: 'Champion Seal',
      quantity: 1,
      unitPriceInr: 45,
      totalCostInr: 45,
      affiliateCommissionInr: 5,
      partnerStoreName: 'Shree Ram Hardware, Morar',
      requestedByRole: 'Partner (Rameshwar Sharma)',
      status: 'Delivered to Site',
      orderedAt: DateTime.now().subtract(const Duration(minutes: 20)),
    ),
  ];

  void orderMaterial({
    required MaterialStoreItem item,
    required int quantity,
    required String requestedByRole,
  }) {
    final totalCost = item.priceInr * quantity;
    final commission = (totalCost * 0.10).round();
    final newOrder = MaterialOrderModel(
      id: 'MAT-ORD-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
      jobId: activeInstantJob?.id ?? 'WD-INST-LIVE',
      itemName: item.name,
      brand: item.brand,
      quantity: quantity,
      unitPriceInr: item.priceInr,
      totalCostInr: totalCost,
      affiliateCommissionInr: commission,
      partnerStoreName: item.partnerStoreName,
      requestedByRole: requestedByRole,
      status: 'Dispatched (10 min delivery)',
      orderedAt: DateTime.now(),
    );

    materialOrders.insert(0, newOrder);
    if (activeInstantJob != null) {
      activeInstantJob!.materialOrders.insert(0, newOrder);
    }
    totalMaterialAffiliatesRevenue += commission;
    totalGmv += totalCost;
    notifyListeners();
  }

  final List<KycApplicationModel> kycApplications = [
    KycApplicationModel(
      id: 'KYC-501',
      workerName: 'Dharmendra Yadav',
      phone: '+91 98267 11445',
      trade: 'Master Mason (Mistri)',
      aadhaarNumber: '6743 2891 4452',
      experienceYears: 11,
      gwaliorArea: 'Hazira, Gwalior',
      voiceIntroText: 'Namaskar sir, main 11 saal se Gwalior me mistri ka kaam karta hoon. Har tarah ka plasters aur chhat dhalai janta hoon.',
      status: KycStatus.pending,
      submittedAt: DateTime.now().subtract(const Duration(hours: 4)),
    ),
    KycApplicationModel(
      id: 'KYC-502',
      workerName: 'Radha Bai',
      phone: '+91 94254 33221',
      trade: 'Daily Maid & Cook',
      aadhaarNumber: '8921 5562 1093',
      experienceYears: 6,
      gwaliorArea: 'Morar, Gwalior',
      voiceIntroText: 'Main safaai aur khana dono banati hoon. Police verification card bana hua hai mera.',
      status: KycStatus.pending,
      submittedAt: DateTime.now().subtract(const Duration(hours: 1)),
    ),
    KycApplicationModel(
      id: 'KYC-503',
      workerName: 'Arjun Baghel',
      phone: '+91 98268 77665',
      trade: 'Electrician',
      aadhaarNumber: '4412 8839 9021',
      experienceYears: 4,
      gwaliorArea: 'Lashkar, Gwalior',
      voiceIntroText: 'ITI electrician diploma pass. Inverter, motor aur switchboard repair.',
      status: KycStatus.approved,
      submittedAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];

  void approveKyc(String id) {
    final app = kycApplications.firstWhere((k) => k.id == id);
    app.status = KycStatus.approved;
    activeWorkersOnlineCount += 1;
    notifyListeners();
  }

  void rejectKyc(String id) {
    final app = kycApplications.firstWhere((k) => k.id == id);
    app.status = KycStatus.rejected;
    notifyListeners();
  }

  void submitNewWorkerKyc({
    required String name,
    required String phone,
    required String trade,
    required String aadhaar,
    required int exp,
    required String area,
    required String voiceIntro,
  }) {
    kycApplications.insert(
      0,
      KycApplicationModel(
        id: 'KYC-${DateTime.now().millisecondsSinceEpoch.toString().substring(9)}',
        workerName: name,
        phone: phone,
        trade: trade,
        aadhaarNumber: aadhaar,
        experienceYears: exp,
        gwaliorArea: area,
        voiceIntroText: voiceIntro,
        status: KycStatus.pending,
        submittedAt: DateTime.now(),
      ),
    );
    notifyListeners();
  }
}
