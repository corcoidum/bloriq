import 'package:flutter/material.dart';

/// 색의 역할은 모든 스테이지에서 고정하고 테마별 명도만 조정한다.
@immutable
class GameColors {
  const GameColors({
    required this.background,
    required this.surface,
    required this.boardSurface,
    required this.tileTop,
    required this.tileBottom,
    required this.primary,
    required this.echo,
    required this.goal,
    required this.reward,
    required this.text,
    required this.secondaryText,
    required this.slate,
    required this.cyan,
    required this.error,
    required this.primaryInk,
    required this.echoInk,
    required this.goalInk,
    required this.rewardInk,
    required this.outline,
    required this.highlight,
    required this.blockSymbol,
  });

  final Color background;
  final Color surface;
  final Color boardSurface;
  final Color tileTop;
  final Color tileBottom;
  final Color primary;
  final Color echo;
  final Color goal;
  final Color reward;
  final Color text;
  final Color secondaryText;
  final Color slate;
  final Color cyan;
  final Color error;

  /// 밝은 브랜드 색은 면에 사용하고, 작은 글자는 대비가 높은 ink를 쓴다.
  final Color primaryInk;
  final Color echoInk;
  final Color goalInk;
  final Color rewardInk;
  final Color outline;
  final Color highlight;
  final Color blockSymbol;

  static const light = GameColors(
    background: Color(0xFFF6F2E9),
    surface: Color(0xFFFFFAF2),
    boardSurface: Color(0xFFB6BCD1),
    tileTop: Color(0xFFF6F2E9),
    tileBottom: Color(0xFFE5E6EE),
    primary: Color(0xFF6C83BE),
    echo: Color(0xFF9472CC),
    goal: Color(0xFF8BDBB9),
    reward: Color(0xFFF0C97E),
    text: Color(0xFF25314B),
    secondaryText: Color(0xFF515C75),
    slate: Color(0xFF687891),
    cyan: Color(0xFF236A79),
    error: Color(0xFFB43E52),
    primaryInk: Color(0xFF3F5590),
    echoInk: Color(0xFF68429B),
    goalInk: Color(0xFF22654F),
    rewardInk: Color(0xFF75500D),
    outline: Color(0xFF707B9C),
    highlight: Color(0xFFFFFAF2),
    blockSymbol: Color(0xFF101827),
  );

  static const dark = GameColors(
    background: Color(0xFF0D172C),
    surface: Color(0xFF1B2639),
    boardSurface: Color(0xFF141F3B),
    tileTop: Color(0xFF223254),
    tileBottom: Color(0xFF1D2B4B),
    primary: Color(0xFFA9B6EF),
    echo: Color(0xFF79D6E4),
    goal: Color(0xFF99E0BF),
    reward: Color(0xFFF3D18B),
    text: Color(0xFFFFF1D3),
    secondaryText: Color(0xFFBDC4E6),
    slate: Color(0xFF536886),
    cyan: Color(0xFF91D7E2),
    error: Color(0xFFFFADB8),
    primaryInk: Color(0xFFA9B6EF),
    echoInk: Color(0xFF9EE8F0),
    goalInk: Color(0xFF99E0BF),
    rewardInk: Color(0xFFF3D18B),
    outline: Color(0xFF727E99),
    highlight: Color(0xFFFFF1D3),
    blockSymbol: Color(0xFF101C38),
  );
}

/// 글꼴 두 단계:
/// - 제목·숫자·버튼·라벨: 주아(Jua) — 둥글고 통통한 게임 글씨.
/// - 본문·대사·설명: 고운돋움(Gowun Dodum) — 작은 크기에서도 또렷한 돋움.
///   손글씨(감자꽃)는 작은 글씨에서 읽기 어려워 쓰지 않는다.
/// - 두 글꼴에 없는 기호는 나눔고딕으로 채운다.
abstract final class GameTypography {
  static const canvasFontFamily = 'Jua';
  static const storyFontFamily = 'GowunDodum';
  static const fallback = ['GowunDodum', 'NanumGothic'];

  static const brand = TextStyle(
    fontFamily: canvasFontFamily,
    fontFamilyFallback: fallback,
    fontSize: 23,
    fontWeight: FontWeight.w400,
    letterSpacing: 2,
  );
  static const reward = TextStyle(
    fontFamily: canvasFontFamily,
    fontFamilyFallback: fallback,
    fontSize: 28,
    fontWeight: FontWeight.w400,
  );

  /// 판 아래 설명·결과 팝업 본문·정령 대사용 본문 글꼴.
  static const body = TextStyle(
    fontFamily: storyFontFamily,
    fontFamilyFallback: fallback,
    fontSize: 15,
    height: 1.3,
  );

  /// 버튼·라벨·작은 수치. 주아는 굵기가 하나라 가짜 굵게를 쓰지 않는다.
  static const label = TextStyle(
    fontFamily: canvasFontFamily,
    fontFamilyFallback: fallback,
    fontSize: 15,
    fontWeight: FontWeight.w400,
  );
}

