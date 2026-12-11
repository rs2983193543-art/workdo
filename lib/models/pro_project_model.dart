class ProPortfolioModel {
  final String id;
  final String name;
  final String firmName;
  final String category; // 'Civil Engineer', 'Home/Interior Designer', 'House Painter', 'Building Contractor'
  final String rateMetric; // '₹85 / sq.ft' or '₹1,450 / sq.ft Turnkey'
  final double rating;
  final int completedProjects;
  final int experienceYears;
  final String gwaliorArea;
  final String description;
  final List<String> highlights;
  final List<Map<String, String>> portfolioProjects; // {title, type, photoUrl, duration}
  final List<Map<String, String>> clientReviews; // {client, comment, stars}

  const ProPortfolioModel({
    required this.id,
    required this.name,
    required this.firmName,
    required this.category,
    required this.rateMetric,
    required this.rating,
    required this.completedProjects,
    required this.experienceYears,
    required this.gwaliorArea,
    required this.description,
    required this.highlights,
    required this.portfolioProjects,
    required this.clientReviews,
  });
}

class ProjectRFQModel {
  final String id;
  final String projectTitle;
  final String category;
  final int plotAreaSqFt;
  final String budgetRange;
  final String timeline;
  final String location;
  final DateTime postedAt;
  final String status; // 'Active Bidding', '3 Quotes Received', 'Contract Awarded'
  final List<Map<String, dynamic>> receivedQuotes;

  const ProjectRFQModel({
    required this.id,
    required this.projectTitle,
    required this.category,
    required this.plotAreaSqFt,
    required this.budgetRange,
    required this.timeline,
    required this.location,
    required this.postedAt,
    this.status = 'Active Bidding',
    required this.receivedQuotes,
  });
}
