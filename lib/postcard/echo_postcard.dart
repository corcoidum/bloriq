import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../constellation/path_constellation.dart';
import '../constellation/path_sky.dart';
import '../design/game_theme.dart';
import '../design/star_art.dart';
import '../game/block_art.dart';
import '../game/mirror_pair_art.dart';

typedef MirrorPostcardStep = ({int pair, int dx, int dy});

/// 짝은 보드 좌표 대신 실제로 따라간 방향을 표식으로 남긴다.
class EchoPostcardData {
  const EchoPostcardData({
    required this.levelId,
    required this.moves,
    required this.bestMoves,
    required this.stars,
    required this.levelText,
    required this.movesText,
    required this.bestText,
    this.path,
    this.pathName,
    this.caption,
    this.story,
    this.mirrorSteps = const [],
  }) : assert(levelId > 0),
       assert(moves >= 0),
       assert(bestMoves >= 0),
       assert(stars >= 1 && stars <= 3);

  final int levelId;
  final int moves;
  final int bestMoves;
  final int stars;
  final String levelText;
  final String movesText;
  final String bestText;

  /// 이번 판을 푼 길. 카드의 주인공이다.
  final PathConstellation? path;
  final String? pathName, caption;
  final StoryCardContent? story;
  final List<MirrorPostcardStep> mirrorSteps;
}

class StoryCardContent {
  const StoryCardContent({
    required this.title,
    required this.detail,
    required this.quote,
    required this.portraitAssets,
    this.portraitAnchors = const [],
    this.portraitScales = const [],
  });
  final String title, detail, quote;
  final List<String> portraitAssets;
  final List<Offset> portraitAnchors;
  final List<double> portraitScales;
}

/// 같은 카드 데이터로 같은 이미지를 만든다.
class EchoPostcardPainter extends CustomPainter {
  const EchoPostcardPainter(
    this.data, {
    this.colors = GameColors.light,
    this.reveal = 1,
  });

  final EchoPostcardData data;
  final GameColors colors;

  /// 미리보기에서 별자리가 그려지는 정도. 공유 이미지는 늘 1이다.
  final double reveal;