abstract final class GameSpacing {
  static const tiny = 4.0;
  static const small = 8.0;
  static const medium = 12.0;
  static const page = 16.0;
  static const large = 24.0;
  static const radius = 20.0;
  static const maxBoardWidth = 460.0;
}

abstract final class GameEffects {
  static const dragThresholdFraction = .24;
  static const introDuration = Duration(seconds: 4);
  static const moveDuration = Duration(milliseconds: 220);
  static const celebrationDuration = Duration(milliseconds: 1450);

  /// 별자리 완성은 수호 정령 발견과 같은 길이를 쓴다. 새 별은 기본 축하 안에 켜진다.
  static const constellationCompleteDuration = Duration(milliseconds: 2200);

  /// 결과 팝업보다 먼저 보드가 밤하늘로 바뀌며 지나온 길이 켜지는 시간.
  static const pathSkyLead = Duration(milliseconds: 750);
  static const pathSkyStart = Duration(milliseconds: 380);

  /// 공유 카드에서 별자리를 다시 그리는 시간.
  static const pathDrawDuration = Duration(milliseconds: 2400);
  static const panelDuration = Duration(milliseconds: 200);
  static const particleCount = 16;
}

abstract final class GameTheme {
  static ThemeData get light => _build(Brightness.light, GameColors.light);
  static ThemeData get dark => _build(Brightness.dark, GameColors.dark);

  static GameColors colorsOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? GameColors.dark
      : GameColors.light;

  static BoxDecoration surfaceDecoration(GameColors colors, {Color? accent}) =>
      BoxDecoration(
        color: colors.surface.withValues(alpha: .96),
        borderRadius: BorderRadius.circular(GameSpacing.radius),
        border: Border.all(
          color: (accent ?? colors.outline).withValues(
            alpha: accent == null ? .22 : .55,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: colors.blockSymbol.withValues(alpha: .06),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      );

  static ThemeData _build(Brightness brightness, GameColors colors) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: colors.primary,
          brightness: brightness,
        ).copyWith(
          primary: brightness == Brightness.dark
              ? colors.reward
              : colors.primaryInk,
          onPrimary: brightness == Brightness.dark
              ? colors.blockSymbol
              : colors.surface,
          secondary: colors.echo,
          onSecondary: colors.blockSymbol,
          tertiary: colors.goalInk,
          onTertiary: brightness == Brightness.dark
              ? colors.blockSymbol
              : colors.surface,
          surface: colors.surface,
          onSurface: colors.text,
          onSurfaceVariant: colors.secondaryText,
          outline: colors.outline,
          error: colors.error,
          surfaceTint: Colors.transparent,
        );
    final base = ThemeData(
      useMaterial3: true,
      // 기본 글은 고운돋움, 제목·라벨은 아래에서 주아로 바꾼다.
      fontFamily: GameTypography.storyFontFamily,
      fontFamilyFallback: GameTypography.fallback,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: colors.background,
      canvasColor: colors.surface,
    );
    TextStyle? jua(TextStyle? style) => style?.copyWith(
      fontFamily: GameTypography.canvasFontFamily,
      fontFamilyFallback: GameTypography.fallback,
      fontWeight: FontWeight.w400,
    );
    final text = base.textTheme;
    return base.copyWith(
      textTheme: text
          .copyWith(
            displayLarge: jua(text.displayLarge),
            displayMedium: jua(text.displayMedium),
            displaySmall: jua(text.displaySmall),
            headlineLarge: jua(text.headlineLarge),
            headlineMedium: jua(text.headlineMedium),
            headlineSmall: jua(text.headlineSmall),
            titleLarge: jua(text.titleLarge),
            titleMedium: jua(text.titleMedium),
            titleSmall: jua(text.titleSmall),
            labelLarge: jua(text.labelLarge),
            labelMedium: jua(text.labelMedium),
            labelSmall: jua(text.labelSmall),
          )
          .apply(bodyColor: colors.text, displayColor: colors.text),
      iconTheme: IconThemeData(color: colors.rewardInk),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      dividerColor: colors.outline.withValues(alpha: .3),
      dialogTheme: DialogThemeData(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: jua(base.textTheme.titleLarge)
            ?.copyWith(color: colors.text),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GameSpacing.radius),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colors.surface,
        surfaceTintColor: Colors.transparent,
        textStyle: base.textTheme.bodyLarge?.copyWith(color: colors.text),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: GameSpacing.page),
          textStyle: GameTypography.label,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: colors.primaryInk,
          side: BorderSide(color: colors.outline),
          backgroundColor: colors.surface.withValues(alpha: .72),
          textStyle: GameTypography.label,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      // 알림이 아래 버튼(되돌리기·다시 시작)을 덮지 않도록 띄운다.
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        insetPadding: EdgeInsets.fromLTRB(16, 0, 16, 84),
      ),
    );
  }
}
