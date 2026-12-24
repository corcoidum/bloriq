import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../app/game_session.dart';
import '../constellation/constellation_catalog.dart';
import '../constellation/constellation_painter.dart';
import '../constellation/path_constellation.dart';
import '../design/game_theme.dart';
import '../design/star_art.dart';
import '../story/story_catalog.dart';
import 'saga.dart';

const endingNight = Color(0xFF0A1026);
const endingStarlight = Color(0xFFFFE6AD);

class EndingSky extends CustomPainter {
  const EndingSky();

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.drawRect(
      area,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [endingNight, Color(0xFF172549), endingNight],
        ).createShader(area),
    );
    final random = math.Random(35);
    final paint = Paint();
    for (var i = 0; i < 92; i++) {
      final center = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height,
      );
      canvas.drawCircle(
        center,
        .45 + random.nextDouble() * .95,
        paint
          ..color = Colors.white.withValues(
            alpha: .10 + random.nextDouble() * .28,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(EndingSky oldDelegate) => false;
}

class EndingLightroad extends CustomPainter {
  EndingLightroad({required Saga saga, required this.progress})
    : lighthouses = saga.worlds
          .where((world) => world.lighthouse != null)
          .toList();

  final List<SagaWorld> lighthouses;
  final double progress;

  static const _points = [
    Offset(.47, .93),
    Offset(.26, .79),
    Offset(.71, .65),
    Offset(.31, .51),
    Offset(.74, .37),
    Offset(.39, .23),
    Offset(.63, .08),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final points = [
      for (final point in _points)
        Offset(point.dx * size.width, point.dy * size.height),
    ];
    final route = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final start = points[i - 1], end = points[i];
      final middle = (start.dy + end.dy) / 2;
      route.cubicTo(start.dx, middle, end.dx, middle, end.dx, end.dy);
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFF647AA3).withValues(alpha: .55);
    canvas.drawPath(route, paint);
    final light = route.computeMetrics().single;
    final litDistance = light.length * (progress * .88);
    canvas.drawPath(
      light.extractPath(0, litDistance),
      paint
        ..color = endingStarlight.withValues(alpha: .68)
        ..strokeWidth = 2.2,
    );
    _star(
      canvas,
      points.last,
      13,
      endingStarlight.withValues(alpha: .25),
      outline: true,
    );
    _star(canvas, points.first, 7, endingStarlight);

    for (final (index, world) in lighthouses.indexed) {
      final position = points[index + 1];
      final strength = ((progress - .08 - index * .165) / .14).clamp(0.0, 1.0);
      final color = world.theme?.palette?.accent ?? endingStarlight;
      _lighthouse(canvas, position, color, strength);
    }
  }

  void _lighthouse(Canvas canvas, Offset base, Color color, double light) {
    const stone = Color(0xFF28385F);
    final ink = Color.lerp(stone, color, .22 + light * .78)!;
    final lantern = base - const Offset(0, 22);
    _halo(canvas, lantern, 66, color, .40 * light);
    final paint = Paint();
    for (var i = 0; i < 3; i++) {
      canvas.drawOval(
        Rect.fromCenter(center: base, width: 35 + i * 14, height: 10 + i * 7),
        paint
          ..style = PaintingStyle.stroke
          ..color = ink.withValues(alpha: .40 - i * .10),
      );
    }
    paint.style = PaintingStyle.fill;
    if (light > 0) {
      final beam = Path()
        ..moveTo(lantern.dx, lantern.dy)
        ..lineTo(lantern.dx + 70, lantern.dy - 14)
        ..lineTo(lantern.dx + 70, lantern.dy + 1)
        ..close();
      canvas.drawPath(
        beam,
        paint..color = color.withValues(alpha: light * .15),
      );
    }
    final tower = Path()
      ..moveTo(base.dx - 9, base.dy)
      ..lineTo(base.dx - 5, lantern.dy + 3)
      ..lineTo(base.dx + 5, lantern.dy + 3)
      ..lineTo(base.dx + 9, base.dy)
      ..close();
    canvas.drawPath(tower, paint..color = ink);
    canvas.drawPath(
      Path()
        ..moveTo(lantern.dx - 8, lantern.dy - 3)
        ..lineTo(lantern.dx, lantern.dy - 12)
        ..lineTo(lantern.dx + 8, lantern.dy - 3)
        ..close(),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: lantern, width: 11, height: 8),
        const Radius.circular(2),
      ),
      paint..color = Color.lerp(stone, Colors.white, light)!,
    );
  }

  @override
  bool shouldRepaint(EndingLightroad oldDelegate) =>
      oldDelegate.progress != progress;
}

