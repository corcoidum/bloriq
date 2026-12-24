import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../design/game_theme.dart';
import '../l10n/app_localizations.dart';

/// 보드 위 가운데에 뜨는 결과 팝업 카드.
/// 연출은 표시만 담당한다. 별 계산과 기록 저장은 호출자가 즉시 완료한다.
class VictoryPanel extends StatelessWidget {
  const VictoryPanel({
    super.key,
    required this.progress,
    required this.stars,
    required this.isNewBest,
    required this.reduceMotion,
    required this.onSkip,
    required this.result,
    required this.actions,
    this.sky,
    this.constellation,
    this.reward,
    this.heading,
  });

  final double progress;
  final int? stars;
  final String? heading;
  final bool isNewBest;
  final bool reduceMotion;
  final VoidCallback onSkip;
  final Widget result;

  /// 카드 아래에 늘 보이는 버튼 묶음. 발견 이야기 중에도 바로 넘어갈 수 있다.
  final Widget actions;

  /// 이번 판을 푼 길로 만든 별자리. 카드 맨 위에 먼저 보인다.
  final Widget? sky;

  /// 새로 켜진 별자리. 같은 결과 패널 안에 표시한다.
  final Widget? constellation;

  /// 경험치·별가루·레벨 업 같은 성장 보상.
  final Widget? reward;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final colors = GameTheme.colorsOf(context);
    final panel = reduceMotion ? 1.0 : ((progress - .78) / .22).clamp(0.0, 1.0);
    // 별문이 밝아진 뒤 결과가 빛 속에서 떠오른다.
    final appear = reduceMotion ? 1.0 : ((progress - .26) / .2).clamp(0.0, 1.0);
    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(colors.surface, colors.highlight, .06)!,
            colors.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: colors.reward.withValues(alpha: .6),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.reward.withValues(alpha: .22),
            blurRadius: 30,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: .35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: _content(context, t, colors, panel),
    );
    return Opacity(
      opacity: appear,
      child: Transform.translate(
        offset: Offset(0, 12 * (1 - Curves.easeOutCubic.transform(appear))),
        child: card,
      ),
    );
  }

  Widget _content(
    BuildContext context,
    AppLocalizations t,
    GameColors colors,
    double panel,
  ) {
    final stars = this.stars;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (sky case final sky?) ...[
          sky,
          const SizedBox(height: GameSpacing.small),
        ],
        Semantics(
          liveRegion: true,
          child: Text(
            heading ?? t.complete,
            textAlign: TextAlign.center,
            style: GameTypography.reward.copyWith(
              color: colors.rewardInk,
              fontSize: 28,
            ),
          ),
        ),
        const SizedBox(height: GameSpacing.small),
        if (stars != null)
          Semantics(
            label: t.starsLabel(stars),
            excludeSemantics: true,
            child: SizedBox(
              height: math.max(52, MediaQuery.textScalerOf(context).scale(44)),
              child: progress >= 1 || reduceMotion
                  ? Center(
                      child: Text(
                        '${'★' * stars}${'☆' * (3 - stars)}',
                        style: GameTypography.reward.copyWith(
                          color: colors.rewardInk,
                          fontSize: 40,
                          height: 1.1,
                        ),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (index) {
                        final reveal = ((progress - (.42 + index * .14)) / .12)
                            .clamp(0.0, 1.0);
                        final earned = index < stars;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Transform.scale(
                            scale: earned
                                ? .8 + .2 * Curves.easeOutBack.transform(reveal)
                                : 1,
                            child: Icon(
                              earned && reveal > 0
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              size: 46,
                              color: earned && reveal > 0
                                  ? colors.reward
                                  : colors.outline,
                            ),
                          ),
                        );
                      }),
                    ),
            ),
          ),
        if (progress < 1 && !reduceMotion)
          TextButton.icon(
            key: const ValueKey('skip-celebration'),
            onPressed: onSkip,
            icon: const Icon(Icons.skip_next_rounded),
            label: Text(t.skipCelebration),
          ),
        if (panel > 0)
          Opacity(
            opacity: panel,
            child: Transform.translate(
              offset: Offset(0, reduceMotion ? 0 : 8 * (1 - panel)),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    result,
                    if (isNewBest) ...[
                      const SizedBox(height: GameSpacing.tiny),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.reward.withValues(alpha: .14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Transform.scale(
                              scale: reduceMotion
                                  ? 1
                                  : 1 + .12 * math.sin(panel * math.pi),
                              child: Icon(
                                Icons.auto_awesome,
                                color: colors.rewardInk,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                t.newBest,
                                style: GameTypography.label.copyWith(
                                  color: colors.rewardInk,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: GameSpacing.small),
                    ?reward,
                    ?constellation,
                    const SizedBox(height: GameSpacing.medium),
                    actions,
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