  /// 별자리 카드는 피드에서 크게 보이는 4:5, 이야기 카드는 정사각형이다.
  static Size sizeOf(EchoPostcardData data) =>
      data.story == null ? const Size(1080, 1350) : const Size(1080, 1080);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final full = sizeOf(data);
    canvas.scale(size.width / full.width, size.height / full.height);
    canvas.clipRect(Offset.zero & full);
    canvas.drawRect(Offset.zero & full, Paint()..color = colors.background);
    if (data.story case final story?) {
      _paintStory(canvas, story);
      canvas.restore();
      return;
    }
    _paintSky(canvas);
    canvas.restore();
  }

  /// 보드는 숨기고 지나온 길만 밤하늘에 남긴다. 풀이를 그대로 보여 주지 않는다.
  void _paintSky(Canvas canvas) {
    final sky = Offset.zero & sizeOf(data);
    // 앱이 밝은 테마로 바뀌어도 밤하늘 카드는 늘 어두운 색을 쓴다.
    const night = GameColors.dark;
    PathSkyArt.backdrop(
      canvas,
      sky,
      keepClear: const Rect.fromLTRB(70, 70, 620, 215),
    );
    if (data.path case final path?) {
      final placed = PathSkyArt.fit(
        path,
        Rect.fromLTRB(150, 290, 930, data.mirrorSteps.isEmpty ? 800 : 720),
        maxUnit: 210,
      );
      PathSkyArt.path(
        canvas,
        path,
        placed.at,
        placed.unit,
        night,
        reveal: reveal,
      );
    }
    if (data.mirrorSteps.isNotEmpty) _paintMirrorSteps(canvas);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(sky.center.dx, 1290),
        width: 1900,
        height: 640,
      ),
      Paint()..color = const Color(0xFF1B2750),
    );
    // 리크와 뒤에 남은 echo가 언덕에서 제 길을 올려다본다.
    BlockArt.echo(canvas, const Offset(748, 922), 226, night);
    BlockArt.block(canvas, const Offset(850, 918), 250, night);

    _text(
      canvas,
      'BLORIQ',
      const Offset(90, 84),
      52,
      night.reward,
      FontWeight.w400,
      4,
    );
    _text(
      canvas,
      data.levelText,
      const Offset(90, 156),
      33,
      night.secondaryText,
      FontWeight.w400,
      0,
    );
    if (data.pathName case final name?) {
      _text(
        canvas,
        name,
        const Offset(90, 1046),
        72,
        night.reward,
        FontWeight.w400,
        0,
        maxWidth: 900,
      );
    }
    for (var i = 0; i < 3; i++) {
      _star(
        canvas,
        Offset(112 + i * 54, 1172),
        23,
        i < data.stars ? night.reward : night.outline.withValues(alpha: .45),
      );
    }
    _text(
      canvas,
      data.bestMoves < data.moves
          ? '${data.movesText} · ${data.bestText}'
          : data.movesText,
      const Offset(276, 1150),
      37,
      night.text,
      FontWeight.w400,
      0,
      maxWidth: 714,
    );
    if (data.caption case final caption?) {
      _text(
        canvas,
        caption,
        const Offset(90, 1216),
        33,
        night.secondaryText,
        FontWeight.w400,
        0,
        maxWidth: 900,
      );
    }
    _text(
      canvas,
      'Every Move Leaves an Echo.',
      const Offset(90, 1278),
      25,
      night.echoInk,
      FontWeight.w400,
      0,
    );
  }

  void _paintMirrorSteps(Canvas canvas) {
    final steps = data.mirrorSteps;
    final first = math.max(0, steps.length - 12);
    final width = (steps.length - first) * 57.0 + (first > 0 ? 88 : 24);
    final strip = Rect.fromCenter(
      center: const Offset(540, 800),
      width: width,
      height: 66,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(strip, const Radius.circular(24)),
      Paint()..color = const Color(0xe21b2c46),
    );
    var x = strip.left + 40;
    if (first > 0) {
      _text(
        canvas,
        '+$first',
        Offset(strip.left + 14, 785),
        23,
        Colors.white,
        FontWeight.w700,
        0,
      );
      x += 64;
    }
    for (final step in steps.skip(first)) {
      final center = Offset(x, strip.center.dy);
      MirrorPairArt.ring(
        canvas,
        Rect.fromCircle(center: center, radius: 22),
        step.pair,
        stroke: 2.6,
      );
      MirrorPairArt.arrow(
        canvas,
        center,
        Offset(step.dx.toDouble(), step.dy.toDouble()),
        24,
        step.pair,
      );
      x += 57;
    }
  }

  void _paintStory(Canvas canvas, StoryCardContent story) {
    final rect = const Rect.fromLTWH(54, 54, 972, 972);
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(rect, const Radius.circular(48)));
    canvas.drawRect(rect, Paint()..color = colors.surface);
    if (StarArt.forestImage case final image?) {
      paintImage(
        canvas: canvas,
        rect: const Rect.fromLTWH(54, 54, 972, 640),
        image: image,
        fit: BoxFit.cover,
      );
    }
    canvas.restore();
    _text(
      canvas,
      'BLORIQ',
      const Offset(100, 100),
      40,
      colors.rewardInk,
      FontWeight.w700,
      3,
    );
    final assets = story.portraitAssets;
    final count = assets.length;
    for (var i = 0; i < count; i++) {
      final image = StarArt.portraits[assets[i]];
      if (image == null) continue;
      final columns = count <= 2 ? count : 3;
      final width = count <= 2 ? 380.0 : 250.0;
      final rows = (count / columns).ceil();
      final x = (1080 - columns * width) / 2 + i % columns * width;
      final y = count <= 2 ? 245.0 : 205.0 + (i ~/ columns) * (390 / rows);
      final anchor = story.portraitAnchors.length > i
          ? story.portraitAnchors[i]
          : const Offset(.5, .5);
      final scale = story.portraitScales.length > i
          ? story.portraitScales[i]
          : 1.0;
      StarArt.draw(
        canvas,
        image,
        Rect.fromCenter(
          center: Offset(
            x + width / 2 + (.5 - anchor.dx) * width * scale,
            y + width / 2 + (.5 - anchor.dy) * width * scale,
          ),
          width: width * scale,
          height: width * scale,
        ),
      );
    }
    double wrapped(
      String value,
      double y,
      double size,
      Color color, {
      double maxHeight = 1000,
    }) {
      TextPainter layout(double fontSize) => TextPainter(
        text: TextSpan(
          text: value,
          style: TextStyle(
            fontFamily: 'NanumGothic',
            fontSize: fontSize,
            color: color,
            height: 1.35,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 870);
      var painter = layout(size);
      while (painter.height > maxHeight && size > 20) {
        painter.dispose();
        size -= 1;
        painter = layout(size);
      }
      painter.paint(canvas, Offset(105, y));
      final height = painter.height;
      painter.dispose();
      return height;
    }

    var cursor = 710.0;
    cursor += wrapped(story.title, cursor, 44, colors.text, maxHeight: 60) + 12;
    cursor +=
        wrapped(story.detail, cursor, 29, colors.secondaryText, maxHeight: 45) +
        16;
    wrapped(story.quote, cursor, 29, colors.text, maxHeight: 948 - cursor);
    wrapped('Every Move Leaves an Echo.', 970, 20, colors.secondaryText);
  }

  void _text(
    Canvas canvas,
    String text,
    Offset offset,
    double fontSize,
    Color color,
    FontWeight weight,
    double spacing, {
    double maxWidth = 870,
  }) {
    TextPainter layout(double size) => TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: GameTypography.canvasFontFamily,
          fontFamilyFallback: GameTypography.fallback,
          color: color,
          fontSize: size,
          fontWeight: weight,
          letterSpacing: spacing,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    var size = fontSize;
    var painter = layout(size);
    // 긴 이름은 자르기 전에 먼저 줄인다.
    while (painter.didExceedMaxLines && size > fontSize * .6) {
      painter.dispose();
      size -= 2;
      painter = layout(size);
    }
    painter.paint(canvas, offset);
    painter.dispose();
  }

  void _star(Canvas canvas, Offset center, double radius, Color color) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final angle = -math.pi / 2 + i * math.pi / 5;
      final r = i.isEven ? radius : radius * .45;
      final p = center + Offset(math.cos(angle) * r, math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant EchoPostcardPainter oldDelegate) =>
      oldDelegate.data != data ||
      oldDelegate.colors != colors ||
      oldDelegate.reveal != reveal;
}

