import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:bloriq/constellation/path_constellation.dart';
import 'package:bloriq/constellation/path_repository.dart';
import 'package:bloriq/constellation/path_trail.dart';
import 'package:bloriq/domain/puzzle.dart';
import 'package:bloriq/l10n/app_localizations.dart';
import 'package:bloriq/progress/progress_repository.dart';
import 'package:bloriq/world/credits_screen.dart';
import 'package:bloriq/world/ending_art.dart';
import 'package:bloriq/world/world_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/start_game.dart';
import 'support/world_release.dart';

const _capture = bool.fromEnvironment('CAPTURE_PATH');
const _folder = 'docs/screenshots/path-constellation';

List<Level> _campaign() => [
  for (var world = 1; world <= Worlds.finalWorld; world++)
    ...Worlds.parseLevels(
      File('assets/levels/${world == 1 ? 'levels' : 'world$world'}.json')
          .readAsStringSync(),
      world,
    ),
];

List<MoveRecord> _walk(Level level) {
  final controller = PuzzleController(
    level,
    powers: level.availablePowers.toSet(),
  );
  for (final move in level.solution) {
    expect(controller.apply(move), isTrue, reason: '${level.id} $move');
  }
  return controller.moveHistory;
}

/// 캠페인을 마친 저장 상태에 [levels]를 푼 길을 넣는다.
Future<void> _seedEnding(Iterable<Level> levels) async {
  seedCampaign({
    for (var world = 1; world <= Worlds.finalWorld; world++)
      ...Worlds.chaptersOf(world),
  });
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(
    PathRepository.storageKey,
    jsonEncode({
      'version': 1,
      'paths': {
        for (final level in levels)
          '${level.id}:${level.revision}': PathTrail.of(_walk(level)).encode(),
      },
    }),
  );
}

