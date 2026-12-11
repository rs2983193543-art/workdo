import 'package:flutter/material.dart';

class ServiceModel {
  final String id;
  final String title;
  final String category;
  final IconData icon;
  final Color iconBgColor;
  final double rating;
  final int reviewsCount;
  final int startingPrice;
  final String duration;
  final String description;
  final List<String> inclusions;
  final List<String> whyChoosePoints;
  final String tag;

  const ServiceModel({
    required this.id,
    required this.title,
    required this.category,
    required this.icon,
    required this.iconBgColor,
    required this.rating,
    required this.reviewsCount,
    required this.startingPrice,
    required this.duration,
    required this.description,
    required this.inclusions,
    required this.whyChoosePoints,
    this.tag = 'Popular',
  });
}
