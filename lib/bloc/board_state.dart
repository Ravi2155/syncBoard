import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:syncboard/model/stroke.dart';

enum SyncStatus { synced, syncing, error }

/// Parses `#RRGGBB` / `RRGGBB` into a [Color] (opaque).
Color hexToColor(String hex) {
  var h = hex.replaceFirst('#', '').trim();
  if (h.length == 6) h = 'FF$h';
  return Color(int.parse(h, radix: 16));
}

String colorToHex(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

class BoardState extends Equatable {
  final List<Stroke> allStrokes;
  final Stroke? currentStroke;
  final Color selectedColor;
  final double selectedWidth;
  final List<Stroke> undoStack;
  final String? userId;
  final SyncStatus status;

  const BoardState({
    this.status = SyncStatus.synced,
    this.allStrokes = const [],
    this.undoStack = const [],
    this.currentStroke,
    this.selectedColor = Colors.black,
    this.selectedWidth = 5.0,
    this.userId,
  });

  // The SDE-2 "Clone" method
  BoardState copyWith({
    SyncStatus? status,
    List<Stroke>? allStrokes,
    List<Stroke>? undoStack,
    Stroke? currentStroke,
    Color? selectedColor,
    double? selectedWidth,
    bool clearCurrentStroke = false, // Helper to force currentStroke to null
  }) {
    return BoardState(
      allStrokes: allStrokes ?? this.allStrokes,
      undoStack: undoStack ?? this.undoStack,
      status: status ?? this.status,
      // If clearCurrentStroke is true, force it to null. Otherwise, keep the old one or use the new one.
      currentStroke: clearCurrentStroke ? null : (currentStroke ?? this.currentStroke),
      selectedColor: selectedColor ?? this.selectedColor,
      selectedWidth: selectedWidth ?? this.selectedWidth,
      userId: userId ?? this.userId,
    );
  }

  /// One swatch per distinct [Stroke.userId] on the board (latest stroke wins for hue).
  Map<String, String> get userColors {
    final map = <String, String>{};
    for (final s in allStrokes) {
      map[s.userId] = colorToHex(s.color);
    }
    final keys = map.keys.toList()..sort();
    return {for (final k in keys) k: map[k]!};
  }

  @override
  List<Object?> get props =>
      [allStrokes, undoStack, currentStroke, selectedColor, selectedWidth, userId];
}