import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:syncboard/bloc/board_bloc.dart';
import 'package:syncboard/bloc/board_event.dart';
import 'package:syncboard/bloc/board_state.dart';
import 'package:syncboard/model/stroke.dart';
import 'package:syncboard/theme_cubit.dart';

// 1. The Entry Point
void main() {
 runApp(
    BlocProvider(
      create: (context) => ThemeCubit(),
      child: const SyncBoardApp(),
    ),
  );
}

class SyncBoardApp extends StatelessWidget {
  const SyncBoardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (context, themeMode) {
        return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
          // 🔵 LIGHT THEME DEFINITION
          theme: ThemeData.light().copyWith(
            scaffoldBackgroundColor: const Color(0xFFF5F5F5),
            appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: Colors.black),
          ),
          // 🌑 DARK THEME DEFINITION (The "CREED" Style)
          darkTheme: ThemeData.dark().copyWith(
            scaffoldBackgroundColor: const Color(0xFF0D0D0D),
            appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF1A1A1A)),
          ),
      home: BlocProvider(
        create: (context) => BoardBloc()..add(LoadBoard()),
        child: const WhiteboardScreen(),
      ),
    );
      }
    );

  }
}


class WhiteboardScreen extends StatelessWidget {
  const WhiteboardScreen({super.key});
  

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color contrastColor = isDark ? Colors.white70 : Colors.black87;
    Color appBarColor = isDark ? const Color(0xFF1A1A1A) : Colors.white;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0, // Set to 0 because we handle spacing in the Row
        leading: IconButton(
          icon: BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, mode) => Icon(
              mode == ThemeMode.dark ? Icons.light_mode : Icons.dark_mode,
              size: 20,
              color: contrastColor,
            ),
          ),
          onPressed: () => context.read<ThemeCubit>().toggleTheme(),
        ),
        title: BlocBuilder<BoardBloc, BoardState>(
          buildWhen: (previous, current) =>
              previous.userColors != current.userColors ||
              previous.allStrokes != current.allStrokes,
          builder: (context, state) {
            return Row(
              children: [
                 Text(
                  'SYNCBOARD',
                  style: TextStyle(
                    letterSpacing: 4,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: contrastColor,
                  ),
                ),
                if (state.userColors.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: state.userColors.entries.map((entry) {
                            final initial = entry.key.isEmpty
                                ? '?'
                                : entry.key.substring(0, 1).toUpperCase();
                            return Container(
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 2),
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: hexToColor(entry.value),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color:isDark ? Colors.white24 : Colors.black12,
                                  width: 2,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  initial,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
        actions: [_buildSyncIndicator()],
      ),
      body: Stack(
        children: [
          // 1. The Canvas
          Positioned.fill(
            child: GestureDetector(
              onPanStart: (details) => context.read<BoardBloc>().add(StrokeStarted(details.localPosition)),
              onPanUpdate: (details) => context.read<BoardBloc>().add(StrokeUpdated(details.localPosition)),
              onPanEnd: (details) => context.read<BoardBloc>().add(StrokeEnded()),
              child: BlocBuilder<BoardBloc, BoardState>(
                builder: (context, state) {
                  bool isDark = Theme.of(context).brightness == Brightness.dark;
                  return Stack(
                    children: [
                      RepaintBoundary(
                        child: CustomPaint(
                          size: Size.infinite,
                          painter: BoardPainter(allStrokes: state.allStrokes,isDarkMode: isDark,),
                          isComplex: true,
                          willChange: false,
                        ),
                      ),
                      CustomPaint(
                        size: Size.infinite,
                        painter: BoardPainter(allStrokes: [], currentStroke: state.currentStroke,isDarkMode: isDark,),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),

          // 2. The Floating Toolbar (Glassmorphism)
          Positioned(
            bottom: 30,
            left: 20,
            right: 20,
            child: _buildFloatingToolbar(context,isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncIndicator() {
    return BlocBuilder<BoardBloc, BoardState>(
      builder: (context, state) {
        Color statusColor;
        IconData icon;
        
        switch (state.status) {
          case SyncStatus.syncing:
            return const Center(child: Padding(
              padding: EdgeInsets.only(right: 16),
              child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blueAccent)),
            ));
          case SyncStatus.error:
            statusColor = Colors.redAccent;
            icon = Icons.cloud_off;
            break;
          default:
            statusColor = Colors.cyanAccent;
            icon = Icons.cloud_done_outlined;
        }

        return Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Icon(icon, color: statusColor.withOpacity(0.8), size: 18),
        );
      },
    );
  }

  Widget _buildFloatingToolbar(BuildContext context, bool isDark) {
    // 🚨 Logic to swap background and icon colors
    Color bgColor = isDark ? const Color(0xFF1A1A1A) : Colors.white;
    Color iconColor = isDark ? Colors.white70 : Colors.black87;
    Color dividerColor = isDark ? Colors.white10 : Colors.black12;

    return BlocBuilder<BoardBloc, BoardState>(
      builder: (context, state) {
        return Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: bgColor.withOpacity(0.9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: dividerColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.5 : 0.1), 
                blurRadius: 20, 
                spreadRadius: 5
              )
            ],
          ),
          child: Row(
            children: [
              // 🚨 Add a Black/White dot based on theme
              _colorCircle(context, isDark ? Colors.white : Colors.black),
              _colorCircle(context, Colors.redAccent),
              _colorCircle(context, Colors.cyanAccent),
              VerticalDivider(color: dividerColor, indent: 15, endIndent: 15),
              _actionIcon(Icons.undo, state.allStrokes.isNotEmpty ? () => context.read<BoardBloc>().add(UndoTapped()) : null, color: iconColor),
              _actionIcon(Icons.redo, state.undoStack.isNotEmpty ? () => context.read<BoardBloc>().add(RedoTapped()) : null, color: iconColor),
              const Spacer(),
              _actionIcon(Icons.delete_sweep_outlined, () => context.read<BoardBloc>().add(BoardCleared()), color: Colors.redAccent),
            ],
          ),
        );
      },
    );
  }

  Widget _colorCircle(BuildContext context, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: GestureDetector(
        onTap: () => context.read<BoardBloc>().add(ColorChanged(color)),
        child: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: Colors.white24)),
        ),
      ),
    );
  }

  Widget _actionIcon(IconData icon, VoidCallback? onTap, {Color color = Colors.white70}) {
    return IconButton(
      icon: Icon(icon, color: onTap == null ? Colors.white10 : color, size: 22),
      onPressed: onTap,
    );
  }
}
// 5. The Rendering Engine
class BoardPainter extends CustomPainter {
 final List<Stroke> allStrokes;
  final Stroke? currentStroke;
  final bool isDarkMode;

  BoardPainter({required this.allStrokes, this.currentStroke,required this.isDarkMode,});


  @override
  void paint(Canvas canvas, Size size) {
    _drawBackgroundGrid(canvas, size, isDarkMode);
    
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // 1. Draw the history (if provided)
    for (var stroke in allStrokes) {
      _drawStroke(canvas, stroke, paint);
    }

    // 2. Draw the active line (if provided)
    if (currentStroke != null) {
      _drawStroke(canvas, currentStroke!, paint);
    }
  }
  void _drawBackgroundGrid(Canvas canvas, Size size, bool isDarkMode) {

  final paint = Paint()
    ..color = isDarkMode 
        ? Colors.white.withOpacity(0.05) 
        : Colors.black.withOpacity(0.05)
    ..strokeWidth = 1.0;

  const double spacing = 30.0; // Distance between dots

  for (double x = 0; x < size.width; x += spacing) {
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawCircle(Offset(x, y), 0.5, paint);
    }
  }
}

  void _drawStroke(Canvas canvas, Stroke stroke, Paint paint) {
    paint.color = stroke.color;
    paint.strokeWidth = stroke.width;
    paint.style = PaintingStyle.stroke;

    if (stroke.points.length < 2) return;

    final path = Path();
    path.moveTo(stroke.points.first.dx, stroke.points.first.dy);
    for (int i = 1; i < stroke.points.length; i++) {
      path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant BoardPainter oldDelegate) {
    return oldDelegate.allStrokes.length != allStrokes.length ||
           oldDelegate.currentStroke != currentStroke;
  }
}