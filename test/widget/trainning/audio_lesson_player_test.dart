import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/trainning/ui/audio_module/audio_lesson_player.dart';

void main() {
  testWidgets('AudioLessonPlayer renders play orb and controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AudioLessonPlayer(
            position: const Duration(seconds: 30),
            duration: const Duration(minutes: 2),
            isPlaying: false,
            onSeek: (_) {},
            onPlayPause: () {},
            onRestart: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byIcon(Icons.play_arrow_rounded), findsWidgets);
    expect(find.byType(Slider), findsOneWidget);
    expect(find.text('00:30'), findsOneWidget);
    expect(find.text('02:00'), findsOneWidget);
  });
}
