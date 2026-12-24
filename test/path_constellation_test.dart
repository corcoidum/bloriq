import 'dart:io';

import 'package:bloriq/constellation/path_constellation.dart';
import 'package:bloriq/constellation/path_sky.dart';
import 'package:bloriq/dev/echo_samples.dart';
import 'package:bloriq/domain/puzzle.dart';
import 'package:bloriq/postcard/echo_postcard.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/saga_seed.dart';
import 'support/start_game.dart';
import 'support/world_release.dart';

const _capture = bool.fromEnvironment('CAPTURE_PATH');
const _folder = 'docs/screenshots/path-constellation';

PathConstellation _solve(Level level, [Iterable<PuzzleMove>? moves]) {
  final controller = PuzzleController(
    level,
    powers: level.availablePowers.toSet(),
  );
  for (final move in moves ?? level.solution) {
    expect(controller.apply(move), isTrue, reason: '${level.id} $move');
  }
  return PathConstellation.of(
    controller.moveHistory,
    minimumMoves: level.minimumMoves,
  );
}

void main() {
  setUp(rootBundle.clear);
  final samples = parseEchoSamples(
    File('assets/levels/echo_samples_v1.json').readAsStringSync(),
  );

  test('stars are the cells the blocks stood on, in walking order', () {
    final level = samples.first;
    final path = _solve(level);
    final walked = {
      level.startPosition,
      for (final move in level.solution) move.target,
      for (final block in level.blocks)
        if (level.solution.any((move) => move.blockId == block.id))
          block.position,
    };
    expect(path.stars.map((star) => star.cell).toSet(), walked);
    expect(path.stars, hasLength(walked.length));
    expect(path.stars[path.goalStar!].cell, level.exitPosition);
    expect(path.stars[path.goalStar!].hero, isTrue);
    // 되돌아온 칸은 별을 새로 만들지 않고 더 밝아진다.
    expect(path.stars.any((star) => star.visits > 1), isTrue);
    for (final link in path.links) {
      expect(link.step, inInclusiveRange(0, path.moves - 1));
    }
    expect(
      path.links.map((link) => link.step),
      orderedEquals(path.links.map((link) => link.step).toList()..sort()),
    );
  });

  test(
    'every campaign solution becomes a constellation that fits the card',
    () {
      const area = Rect.fromLTRB(150, 290, 930, 720);
      for (var world = 2; world <= 7; world++) {
        for (final level in releaseLevels(world)) {
          final path = _solve(level);
          final reason = '${level.id}';
          expect(path.isEmpty, isFalse, reason: reason);
          expect(
            path.stars[path.goalStar!].cell,
            level.exitPosition,
            reason: reason,
          );
          final placed = PathSkyArt.fit(path, area, maxUnit: 210);
          expect(placed.unit, greaterThan(60), reason: reason);
          for (final at in placed.at) {
            expect(area.inflate(.01).contains(at), isTrue, reason: reason);
          }
        }
      }
    },
  );

  test('the same path always gets the same name, and detours change it', () {
    final level = samples.first;
    final first = _solve(level), again = _solve(level);
    expect(first.shapeHash, again.shapeHash);
    expect(first.name.ko, again.name.ko);
    expect(first.name.ko, startsWith('망설임 없는'));
    // 리크가 한 칸 나갔다 돌아오면 두 수 이상 늘어난다.
    expect(PathConstellationText.manner(2).ko, '호기심 많은');
    expect(PathConstellationText.manner(6).ko, '느긋한');
    expect(PathConstellationText.manner(30).ko, '포기를 모르는');
    final shapes = {for (final level in samples) _solve(level).shapeHash};
    expect(shapes, hasLength(samples.length));
  });

  test('an empty history draws nothing', () {
    final path = PathConstellation.of(const [], minimumMoves: 3);
    expect(path.isEmpty, isTrue);
    expect(path.goalStar, isNull);
    expect(path.bounds, Rect.zero);
    expect(path.shapeHash, 0);
  });

  testWidgets('the board turns into the sky, then the result keeps the path', (
    tester,
  ) async {
    seedSaga(throughWorld: 0);
    final boundary = await openReleaseApp(
      tester,
      // 실제 글꼴로 배치를 확인한다. 테스트 기본 글꼴은 한글이 훨씬 넓다.
      captureArt: true,
      reduceMotion: false,
    );
    Future<void> capture(String name) async {
      if (_capture) {
        await captureReleaseScreen(tester, boundary, '$_folder/$name.png');
      }
    }

    // 보드의 반짝임은 끝나지 않으므로 pumpAndSettle 대신 정해진 만큼 넘긴다.
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 350));
      }
    }

    await tapVisible(tester, releaseKey('home-play-modes'));
    await tapVisible(tester, releaseKey('home-echo-samples'));
    final sample = releaseKey('echo-sample-10');
    await tester.scrollUntilVisible(sample, 140);
    await tapVisible(tester, sample);
    await waitForReleaseWidget(tester, releaseBoard);
    await tester.pump(const Duration(milliseconds: 450));
    final game = releaseGame(tester);
    final level = game.controller.state.level;
    final rect = tester.getRect(releaseBoard);
    for (final move in level.solution) {
      expect(releaseKey('board-path-sky'), findsNothing);
      final from = game.controller.state.positionOf(move.blockId)!;
      await tester.dragFrom(
        rect.topLeft + game.geometry.center(from),
        Offset(
              (move.target.x - from.x).toDouble(),
              (move.target.y - from.y).toDouble(),
            ) *
            game.geometry.cellSize *
            .74,
      );
      await tester.pump();
      if (!game.controller.state.isComplete) {
        await tester.pump(const Duration(milliseconds: 240));
      }
    }
    expect(game.controller.state.isComplete, isTrue);
    expect(releaseKey('board-path-sky'), findsOneWidget);
    double progress() =>
        (tester.widget<CustomPaint>(releaseKey('board-path-sky')).painter!
                as BoardPathPainter)
            .progress;
    expect(progress(), 0);
    for (final (i, wait) in const [300, 250, 250, 300].indexed) {
      await tester.pump(Duration(milliseconds: wait));
      if (i > 0) await capture('reveal-$i');
    }
    expect(progress(), greaterThan(.9));

    // 연출 중에 빈 곳을 누르면 바로 결과로 넘어간다.
    expect(find.text('다음 스테이지').evaluate(), isEmpty);
    await tester.tapAt(const Offset(180, 72));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(progress(), 1);
    expect(releaseKey('result-path'), findsOneWidget);
    final path = _solve(level);
    expect(find.text(path.name.ko), findsOneWidget);
    await capture('result');

    // 별자리를 눌러도, 공유 버튼을 눌러도 같은 카드가 열린다.
    await tapVisible(tester, releaseKey('result-path'));
    final dialog = tester.widget<EchoPostcardDialog>(
      find.byType(EchoPostcardDialog),
    );
    expect(dialog.data.pathName, path.name.ko);
    expect(dialog.data.path!.shapeHash, path.shapeHash);
    expect(dialog.animate, isTrue);
    await settle();
    await capture('share');
    if (_capture) {
      final png = await tester.runAsync(
        () => renderEchoPostcardPng(dialog.data),
      );
      File('$_folder/card.png').writeAsBytesSync(png!);
    }
    await tester.tap(find.text('닫기').last);
    await settle();
    await tapVisible(tester, releaseKey('result-postcard'));
    expect(find.byType(EchoPostcardDialog), findsOneWidget);
    await settle();
    await tester.tap(find.text('닫기').last);
    await settle();

    // 리플레이에서는 밤하늘을 걷고 보드를 다시 보여 준다.
    await tapVisible(tester, find.text('리플레이'));
    expect(game.isReplaying, isTrue);
    expect(releaseKey('board-path-sky'), findsNothing);
    await tapVisible(tester, find.text('리플레이 건너뛰기'));
    expect(releaseKey('board-path-sky'), findsOneWidget);
    await closeReleaseApp(tester);
  });

  testWidgets('a low screen with large text keeps only the share button', (
    tester,
  ) async {
    seedSaga(throughWorld: 0);
    await openReleaseApp(tester);
    await tapVisible(tester, releaseKey('home-play-modes'));
    await tapVisible(tester, releaseKey('home-echo-samples'));
    await tapVisible(tester, releaseKey('echo-sample-1'));
    await waitForReleaseWidget(tester, releaseBoard);
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pump(const Duration(milliseconds: 400));
    await solveVisibleBoard(tester);
    expect(releaseKey('result-path'), findsNothing);
    await tapVisible(tester, releaseKey('result-postcard'));
    expect(find.byType(EchoPostcardDialog), findsOneWidget);
    await closeReleaseApp(tester);
  });

  testWidgets('reduced motion skips the board sky and the redraw', (
    tester,
  ) async {
    seedSaga(throughWorld: 0);
    await openReleaseApp(tester);
    await tapVisible(tester, releaseKey('home-play-modes'));
    await tapVisible(tester, releaseKey('home-echo-samples'));
    await tapVisible(tester, releaseKey('echo-sample-1'));
    await waitForReleaseWidget(tester, releaseBoard);
    await solveVisibleBoard(tester);
    expect(releaseKey('board-path-sky'), findsNothing);
    expect(releaseKey('result-path'), findsOneWidget);
    await tapVisible(tester, releaseKey('result-path'));
    expect(
      tester
          .widget<EchoPostcardDialog>(find.byType(EchoPostcardDialog))
          .animate,
      isFalse,
    );
    await closeReleaseApp(tester);
  });

  testWidgets('the shared image is a 4:5 card and depends on the path', (
    tester,
  ) async {
    EchoPostcardData card(Level level) {
      final path = _solve(level);
      return EchoPostcardData(
        levelId: level.id,
        moves: path.moves,
        bestMoves: path.moves,
        stars: 3,
        levelText: 'Sample',
        movesText: 'Moves',
        bestText: 'Best',
        path: path,
        pathName: path.name.en,
      );
    }

    final images = await tester.runAsync(
      () async => [
        await renderEchoPostcardPng(card(samples[0])),
        await renderEchoPostcardPng(card(samples[0])),
        await renderEchoPostcardPng(card(samples[1])),
      ],
    );
    final header = ByteData.sublistView(images!.first);
    expect(header.getUint32(16), 1080);
    expect(header.getUint32(20), 1350);
    expect(images[1], orderedEquals(images[0]));
    expect(images[2], isNot(orderedEquals(images[0])));
  });
}
