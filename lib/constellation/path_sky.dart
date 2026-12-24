import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../design/game_theme.dart';
import 'path_constellation.dart';

/// 결과 화면·보드·공유 카드가 같은 별과 선을 그린다.
abstract final class PathSkyArt {
  static const night = [Color(0xFF070D22), Color(0xFF13204A)];

  /// 별이 [area] 안에 들어오게 놓는 자리와 칸 하나의 길이.
  /// 짧은 길이 지나치게 커지지 않도록 [maxUnit]을 넘기지 않는다.
  static ({List<Offset> at, double unit}) fit(
    PathConstellation path,
    Rect area, {
    required double maxUnit,
  }) {
    final bounds = path.bounds;
    final unit = [
      maxUnit,
      if (bounds.width > 0) area.width / bounds.width,
      if (bounds.height > 0) area.height / bounds.height,
    ].reduce(math.min);
    return (
      at: [
        for (final star in path.stars)
          area.center + (star.at - bounds.center) * unit,
      ],
      unit: unit,
    );
  }

  /// 밤하늘 바탕과 잔별. 잔별 자리는 늘 같고, 글자가 놓일 [keepClear]는 비운다.
  static void backdrop(
    Canvas canvas,
    Rect rect, {
    double opacity = 1,
    Rect? keepClear,
  }) {
    if (opacity <= 0) return;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, [
          for (final color in night) color.withValues(alpha: opacity),
        ]),
    );
    final dust = Paint();
    final count = (rect.width * rect.height / 1500).clamp(18, 90).toInt();
    final size = (rect.shortestSide / 260).clamp(.5, 3.2);
    for (var i = 3; i < count + 3; i++) {
      // 고르게 퍼지는 수열에 작은 흔들림을 더해 줄지어 보이지 않게 한다.
      final x = (i * .7548776662 + .06 * math.sin(i * 12.9)) % 1;
      final y = (i * .5698402910 + .06 * math.cos(i * 78.2)) % 1;
      final at = rect.topLeft + Offset(x * rect.width, y * rect.height);
      if (keepClear?.contains(at) ?? false) continue;
      canvas.drawCircle(
        at,
        size * (i % 5 == 0 ? 1.5 : .9),
        dust
          ..color = Colors.white.withValues(
            alpha: opacity * (i % 5 == 0 ? .42 : .2),
          ),
      );
    }
  }

  /// [reveal]이 0에서 1로 가는 동안 실제로 움직인 순서대로 선이 자란다.
  static void path(
    Canvas canvas,
    PathConstellation path,
    List<Offset> at,
    double unit,
    GameColors colors, {
    double reveal = 1,
  }) {
    if (path.isEmpty || reveal <= 0) return;
    final time = reveal.clamp(0.0, 1.0) * path.moves;
    final paint = Paint()
      ..isAntiAlias = true
      ..strokeCap = StrokeCap.round;
    // 룬석의 길을 먼저 깔고 리크의 길을 그 위에 밝힌다.
    for (final hero in const [false, true]) {
      final color = hero ? colors.reward : colors.echo;
      for (final link in path.links) {
        if (link.hero != hero) continue;
        final grow = (time - link.step).clamp(0.0, 1.0);
        if (grow <= 0) continue;
        final from = at[link.from];
        final to = Offset.lerp(from, at[link.to], grow)!;
        if (hero) {
          canvas.drawLine(
            from,
            to,
            paint
              ..color = color.withValues(alpha: .16)
              ..strokeWidth = math.max(4, unit * .15),
          );
        }
        canvas.drawLine(
          from,
          to,
          paint
            ..color = color.withValues(alpha: hero ? .88 : .42)
            ..strokeWidth = math.max(1, unit * (hero ? .036 : .024)),
        );
      }
    }
    for (final (i, star) in path.stars.indexed) {
      final shown = star.step == 0
          ? 1.0
          : (time - star.step + .35).clamp(0.0, .35) / .35;
      if (shown <= 0) continue;
      final goal = i == path.goalStar;
      final color = star.hero
          ? Color.lerp(colors.reward, Colors.white, goal ? .2 : .5)!
          : colors.echo;
      // 여러 번 지난 별일수록 크다. 별문은 이미 가장 커서 더 키우지 않는다.
      final weight = goal ? 1.0 : 1 + math.min(star.visits - 1, 3) * .14;
      final radius =
          math.max(
            star.hero ? 2.6 : 1.7,
            unit * (goal ? .2 : (star.hero ? .115 : .07)),
          ) *
          weight *
          shown;
      canvas.drawCircle(
        at[i],
        radius * 2.6,
        paint
          ..shader = ui.Gradient.radial(at[i], radius * 2.6, [
            color.withValues(alpha: goal ? .55 : .34),
            color.withValues(alpha: 0),
          ]),
      );
      paint.shader = null;
      if (star.hero) {
        canvas.drawPath(
          _sparkle(at[i], radius * (goal ? 1.9 : 1.5)),
          paint..color = color,
        );
      }
      canvas.drawCircle(at[i], radius * .62, paint..color = color);
    }
  }

  static Path _sparkle(Offset center, double radius) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final point =
          center +
          Offset(math.cos(angle), math.sin(angle)) *
              (i.isEven ? radius : radius * .24);
      i == 0
          ? path.moveTo(point.dx, point.dy)
          : path.lineTo(point.dx, point.dy);
    }
    return path..close();
  }
}

