import 'dart:convert';
import 'package:flutter/material.dart';

class Stroke {
  final String id;
  final String userId; // 🚨 NEW: Tracks the owner
  final List<Offset> points;
  final Color color;
  final int timestamp;
  final double width;

  Stroke({
    required this.id, 
    required this.userId, 
    required this.timestamp,
    required this.points, 
    required this.color, 
    required this.width
  });

  // Convert to Map for SQLite and WebSockets
  Map<String, dynamic> toMap() => {
    'id': id,
    'userId': userId,
    'timestamp': timestamp,
    'color': color.value,
    'width': width,
    'points': jsonEncode(points.map((p) => {'dx': p.dx, 'dy': p.dy}).toList()),
  };

  factory Stroke.fromMap(Map<String, dynamic> map) {
    var pointsData = map['points'] is String ? jsonDecode(map['points']) : map['points'];
    return Stroke(
      id: map['id'],
      userId: map['userId'] ?? 'unknown', // Fallback for old data
      color: Color(map['color']),
      timestamp: map['timestamp'] ?? 0,
      width: (map['width'] as num).toDouble(),
      points: (pointsData as List).map((p) => Offset(
        (p['dx'] as num).toDouble(), 
        (p['dy'] as num).toDouble()
      )).toList(),
    );
  }
}