class EndingAscent extends CustomPainter {
  EndingAscent({required this.progress}) : super(repaint: StarArt.revision);

  final double progress;
  static const _path = [
    Offset(.16, .88),
    Offset(.30, .88),
    Offset(.44, .88),
    Offset(.44, .77),
    Offset(.58, .77),
    Offset(.72, .77),
    Offset(.72, .66),
    Offset(.72, .55),
    Offset(.58, .55),
    Offset(.44, .55),
    Offset(.44, .44),
    Offset(.44, .33),
    Offset(.58, .33),
    Offset(.72, .33),
    Offset(.72, .22),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final points = [
      for (final point in _path)
        Offset(point.dx * size.width, point.dy * size.height),
    ];
    final steps = points.length - 1;
    final walk = ((progress - .14) / .78).clamp(0.0, 1.0) * steps;
    final index = walk.floor();
    final fraction = walk - index;
    final tile = math.min(size.width * .105, size.height * .085);
    final paint = Paint()..strokeWidth = 2;
    final drawn = math.min(
      points.length,
      1 + (progress * 9 * points.length).floor(),
    );
    for (var i = 0; i < drawn; i++) {
      final point = points[i];
      if (i > 0) {
        canvas.drawLine(
          points[i - 1],
          point,
          paint
            ..color = endingStarlight.withValues(alpha: i <= index ? .62 : .23),
        );
      }
      final cell = RRect.fromRectAndRadius(
        Rect.fromCenter(center: point, width: tile, height: tile * .82),
        Radius.circular(tile * .21),
      );
      canvas.drawRRect(
        cell,
        paint
          ..style = PaintingStyle.fill
          ..color = i <= index
              ? const Color(0xFF596487)
              : const Color(0xFF293759),
      );
      canvas.drawRRect(
        cell,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = endingStarlight.withValues(alpha: i <= index ? .53 : .23),
      );
      paint.style = PaintingStyle.fill;
    }
    final star = points.last;
    _halo(canvas, star, tile * 2.1, endingStarlight, .26);
    _star(canvas, star, tile * .75, endingStarlight, outline: true);
    if (index > 0) {
      // 현재 이동의 출발 칸에만 잔상이 있다. 다음 이동이 끝나면 교체된다.
      _riq(
        canvas,
        points[index - 1],
        tile,
        opacity: .64 - .42 * fraction,
        echo: true,
      );
    }
    final next = points[math.min(index + 1, steps)];
    final position = Offset.lerp(points[index], next, fraction)!;
    _riq(canvas, position, tile);
  }

  void _riq(
    Canvas canvas,
    Offset position,
    double tile, {
    double opacity = 1,
    bool echo = false,
  }) {
    final color = echo ? const Color(0xFFC2AAFF) : endingStarlight;
    final center = position - Offset(0, tile * .23);
    final image = StarArt.riqImage;
    if (image == null) {
      _star(canvas, center, tile * .42, color.withValues(alpha: opacity));
      return;
    }
    StarArt.draw(
      canvas,
      image,
      Rect.fromCenter(center: center, width: tile * 1.32, height: tile * 1.32),
      opacity: opacity,
      tint: echo ? color : null,
    );
  }

