import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:syncboard/model/stroke.dart';

abstract class BoardEvent extends Equatable {
  const BoardEvent();

  @override
  List<Object?> get props => [];
}

class UndoTapped extends BoardEvent {}
class RedoTapped extends BoardEvent {}

// Triggered when the app opens to load SQLite data
class LoadBoard extends BoardEvent {}

// Triggered when a finger touches the screen
class StrokeStarted extends BoardEvent {
  final Offset position;
  const StrokeStarted(this.position);

  @override
  List<Object> get props => [position];
}

// Triggered when the finger drags
class StrokeUpdated extends BoardEvent {
  final Offset position;
  const StrokeUpdated(this.position);

  @override
  List<Object> get props => [position];
}

// Triggered when the finger lifts
class StrokeEnded extends BoardEvent {}

class ColorChanged extends BoardEvent {
  final Color color;
  const ColorChanged(this.color);

  @override
  List<Object> get props => [color];
}

class WidthChanged extends BoardEvent {
  final double width;
  const WidthChanged(this.width);

  @override
  List<Object> get props => [width];
}

class BoardCleared extends BoardEvent {}

// Triggered when the WebSocket receives a drawing from someone else!
class ExternalStrokeReceived extends BoardEvent {
  final Stroke stroke;
  const ExternalStrokeReceived(this.stroke);

  @override
  List<Object> get props => [stroke];
}
class ExternalUndoReceived extends BoardEvent {
  final String strokeId;
  const ExternalUndoReceived(this.strokeId);

  @override
  List<Object> get props => [strokeId];
}