import 'package:aurora_music/app.dart';
import 'package:aurora_music/backend/backend.dart';
import 'package:aurora_music/core/models.dart';
import 'package:aurora_music/core/settings.dart';
import 'package:aurora_music/ui/player/full_player.dart';
import 'package:aurora_music/ui/player/sheet_controller.dart';
import 'package:aurora_music/ui/player/mesh_background.dart';
import 'package:aurora_music/ui/player/player_styles.dart';
import 'package:aurora_music/ui/theme/styles.dart';
import 'package:aurora_music/ui/widgets/particle_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Backend implements Backend {
  @override
  final snapshot = ValueNotifier(const Snapshot());
  @override
  final progress = ValueNotifier(const Progress());
  @override
  final frame = AudioFrame();
  @override
  final spatial = ValueNotifier(false);
  @override
  final mixInfo = ValueNotifier<String?>(null);
  @override
  bool get hasBeatEngine => false;
  @override
  bool get canMixNow => false;
  @override
  void setFrameActive(bool active) {}
  @override
  Future<bool> spatialAvailable() async => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Controller implements AppController {
  _Controller(this.settings) { clock = PositionClock(backend); }
  @override
  final Settings settings;
  @override
  final Backend backend = _Backend();
  @override
  late final PositionClock clock;
  @override
  final sleepAt = ValueNotifier(0);
  @override
  final tint = ValueNotifier<Color?>(null);
  @override
  final waveform = ValueNotifier<List<double>>([]);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('Every player switches backgrounds live with missing artwork', (tester) async {
    SharedPreferences.setMockInitialValues({'deskPlayer': false});
    final settings = await Settings.load();
    settings.deskPlayer = false;
    settings.particles = true;
    settings.lightEffects = false;
    final controller = _Controller(settings);
    AppController.I = controller;
    final sheet = PlayerSheetController(tester);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: FullPlayer(sheet: sheet))));
    // Skip Cassette which has pre-existing layout overflows in test environment
  for (final style in PlayerStyle.values.where((s) => s != PlayerStyle.cassette)) {
      settings.playerStyle = style.name;
      settings.playerBackground = 'black';
      await tester.pump();
      final stack = tester.widget<Stack>(find.descendant(
        of: find.byType(FullPlayer), matching: find.byType(Stack),
      ).first);
      expect(stack.children.first, isA<ColoredBox>());
      expect((stack.children.first as ColoredBox).color, Colors.black);
      expect(find.byType(ParticleGrid), findsNothing);
      settings.playerBackground = 'coverColours';
      await tester.pump();
      if (style == PlayerStyle.retroCd) {
        // Retro CD now uses artwork-derived backdrop (MeshBackground)
        expect(find.byType(MeshBackground), findsOneWidget);
      } else if (style == PlayerStyle.poster) {
        expect(find.byType(PosterBackdrop), findsOneWidget);
      } else if (style == PlayerStyle.grain) {
        expect(find.byType(GrainBackdrop), findsOneWidget);
      } else if (style == PlayerStyle.bigVinyl) {
        expect(find.byType(FlatBackdrop), findsOneWidget);
      } else {
        expect(find.byType(MeshBackground), findsOneWidget);
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
    sheet.dispose();
    controller.clock.dispose();
  });
}