EndingPathSky _sky(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(
              find.descendant(
                of: releaseKey('ending-paths'),
                matching: find.byWidgetPredicate(
                  (w) => w is CustomPaint && w.painter is EndingPathSky,
                ),
              ),
            )
            .painter!
        as EndingPathSky;

Future<void> _openEnding(WidgetTester tester) async {
  final t = AppLocalizations.of(tester.element(releaseKey('home-screen')))!;
  await tapVisible(tester, find.byTooltip(t.settings));
  await tapVisible(tester, releaseKey('replay-ending'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    rootBundle.clear();
    SharedPreferences.setMockInitialValues({});
  });
  final campaign = _campaign();

  test('a stored path draws the same constellation for all 175 stages', () {
    expect(campaign, hasLength(175));
    for (final level in campaign) {
      final history = _walk(level);
      final live = PathConstellation.of(
        history,
        minimumMoves: level.minimumMoves,
      );
      final text = PathTrail.of(history).encode();
      final stored = PathConstellation.trail(
        PathTrail.tryDecode(text)!,
        minimumMoves: level.minimumMoves,
      );
      final reason = '${level.id} $text';
      expect(stored.shapeHash, live.shapeHash, reason: reason);
      expect(stored.name.ko, live.name.ko, reason: reason);
      expect(stored.goalStar, live.goalStar, reason: reason);
      expect(stored.moves, live.moves, reason: reason);
      expect(
        stored.stars.map((s) => (s.cell, s.hero, s.visits, s.step)),
        live.stars.map((s) => (s.cell, s.hero, s.visits, s.step)),
        reason: reason,
      );
    }
  });

  test('broken path text is refused', () {
    for (final text in ['', 'R0010', 'X0010;', 'R001;', 'R0010;;x', '한글;']) {
      expect(PathTrail.tryDecode(text), isNull, reason: text);
    }
    // 자리가 그대로인 수(빛 교대)도 한 수로 센다.
    expect(PathTrail.tryDecode('R0010;;')!.moves, hasLength(2));
  });

  test('the shortest path is kept and survives a restart', () async {
    // 첫 수를 되돌아 걸은 뒤 풀이를 그대로 따라갈 수 있는 판에서 두 수 더 걷는다.
    final (level, longer) = campaign
        .map((level) {
          final controller = PuzzleController(
            level,
            powers: level.availablePowers.toSet(),
          );
          final first = level.solution.first;
          final from = controller.state.positionOf(first.blockId)!;
          final moves = [
            first,
            PuzzleMove(first.blockId, from),
            ...level.solution,
          ];
          return (level, moves.every(controller.apply) ? controller : null);
        })
        .firstWhere((walk) => walk.$2 != null);
    final detour = longer!.moveHistory;
    expect(detour, hasLength(level.minimumMoves + 2));

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(ProgressRepository.storageKey, 'campaign-snapshot');
    final paths = await PathRepository.load();
    expect(paths.forLevel(level), isNull);
    expect(await paths.record(level, detour), isTrue);
    expect(paths.forLevel(level)!.moves, level.minimumMoves + 2);
    expect(await paths.record(level, _walk(level)), isTrue);
    expect(await paths.record(level, detour), isTrue);

    final reopened = await PathRepository.load();
    expect(reopened.forLevel(level)!.moves, level.minimumMoves);
    expect(campaign.where((other) => reopened.forLevel(other) != null), [
      level,
    ]);
    expect(prefs.getString(ProgressRepository.storageKey), 'campaign-snapshot');
  });

  test('a failed save stays for this run and is written next time', () async {
    final prefs = await SharedPreferences.getInstance();
    var canSave = false;
    final paths = await PathRepository.load(
      writer: (key, value) async => canSave
          ? await prefs.setString(key, value)
          : throw StateError('full'),
    );
    expect(await paths.record(campaign[0], _walk(campaign[0])), isFalse);
    expect(paths.forLevel(campaign[0]), isNotNull);
    canSave = true;
    expect(await paths.record(campaign[1], _walk(campaign[1])), isTrue);
    final reopened = await PathRepository.load();
    expect(reopened.forLevel(campaign[0]), isNotNull);
    expect(reopened.forLevel(campaign[1]), isNotNull);
  });

  test('an unknown version or broken save is never overwritten', () async {
    for (final raw in [
      '{"version":2,"paths":{}}',
      '{"version":1,"paths":{"1:1":3}}',
      'broken',
    ]) {
      SharedPreferences.setMockInitialValues({PathRepository.storageKey: raw});
      final paths = await PathRepository.load();
      expect(await paths.record(campaign[0], _walk(campaign[0])), isFalse);
      expect(paths.forLevel(campaign[0]), isNotNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(PathRepository.storageKey), raw);
    }
  });

  test('175 constellations fit the sky without crowding the First Star', () {
    for (final size in const [
      Size(280, 224),
      Size(320, 520),
      Size(353, 640),
      Size(900, 500),
    ]) {
      final (:at, :extent) = EndingPathSky.layout(175, size);
      final reason = '$size';
      expect(extent, greaterThan(8), reason: reason);
      final sky = (Offset.zero & size).inflate(.01);
      final center = Offset(size.width / 2, size.height * .47);
      for (final (i, a) in at.indexed) {
        expect(sky.contains(a), isTrue, reason: reason);
        final edge = Rect.fromCenter(center: a, width: extent, height: extent);
        expect(sky.contains(edge.topLeft), isTrue, reason: '$reason $i');
        expect(sky.contains(edge.bottomRight), isTrue, reason: '$reason $i');
        expect(
          (a - center).distance,
          greaterThan(size.shortestSide * .10),
          reason: '$reason $i',
        );
      }
      var nearest = double.infinity;
      for (var i = 0; i < at.length; i++) {
        for (var j = i + 1; j < at.length; j++) {
          nearest = math.min(nearest, (at[i] - at[j]).distance);
        }
      }
      expect(nearest, greaterThan(extent * .6), reason: reason);
      // 종장의 마지막 판이 첫 별에 가장 가깝다.
      expect(
        (at.last - center).distance,
        lessThan((at.first - center).distance),
      );
    }
  });

  testWidgets('every walked path gathers around the First Star', (
    tester,
  ) async {
    await _seedEnding(campaign);
    final boundary = await openReleaseApp(
      tester,
      captureArt: true,
      reduceMotion: false,
    );
    await _openEnding(tester);
    await tester.pump(const Duration(milliseconds: 1100));
    for (var i = 0; i < 3; i++) {
      await tapVisible(tester, releaseKey('ending-next'));
    }
    expect(releaseKey('ending-paths'), findsOneWidget);
    expect(find.text('내가 지나온 길'), findsOneWidget);
    expect(_sky(tester).paths, hasLength(175));
    expect(_sky(tester).paths.every((p) => p.isConstellation), isTrue);
    // 세계마다 다른 색이다.
    expect(
      {for (final path in _sky(tester).paths) path.color}.length,
      greaterThanOrEqualTo(5),
    );
    for (final (i, wait) in const [2600, 2400, 3900].indexed) {
      await tester.pump(Duration(milliseconds: wait));
      if (_capture) {
        await captureReleaseScreen(
          tester,
          boundary,
          '$_folder/ending-${i + 1}.png',
        );
      }
    }
    expect(_sky(tester).progress, greaterThan(.85));
    // 시간이 지나면 다음 장면으로 넘어간다.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(releaseKey('ending-guardians'), findsOneWidget);
    await tapVisible(tester, releaseKey('ending-skip'));
    expect(find.text('별자리 175 / 175'), findsOneWidget);
    expect(releaseKey('ending-path-hint'), findsNothing);
    await closeReleaseApp(tester);
  });

  testWidgets('stages cleared before paths were kept stay as faint stars', (
    tester,
  ) async {
    await _seedEnding([
      for (final (i, level) in campaign.indexed)
        if (i % 4 == 0) level,
    ]);
    final boundary = await openReleaseApp(tester, captureArt: true);
    await _openEnding(tester);
    for (var i = 0; i < 3; i++) {
      await tapVisible(tester, releaseKey('ending-next'));
    }
    final sky = _sky(tester);
    expect(sky.progress, 1, reason: 'Reduced motion shows the finished sky');
    expect(sky.paths.where((p) => p.isConstellation), hasLength(44));
    await tester.pump(const Duration(milliseconds: 600));
    if (_capture) {
      await captureReleaseScreen(
        tester,
        boundary,
        '$_folder/ending-partial.png',
      );
    }
    await tapVisible(tester, releaseKey('ending-skip'));
    expect(find.text('별자리 44 / 175'), findsOneWidget);
    expect(releaseKey('ending-path-hint'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    if (_capture) {
      await captureReleaseScreen(tester, boundary, '$_folder/ending-count.png');
    }
    await closeReleaseApp(tester);
  });

  testWidgets('without any stored path the ending plays as before', (
    tester,
  ) async {
    await _seedEnding(const []);
    await openReleaseApp(tester);
    await _openEnding(tester);
    for (final scene in [
      'lightroad',
      'ascent',
      'firstStar',
      'guardians',
      'farewell',
    ]) {
      expect(releaseKey('ending-$scene'), findsOneWidget);
      await tapVisible(tester, releaseKey('ending-next'));
    }
    expect(find.byType(CreditsScreen), findsOneWidget);
    await closeReleaseApp(tester);
  });

  for (final lang in ['ko', 'en']) {
    testWidgets('the gathering fits a low screen with large text ($lang)', (
      tester,
    ) async {
      await _seedEnding(campaign.take(60));
      await openReleaseApp(tester, locale: Locale(lang));
      tester.view.physicalSize = const Size(320, 568);
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 30);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pump();
      await _openEnding(tester);
      for (var i = 0; i < 3; i++) {
        await tapVisible(tester, releaseKey('ending-next'));
      }
      expect(releaseKey('ending-paths'), findsOneWidget);
      expect(releaseKey('ending-skip').hitTestable(), findsOneWidget);
      expect(releaseKey('ending-next').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tapVisible(tester, releaseKey('ending-skip'));
      expect(tester.takeException(), isNull);
      await closeReleaseApp(tester);
    });
  }

  testWidgets('a campaign clear stores the walked path', (tester) async {
    final level = campaign.first;
    seedCampaign(const {});
    await openReleaseApp(tester);
    await tapVisible(tester, releaseKey('home-play'));
    await waitForReleaseWidget(tester, releaseBoard);
    expect(releaseGame(tester).controller.state.level.id, level.id);
    await solveVisibleBoard(tester);
    await tester.pump(const Duration(milliseconds: 300));
    final stored = (await PathRepository.load()).forLevel(level)!;
    expect(stored.moves, level.minimumMoves);
    expect(stored.stars[stored.goalStar!].cell, level.exitPosition);
    await closeReleaseApp(tester);
  });
}
