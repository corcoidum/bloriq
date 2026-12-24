import 'dart:math' as math;
import 'dart:ui';

import '../domain/puzzle.dart';
import '../progression/progression_rules.dart';
import 'path_trail.dart';

/// 길에서 별 하나. 블록이 한 번이라도 머문 칸이다.
class PathStar {
  const PathStar({
    required this.cell,
    required this.at,
    required this.hero,
    required this.visits,
    required this.step,
  });

  final Position cell;

  /// 칸 단위 좌표. 칸 가운데에서 살짝 흩어 놓아 격자 대신 별자리로 보인다.
  final Offset at;

  /// 리크가 지나간 별. 아니면 룬석만 지나간 별이다.
  final bool hero;
  final int visits;

  /// 이 별이 켜지는 수. 출발 칸은 0이다.
  final int step;
}

/// 두 별을 잇는 선. [from]에서 [to]로 자란다.
class PathLink {
  const PathLink({
    required this.from,
    required this.to,
    required this.hero,
    required this.step,
  });

  final int from, to;
  final bool hero;

  /// 이 선이 처음 그려지는 수(0부터).
  final int step;
}

/// 한 판을 푼 길을 별과 선으로 바꾼 것. 규칙이나 기록에는 관여하지 않는다.
class PathConstellation {
  const PathConstellation._({
    required this.stars,
    required this.links,
    required this.moves,
    required this.minimumMoves,
    required this.goalStar,
  });

  factory PathConstellation.of(
    List<MoveRecord> moves, {
    required int minimumMoves,
  }) =>
      PathConstellation.trail(PathTrail.of(moves), minimumMoves: minimumMoves);

  /// 저장해 둔 길에서도 풀었을 때와 같은 별자리가 나온다.
  factory PathConstellation.trail(
    PathTrail trail, {
    required int minimumMoves,
  }) {
    final cells = <Position>[];
    final hero = <bool>[], visits = <int>[], steps = <int>[];
    int visit(Position cell, bool isHero, int step) {
      var index = cells.indexOf(cell);
      if (index < 0) {
        index = cells.length;
        cells.add(cell);
        hero.add(isHero);
        visits.add(0);
        steps.add(step);
      }
      hero[index] = hero[index] || isHero;
      visits[index]++;
      return index;
    }

    final links = <PathLink>[];
    final linkAt = <(int, int), int>{};
    int? goal;
    for (final (step, moved) in trail.moves.indexed) {
      for (final (hero: isHero, :from, :to) in moved) {
        final known = cells.indexOf(from);
        final a = known < 0 ? visit(from, isHero, step) : known;
        if (isHero) hero[a] = true;
        final b = visit(to, isHero, step + 1);
        if (isHero) goal = b;
        final key = (math.min(a, b), math.max(a, b));
        if (linkAt[key] case final index?) {
          // 룬석이 먼저 지난 선을 리크가 다시 지나면 리크의 길로 밝힌다.
          final old = links[index];
          if (isHero && !old.hero) {
            links[index] = PathLink(
              from: old.from,
              to: old.to,
              hero: true,
              step: old.step,
            );
          }
          continue;
        }
        linkAt[key] = links.length;
        links.add(PathLink(from: a, to: b, hero: isHero, step: step));
      }
    }
    return PathConstellation._(
      stars: List.unmodifiable([
        for (final (i, cell) in cells.indexed)
          PathStar(
            cell: cell,
            at: Offset(cell.x + .5, cell.y + .5) + _scatter(cell),
            hero: hero[i],
            visits: visits[i],
            step: steps[i],
          ),
      ]),
      links: List.unmodifiable(links),
      moves: trail.moves.length,
      minimumMoves: minimumMoves,
      goalStar: goal,
    );
  }

  final List<PathStar> stars;
  final List<PathLink> links;
  final int moves, minimumMoves;

  /// 리크가 닿은 별문. 가장 크게 빛난다.
  final int? goalStar;

  bool get isEmpty => links.isEmpty;

  /// 별이 실제로 차지하는 범위(칸 단위).
  Rect get bounds {
    if (stars.isEmpty) return Rect.zero;
    var rect = Rect.fromCircle(center: stars.first.at, radius: 0);
    for (final star in stars.skip(1)) {
      rect = rect.expandToInclude(Rect.fromCircle(center: star.at, radius: 0));
    }
    return rect;
  }