/// 미리보기와 같은 painter로 [EchoPostcardPainter.sizeOf] 크기의 PNG를 만든다.
Future<Uint8List> renderEchoPostcardPng(
  EchoPostcardData data, {
  GameColors colors = GameColors.light,
}) async {
  if (data.story case final story?) {
    for (final path in story.portraitAssets) {
      await StarArt.loadPortrait(path);
    }
  }
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final size = EchoPostcardPainter.sizeOf(data);
  EchoPostcardPainter(data, colors: colors).paint(canvas, size);
  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(
      size.width.toInt(),
      size.height.toInt(),
    );
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw StateError('Could not encode postcard');
      return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
    } finally {
      image.dispose();
    }
  } finally {
    picture.dispose();
  }
}

/// Android 시스템 공유 시트에 PNG만 전달한다.
Future<void> shareEchoPostcard(Uint8List png, {Rect? origin}) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(png, mimeType: 'image/png')],
      fileNameOverrides: ['bloriq-my-constellation.png'],
      sharePositionOrigin: origin,
    ),
  );
}

class EchoPostcardDialog extends StatefulWidget {
  const EchoPostcardDialog({
    super.key,
    required this.data,
    required this.title,
    required this.shareLabel,
    required this.closeLabel,
    required this.errorLabel,
    this.share = shareEchoPostcard,
    this.onShareTap,
    this.animate = false,
  });

  /// 열릴 때 별자리를 걸은 순서대로 다시 그린다.
  final bool animate;

  final EchoPostcardData data;
  final VoidCallback? onShareTap;
  final String title;
  final String shareLabel;
  final String closeLabel;
  final String errorLabel;
  final Future<void> Function(Uint8List png, {Rect? origin}) share;

  @override
  State<EchoPostcardDialog> createState() => _EchoPostcardDialogState();
}

class _EchoPostcardDialogState extends State<EchoPostcardDialog> {
  bool _sharing = false;
  bool _failed = false;

  Future<void> _share() async {
    if (_sharing) return;
    widget.onShareTap?.call();
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    setState(() {
      _sharing = true;
      _failed = false;
    });
    try {
      final png = await renderEchoPostcardPng(
        widget.data,
        colors: GameTheme.colorsOf(context),
      );
      await widget.share(png, origin: origin);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    icon: const Icon(Icons.auto_awesome_outlined),
    title: Text(widget.title),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            image: true,
            label: widget.data.story == null
                ? '${widget.data.pathName == null ? '' : '${widget.data.pathName}, '}'
                      '${widget.data.levelText}, ${widget.data.movesText}, ${widget.data.bestText}, ${widget.data.stars}/3'
                : '${widget.data.story!.title}, ${widget.data.story!.detail}, ${widget.data.story!.quote}',
            child: AspectRatio(
              aspectRatio: EchoPostcardPainter.sizeOf(widget.data).aspectRatio,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: widget.animate ? 0 : 1, end: 1),
                  duration: widget.animate
                      ? GameEffects.pathDrawDuration
                      : Duration.zero,
                  builder: (context, reveal, _) => CustomPaint(
                    painter: EchoPostcardPainter(
                      widget.data,
                      colors: GameTheme.colorsOf(context),
                      reveal: reveal,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_failed)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                widget.errorLabel,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(widget.closeLabel),
      ),
      FilledButton.icon(
        onPressed: _sharing ? null : _share,
        icon: _sharing
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.ios_share),
        label: Text(widget.shareLabel),
      ),
    ],
  );
}