  @override
  bool shouldRepaint(EndingAscent oldDelegate) =>
      oldDelegate.progress != progress;
}

class EndingStar extends CustomPainter {
  const EndingStar({required this.ignition, this.brightSky = false});

  final double ignition;
  final bool brightSky;

  @override
  void paint(Canvas canvas, Size size) {
    final point = Offset(size.width / 2, size.height * .47);
    final radius = size.shortestSide * (.12 + .12 * ignition);
    final ring = brightSky ? const Color(0xFF895B2E) : endingStarlight;
    _halo(canvas, point, radius * 3.4, endingStarlight, .44 * ignition);
    final paint = Paint()..style = PaintingStyle.stroke;
    for (final scale in [1.04, 1.42, 1.84]) {
      canvas.drawCircle(
        point,
        radius * scale,
        paint..color = ring.withValues(alpha: .19 * ignition),
      );
    }
    _star(
      canvas,
      point,
      radius,
      endingStarlight.withValues(alpha: .20 + ignition * .8),
    );
    _star(
      canvas,
      point,
      radius * .69,
      Colors.white.withValues(alpha: ignition),
    );
    if (brightSky) {
      _star(canvas, point, radius, ring.withValues(alpha: .8), outline: true);
    }
  }

  @override
  bool shouldRepaint(EndingStar oldDelegate) =>
      oldDelegate.ignition != ignition || oldDelegate.brightSky != brightSky;
}

/// 엔딩 하늘에 놓을 한 판. [path]가 없으면 길을 남기기 전에 깬 판이다.
class EndingPath {
  EndingPath({required PathConstellation? path, required this.color})
    : _shape = path == null || path.isEmpty ? null : _EndingPathShape(path);

  final Color color;
  final _EndingPathShape? _shape;

  bool get isConstellation => _shape != null;
}

/// 긴 변이 1인 상자에 맞춘 별자리. 프레임마다 다시 계산하지 않는다.
class _EndingPathShape {
  _EndingPathShape(PathConstellation path) {
    final bounds = path.bounds;
    final unit = 1 / math.max(1.5, bounds.longestSide);
    final at = [
      for (final star in path.stars) (star.at - bounds.center) * unit,
    ];
    for (final link in path.links) {
      (link.hero ? hero : rune)
        ..add(at[link.from])
        ..add(at[link.to]);
    }
    for (final (i, star) in path.stars.indexed) {
      if (star.hero) stars.add(at[i]);
    }
    goal = path.goalStar == null ? null : at[path.goalStar!];
  }

  /// 두 점씩 선 하나.
  final hero = <Offset>[], rune = <Offset>[], stars = <Offset>[];
  late final Offset? goal;
}

/// 다시 켜진 첫 별 둘레로 지금까지 걸은 길이 별자리가 되어 모인다.
/// 세계 1의 길이 가장 바깥에서 먼저 오고, 종장의 길이 첫 별 곁에 닿는다.
class EndingPathSky extends CustomPainter {
  const EndingPathSky({required this.paths, required this.progress});

  final List<EndingPath> paths;
  final double progress;

  static const _goldenAngle = 2.399963229728653;

  /// 별자리가 모두 자리에 닿는 때. 남은 시간은 가만히 바라본다.
  static const _arrived = .74;
  static const _flight = .16;

  /// 첫 별이 차지할 안쪽 자리(판 개수에 대한 비율).
  static const _hollow = .075;

  static Offset _center(Size size) => Offset(size.width / 2, size.height * .47);

