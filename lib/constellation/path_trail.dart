import '../domain/puzzle.dart';

/// 한 수에 블록 하나가 옮겨 간 자리.
typedef PathStep = ({bool hero, Position from, Position to});

/// 한 판을 푼 길. 별자리를 만들고 저장하는 데 필요한 자리만 남긴다.
///
/// 이동 앞뒤의 블록 자리를 비교하므로 미끄럼·거울 짝·책장 문도 따로 다루지 않는다.
class PathTrail {
  const PathTrail._(this.moves);

  factory PathTrail.of(List<MoveRecord> history) => PathTrail._([
    for (final move in history)
      [
        for (final block in move.before.blocks)
          if (move.after.positionOf(block.id) case final to?
              when to != block.position)
            (hero: block.id == Level.goalBlockId, from: block.position, to: to),
      ],
  ]);

  /// 수마다 움직인 블록. 빛 교대처럼 자리가 그대로인 수는 비어 있다.
  final List<List<PathStep>> moves;

  bool get isEmpty => moves.every((steps) => steps.isEmpty);

  static final _format = RegExp(r'^(?:(?:[RB][0-9a-z]{4})*;)+$');

  /// 예: `R0010;B2131R1011;` — R은 리크, B는 룬석, 이어서 출발 칸과 도착 칸.
  /// 좌표는 한 글자(36진수)이고 `;`이 한 수의 끝이다.
  String encode() => [
    for (final steps in moves)
      '${[for (final step in steps) '${step.hero ? 'R' : 'B'}${_cell(step.from)}${_cell(step.to)}'].join()};',
  ].join();

  static String _cell(Position cell) =>
      '${cell.x.toRadixString(36)}${cell.y.toRadixString(36)}';

  /// 읽을 수 없는 글이면 null.
  static PathTrail? tryDecode(String text) {
    if (!_format.hasMatch(text)) return null;
    Position cell(String pair) =>
        Position(int.parse(pair[0], radix: 36), int.parse(pair[1], radix: 36));
    return PathTrail._([
      for (final move in text.substring(0, text.length - 1).split(';'))
        [
          for (var i = 0; i < move.length; i += 5)
            (
              hero: move[i] == 'R',
              from: cell(move.substring(i + 1, i + 3)),
              to: cell(move.substring(i + 3, i + 5)),
            ),
        ],
    ]);
  }
}