/// 보드가 밤하늘로 바뀌고 지나온 칸이 제자리에서 별로 켜진다.
class BoardPathPainter extends CustomPainter {
  BoardPathPainter({
    required this.path,
    required this.cell,
    required this.colors,
    required this.progress,
  });

  final PathConstellation path;
  final double cell;
  final GameColors colors;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    PathSkyArt.backdrop(
      canvas,
      Offset.zero & size,
      opacity: Curves.easeOut.transform((progress / .3).clamp(0.0, 1.0)),
    );
    // 칸 한가운데에서 시작해 별자리 자리로 살짝 흩어진다.
    final drift = Curves.easeInOut.transform(
      ((progress - .2) / .8).clamp(0.0, 1.0),
    );
    PathSkyArt.path(
      canvas,
      path,
      [
        for (final star in path.stars)
          Offset.lerp(
                Offset(star.cell.x + .5, star.cell.y + .5),
                star.at,
                drift,
              )! *
              cell,
      ],
      cell,
      colors,
      reveal: ((progress - .15) / .85).clamp(0.0, 1.0),
    );
  }

  @override
  bool shouldRepaint(covariant BoardPathPainter old) =>
      old.progress != progress ||
      old.path != path ||
      old.cell != cell ||
      old.colors != colors;
}

/// 결과 팝업 위쪽의 내 길 별자리. 누르면 공유 카드를 연다.
class PathSkyCard extends StatelessWidget {
  const PathSkyCard({
    super.key,
    required this.path,
    required this.height,
    this.onTap,
  });

  final PathConstellation path;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = GameTheme.colorsOf(context);
    final lang = Localizations.localeOf(context).languageCode;
    return Semantics(
      button: onTap != null,
      label: PathConstellationText.summary(path).resolve(lang),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: height,
                  child: CustomPaint(
                    painter: _PathSkyPainter(path: path, colors: colors),
                  ),
                ),
                ColoredBox(
                  color: PathSkyArt.night.last,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 9),
                    child: Text(
                      path.name.resolve(lang),
                      key: const ValueKey('path-constellation-name'),
                      textAlign: TextAlign.center,
                      style: GameTypography.reward.copyWith(
                        fontSize: 19,
                        color: GameColors.dark.reward,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PathSkyPainter extends CustomPainter {
  const _PathSkyPainter({required this.path, required this.colors});

  final PathConstellation path;
  final GameColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    PathSkyArt.backdrop(canvas, rect);
    final placed = PathSkyArt.fit(
      path,
      rect.deflate(math.min(22, size.height * .16)),
      maxUnit: 52,
    );
    PathSkyArt.path(canvas, path, placed.at, placed.unit, colors);
  }

  @override
  bool shouldRepaint(covariant _PathSkyPainter old) =>
      old.path != path || old.colors != colors;
}