  /// 판마다 정해진 자리와 별자리 하나의 크기. 해바라기 씨처럼 고르게 퍼진다.
  static ({List<Offset> at, double extent}) layout(int count, Size size) {
    final center = _center(size);
    final hollow = math.max(1, count) * _hollow;
    final total = count + hollow;
    // 가장 바깥 별자리도 화면 안에 온전히 들어오게 반 칸을 남긴다.
    var a = size.width / 2, b = math.min(center.dy, size.height - center.dy);
    var extent = 0.0;
    for (var i = 0; i < 3; i++) {
      extent = math.min(34, math.sqrt(math.pi * a * b / total) * .68);
      a = size.width / 2 - extent / 2;
      b = math.min(center.dy, size.height - center.dy) - extent / 2;
    }
    return (
      at: [
        for (var i = 0; i < count; i++)
          () {
            final rank = count - 1 - i;
            final distance = math.sqrt((rank + .5 + hollow) / total);
            final angle = rank * _goldenAngle - math.pi / 2;
            return center +
                Offset(math.cos(angle) * a, math.sin(angle) * b) * distance;
          }(),
      ],
      extent: extent,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = _center(size);
    // 앞 장면의 큰 첫 별이 작아지며 길이 모일 자리를 내준다.
    final settle = Curves.easeInOut.transform((progress / .14).clamp(0.0, 1.0));
    final arrival = ((progress - _arrived) / .12).clamp(0.0, 1.0);
    final flare = math.sin(arrival * math.pi);
    final radius = size.shortestSide * (.24 - .15 * settle) * (1 + .22 * flare);
    // 넓은 빛은 옅은 푸른빛으로, 별 가까이만 따뜻하게 밝혀 하늘이 탁해지지 않게 한다.
    _halo(
      canvas,
      center,
      size.longestSide * .52,
      const Color(0xFF4E6BC4),
      .30 + .16 * flare,
    );
    _halo(
      canvas,
      center,
      radius * (2.1 + .8 * flare),
      const Color(0xFFFFC766),
      .42 + .2 * flare,
    );

    final placed = layout(paths.length, size);
    final step = (_arrived - _flight - .10) / math.max(1, paths.length - 1);
    for (final (i, path) in paths.indexed) {
      final time = ((progress - .10 - i * step) / _flight).clamp(0.0, 1.0);
      if (time <= 0) continue;
      final ease = Curves.easeOutCubic.transform(time);
      // 바깥에서 소용돌이를 그리며 제자리로 온다.
      final home = placed.at[i] - center;
      final turn = (1 - ease) * .9;
      final spread = 1 + (1 - ease) * .55;
      final at =
          center +
          Offset(
                home.dx * math.cos(turn) - home.dy * math.sin(turn),
                home.dx * math.sin(turn) + home.dy * math.cos(turn),
              ) *
              spread;
      _constellation(canvas, path, at, placed.extent, time);
    }

    _star(canvas, center, radius, endingStarlight);
    _star(canvas, center, radius * .69, Colors.white);
  }

  void _constellation(
    Canvas canvas,
    EndingPath path,
    Offset at,
    double extent,
    double opacity,
  ) {
    final paint = Paint()
      ..isAntiAlias = true
      ..strokeCap = StrokeCap.round;
    final shape = path._shape;
    if (shape == null) {
      canvas.drawCircle(
        at,
        1.3,
        paint..color = path.color.withValues(alpha: .34 * opacity),
      );
      return;
    }
    List<Offset> place(List<Offset> points) => [
      for (final point in points) at + point * extent,
    ];
    canvas
      ..drawPoints(
        ui.PointMode.lines,
        place(shape.rune),
        paint
          ..strokeWidth = .6
          ..color = path.color.withValues(alpha: .26 * opacity),
      )
      ..drawPoints(
        ui.PointMode.lines,
        place(shape.hero),
        paint
          ..strokeWidth = .9
          ..color = path.color.withValues(alpha: .62 * opacity),
      )
      ..drawPoints(
        ui.PointMode.points,
        place(shape.stars),
        paint
          ..strokeWidth = 1.7
          ..color = Color.lerp(
            path.color,
            Colors.white,
            .4,
          )!.withValues(alpha: opacity),
      );
    if (shape.goal case final goal?) {
      _star(
        canvas,
        at + goal * extent,
        3.4,
        Colors.white.withValues(alpha: opacity),
      );
    }
  }

  @override
  bool shouldRepaint(EndingPathSky oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.paths != paths;
}

class EndingGuardians extends StatelessWidget {
  const EndingGuardians({
    super.key,
    required this.session,
    required this.progress,
  });

  final GameSession session;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final colors = GameTheme.colorsOf(context);
    final lang = Localizations.localeOf(context).languageCode;
    final aster = session.story.spirits.last;
    final guardians = <(ConstellationDefinition, StoryText, String?, Color)>[
      for (final info in session.saga!.worlds)
        if (info.lighthouse != null)
          if (session.world(info.number) case final world?)
            (
              world.story.chapters.last.stars,
              world.story.spirits.last.name,
              world.story.spirits.last.asset,
              info.theme?.palette?.accent ?? colors.reward,
            ),
      (ConstellationCatalog.all.last, aster.name, aster.asset, colors.reward),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final rows = (guardians.length / 2).ceil();
        final artHeight = (constraints.maxHeight / rows - 26).clamp(
          70.0,
          148.0,
        );
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (var start = 0; start < guardians.length; start += 2)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (
                        var i = start;
                        i < math.min(start + 2, guardians.length);
                        i++
                      )
                        Expanded(
                          child: _guardian(
                            guardians[i],
                            lang,
                            colors,
                            i,
                            artHeight,
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _guardian(
    (ConstellationDefinition, StoryText, String?, Color) guardian,
    String lang,
    GameColors colors,
    int index,
    double artHeight,
  ) {
    final (definition, name, asset, accent) = guardian;
    final reveal = (progress * 1.85 - index * .16).clamp(0.0, 1.0);
    final star = Icon(
      Icons.star_rounded,
      size: 32,
      color: accent.withValues(alpha: .72),
    );
    return Opacity(
      opacity: reveal,
      child: Transform.translate(
        offset: Offset(0, (1 - reveal) * 24),
        child: Column(
          children: [
            SizedBox(
              height: artHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Center(
                      child: asset == null
                          ? star
                          : Padding(
                              padding: const EdgeInsets.all(9),
                              child: Image.asset(
                                asset,
                                width: 62,
                                height: 62,
                                fit: BoxFit.contain,
                                excludeFromSemantics: true,
                                errorBuilder: (_, _, _) => star,
                              ),
                            ),
                    ),
                    CustomPaint(
                      painter: ConstellationPainter(
                        definition: definition,
                        lit: List.filled(definition.nodes.length, true),
                        colors: colors,
                        golden: .64,
                        lineReveal: reveal,
                        guides: false,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Text(
              name.inLocale(lang),
              textAlign: TextAlign.center,
              style: GameTypography.label.copyWith(color: accent),
            ),
          ],
        ),
      ),
    );
  }
}

void _halo(
  Canvas canvas,
  Offset center,
  double radius,
  Color color,
  double opacity,
) {
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: opacity),
          color.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius)),
  );
}

void _star(
  Canvas canvas,
  Offset center,
  double radius,
  Color color, {
  bool outline = false,
}) {
  final path = Path();
  for (var i = 0; i < 8; i++) {
    final angle = i * math.pi / 4 - math.pi / 2;
    final length = i.isEven ? radius : radius * .24;
    final point =
        center +
        Offset(math.cos(angle) * length * .78, math.sin(angle) * length);
    if (i == 0) {
      path.moveTo(point.dx, point.dy);
    } else {
      path.lineTo(point.dx, point.dy);
    }
  }
  canvas.drawPath(
    path..close(),
    Paint()
      ..color = color
      ..style = outline ? PaintingStyle.stroke : PaintingStyle.fill
      ..strokeWidth = 1.5,
  );
}