  /// 같은 칸은 언제나 같은 쪽으로 흩어진다. 같은 길은 누가 풀어도 같은 모양이다.
  static Offset _scatter(Position cell) {
    final angle = ((cell.x * 73 + cell.y * 151 + 29) % 360) * math.pi / 180;
    final distance = .13 + ((cell.x * 31 + cell.y * 17) % 7) * .015;
    return Offset(math.cos(angle), math.sin(angle)) * distance;
  }

  /// 판 안의 위치와 상관없이 모양만 본 값. 웹에서도 같도록 작은 수로 계산한다.
  int get shapeHash {
    if (links.isEmpty) return 0;
    final left = stars.map((s) => s.cell.x).reduce(math.min);
    final top = stars.map((s) => s.cell.y).reduce(math.min);
    int code(int star) {
      final cell = stars[star].cell;
      return (cell.y - top) * 16 + cell.x - left;
    }

    // 양 끝의 순서와 상관없이 선 하나에 값 하나를 준다.
    int edge(PathLink link) {
      final a = code(link.from), b = code(link.to);
      final pair = a < b ? a * 256 + b : b * 256 + a;
      return pair * 2 + (link.hero ? 1 : 0);
    }

    final shape = links.map(edge).toList()..sort();
    var hash = 7;
    for (final value in shape) {
      hash = (hash * 131 + value) % 1000003;
    }
    return hash;
  }

  ProgressionText get name => PathConstellationText.name(this);
}

/// 내 길 별자리의 이름과 문구.
abstract final class PathConstellationText {
  static const title = ProgressionText('내 길 별자리', 'My path constellation');
  static const story = ProgressionText(
    '리크가 지나온 길이 별이 되었어.',
    'The path RIQ walked became stars.',
  );

  /// 앞말은 걸은 방식에서 온다. 많이 돌아가도 나무라지 않는다.
  static ProgressionText manner(int extraMoves) => switch (extraMoves) {
    <= 0 => const ProgressionText('망설임 없는', 'Unhesitating'),
    <= 2 => const ProgressionText('호기심 많은', 'Curious'),
    <= 6 => const ProgressionText('느긋한', 'Unhurried'),
    _ => const ProgressionText('포기를 모르는', 'Tireless'),
  };

  /// 뒷말은 길의 모양에서 온다. 장 별자리 이름과 겹치지 않는 것만 둔다.
  static const figures = [
    ProgressionText('고래', 'Whale'),
    ProgressionText('여우', 'Fox'),
    ProgressionText('사슴', 'Deer'),
    ProgressionText('달팽이', 'Snail'),
    ProgressionText('제비', 'Swallow'),
    ProgressionText('고양이', 'Cat'),
    ProgressionText('토끼', 'Rabbit'),
    ProgressionText('거북', 'Turtle'),
    ProgressionText('부엉이', 'Owl'),
    ProgressionText('해마', 'Seahorse'),
    ProgressionText('반딧불이', 'Firefly'),
    ProgressionText('두루미', 'Crane'),
    ProgressionText('다람쥐', 'Squirrel'),
    ProgressionText('수달', 'Otter'),
    ProgressionText('나비', 'Butterfly'),
    ProgressionText('고슴도치', 'Hedgehog'),
    ProgressionText('펭귄', 'Penguin'),
    ProgressionText('너구리', 'Raccoon'),
    ProgressionText('참새', 'Sparrow'),
    ProgressionText('문어', 'Octopus'),
    ProgressionText('기린', 'Giraffe'),
    ProgressionText('강아지', 'Puppy'),
    ProgressionText('개구리', 'Frog'),
  ];

  static ProgressionText name(PathConstellation path) {
    final how = manner(path.moves - path.minimumMoves);
    final who = figures[path.shapeHash % figures.length];
    return ProgressionText('${how.ko} ${who.ko}자리', 'The ${how.en} ${who.en}');
  }

  static ProgressionText summary(PathConstellation path) => ProgressionText(
    '${title.ko}. ${name(path).ko}. 별 ${path.stars.length}개.',
    '${title.en}. ${name(path).en}. ${path.stars.length} stars.',
  );
}
