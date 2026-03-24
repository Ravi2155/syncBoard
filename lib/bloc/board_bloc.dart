import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:syncboard/bloc/board_event.dart';
import 'package:syncboard/bloc/board_state.dart';
import 'package:syncboard/helper/database_helper.dart';
import 'package:syncboard/model/stroke.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
// Import your models, DatabaseHelper, events, and states here!

class BoardBloc extends Bloc<BoardEvent, BoardState> {
  late IO.Socket socket;
  String? myUserId;

  BoardBloc() : super(const BoardState()) {
    // 1. Map Events to their logic handlers
    on<LoadBoard>(_onLoadBoard);
    on<StrokeStarted>(_onStrokeStarted);
    on<StrokeUpdated>(_onStrokeUpdated);
    on<StrokeEnded>(_onStrokeEnded);
    on<ColorChanged>(_onColorChanged);
    on<WidthChanged>(_onWidthChanged);
    on<BoardCleared>(_onBoardCleared);
    on<UndoTapped>(_onUndoTapped);
    on<RedoTapped>(_onRedoTapped);
    on<ExternalStrokeReceived>(_onExternalStrokeReceived);
    on<ExternalUndoReceived>(_onExternalUndoReceived);
    _initSocket();
  }

  void _onUndoTapped(UndoTapped event, Emitter<BoardState> emit) {
      // 1. Take the last stroke off the board
      final myLastIndex = state.allStrokes.lastIndexWhere(
      (s) => s.userId == myUserId
    );
      if (myLastIndex != -1) {
      final strokeToUndo = state.allStrokes[myLastIndex];
      
      // 2. Tell the server to tell others to remove this ID
      socket.emit('undo_stroke', strokeToUndo.id);

      // 3. 🚨 Tell the Local Database to delete it permanently
      DatabaseHelper.instance.deleteStroke(strokeToUndo.id);

      // 4. Update the UI Lists
      final updatedStrokes = List<Stroke>.from(state.allStrokes)..removeAt(myLastIndex);
      final updatedUndoStack = List<Stroke>.from(state.undoStack)..add(strokeToUndo);

      emit(state.copyWith(
        allStrokes: updatedStrokes,
        undoStack: updatedUndoStack,
      ));
    }
  }

  void _onRedoTapped(RedoTapped event, Emitter<BoardState> emit) async {
    if (state.undoStack.isNotEmpty) {
      final strokeToRestore = state.undoStack.last;
      final updatedStrokes = List<Stroke>.from(state.allStrokes)..add(strokeToRestore);
      final updatedUndoStack = List<Stroke>.from(state.undoStack)..removeLast();
// 2. 🚨 UPLOAD to Server so others see it reappear
      socket.emit('draw_stroke', strokeToRestore.toMap());

      // 3. 🚨 SAVE back to SQLite so it persists on restart
      await DatabaseHelper.instance.insertStroke(strokeToRestore);

      emit(state.copyWith(
        allStrokes: updatedStrokes,
        undoStack: updatedUndoStack,
      ));
    }
  }

  void _initSocket() {
    // Because you are on the iOS simulator, 'localhost' points directly to your Mac!
    socket = IO.io('http://localhost:3000', IO.OptionBuilder()
    .setTransports(['websocket'])
    .disableAutoConnect()
    .build());

    socket.connect();

    socket.onConnect((_) {
      myUserId = socket.id; // 🚨 Store your unique ID from the server
      print('Connected! My User ID: $myUserId');
    });

    socket.on('receive_undo', (strokeId) {
      add(ExternalUndoReceived(strokeId));
    });

    socket.on('receive_stroke', (data) {
      // 🚨 ADD THIS PRINT STATEMENT:
      print('📥 INCOMING STROKE FROM INTERNET: $data'); 
      
      final externalStroke = Stroke.fromMap(data); 
      add(ExternalStrokeReceived(externalStroke)); 
    }
    );
  }

 void _onExternalUndoReceived(ExternalUndoReceived event, Emitter<BoardState> emit) {
    // 1. Remove it from local Database so it doesn't reappear on restart
    DatabaseHelper.instance.deleteStroke(event.strokeId);

    // 2. Filter it out of the current UI list
    final updatedStrokes = state.allStrokes
        .where((s) => s.id != event.strokeId)
        .toList();
        
    emit(state.copyWith(allStrokes: updatedStrokes));
  }

  Future<void> _onExternalStrokeReceived(ExternalStrokeReceived event, Emitter<BoardState> emit) async {
   final incomingStroke = event.stroke;
  
  // 1. Check if we already have this stroke ID in our list
  final existingIndex = state.allStrokes.indexWhere((s) => s.id == incomingStroke.id);

  if (existingIndex != -1) {
    final existingStroke = state.allStrokes[existingIndex];

    // 🚨 LWW RULE: Only update if incoming is NEWER
    if (incomingStroke.timestamp > existingStroke.timestamp) {
      // Update Database permanently
      await DatabaseHelper.instance.insertStroke(incomingStroke);

      final updatedList = List<Stroke>.from(state.allStrokes);
      updatedList[existingIndex] = incomingStroke;
      emit(state.copyWith(allStrokes: updatedList));
    } else {
      print("LWW: Kept local version (Remote was older)");
    }
  } else {
    // 2. Brand new stroke: Save to DB and add to UI
    await DatabaseHelper.instance.insertStroke(incomingStroke);
    
    emit(state.copyWith(
      allStrokes: List<Stroke>.from(state.allStrokes)..add(incomingStroke)
    ));
  }
  }

  Future<void> _onLoadBoard(LoadBoard event, Emitter<BoardState> emit) async {
    // Fetch from the SQLite Vault
    final savedStrokes = await DatabaseHelper.instance.getAllStrokes();
    emit(state.copyWith(allStrokes: savedStrokes));
  }

  void _onStrokeStarted(StrokeStarted event, Emitter<BoardState> emit) {
    final newStroke = Stroke(
      id: DateTime.now().toString(),
      userId: myUserId ?? 'anonymous',
      timestamp: DateTime.now().millisecondsSinceEpoch,
      color: state.selectedColor,
      width: state.selectedWidth,
      points: [event.position],
    );
    
    emit(state.copyWith(currentStroke: newStroke));
  }

  void _onStrokeUpdated(StrokeUpdated event, Emitter<BoardState> emit) {
    if (state.currentStroke != null) {
      // Clone the current points and add the new one
      final updatedPoints = List<Offset>.from(state.currentStroke!.points)..add(event.position);
      
      final updatedStroke = Stroke(
        id: state.currentStroke!.id,
        userId: myUserId ?? 'anonymous',
        timestamp: DateTime.now().millisecondsSinceEpoch,
        color: state.currentStroke!.color,
        width: state.currentStroke!.width,
        points: updatedPoints,
      );
      
      emit(state.copyWith(currentStroke: updatedStroke));
    }
  }

  Future<void> _onStrokeEnded(StrokeEnded event, Emitter<BoardState> emit) async {
  if (state.currentStroke != null) {
    // 1. Set status to syncing
    emit(state.copyWith(status: SyncStatus.syncing));

    try {
      final finishedStroke = state.currentStroke!;
      
      // 2. Perform DB and Network operations
      await DatabaseHelper.instance.insertStroke(finishedStroke);
      socket.emit('draw_stroke', finishedStroke.toMap());

      // 3. Success: Set to synced
      emit(state.copyWith(
        allStrokes: List.from(state.allStrokes)..add(finishedStroke),
        clearCurrentStroke: true,
        status: SyncStatus.synced,
      ));
    } catch (e) {
      // 4. Failure: Set to error
      emit(state.copyWith(status: SyncStatus.error));
    }
  }
}
  void _onColorChanged(ColorChanged event, Emitter<BoardState> emit) {
    emit(state.copyWith(selectedColor: event.color));
  }

  void _onWidthChanged(WidthChanged event, Emitter<BoardState> emit) {
    emit(state.copyWith(selectedWidth: event.width));
  }

  Future<void> _onBoardCleared(BoardCleared event, Emitter<BoardState> emit) async {
    await DatabaseHelper.instance.clearAllStrokes();
    emit(state.copyWith(
      allStrokes: [],
      clearCurrentStroke: true,
    ));
  }
}