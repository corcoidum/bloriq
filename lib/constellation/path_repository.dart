import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/puzzle.dart';
import 'path_constellation.dart';
import 'path_trail.dart';

/// 캠페인 판마다 가장 짧게 푼 길 하나를 보존한다. 엔딩에서 별자리로 모은다.
///
/// 기록·보상과 무관한 별도 키라서, 읽거나 쓰지 못해도 진행은 그대로다.
class PathRepository {
  PathRepository._(this._trails, this._write);

  factory PathRepository.memory() => PathRepository._({}, (_) async => true);

  static const storageKey = 'bloriq.paths.v1';

  /// null이면 읽을 수 없는 원문이 있어 덮어쓰지 않는다.
  final Future<bool> Function(String snapshot)? _write;
  final Map<String, String> _trails;
  Future<void> _queue = Future.value();

  static Future<PathRepository> load({
    Future<bool> Function(String key, String snapshot)? writer,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(storageKey);
      final trails = <String, String>{};
      if (raw != null) {
        final data = jsonDecode(raw);
        if (data is! Map || data['version'] != 1 || data['paths'] is! Map) {
          throw const FormatException('Invalid paths');
        }
        for (final entry in (data['paths'] as Map).entries) {
          trails[entry.key as String] = entry.value as String;
        }
      }
      return PathRepository._(
        trails,
        (snapshot) =>
            writer?.call(storageKey, snapshot) ??
            prefs.setString(storageKey, snapshot),
      );
    } on Object catch (error) {
      debugPrint('Paths unavailable: $error');
      return PathRepository._({}, null);
    }
  }

  static String _key(Level level) => '${level.id}:${level.revision}';

  /// 저장한 길의 별자리. 다시 만든 판의 옛 길은 섞지 않는다.
  PathConstellation? forLevel(Level level) {
    final text = _trails[_key(level)];
    final trail = text == null ? null : PathTrail.tryDecode(text);
    return trail == null || trail.isEmpty
        ? null
        : PathConstellation.trail(trail, minimumMoves: level.minimumMoves);
  }

  /// 더 짧은 길이 이미 있으면 그대로 둔다. 같은 수로 다시 풀면 새 길로 바꾼다.
  /// 저장에 실패해도 이번 실행 동안은 남고, 다음 저장 때 함께 쓴다.
  Future<bool> record(Level level, List<MoveRecord> history) {
    final trail = PathTrail.of(history);
    if (trail.isEmpty) return Future.value(false);
    final key = _key(level);
    final previous = switch (_trails[key]) {
      final text? => PathTrail.tryDecode(text),
      null => null,
    };
    if (previous == null || trail.moves.length <= previous.moves.length) {
      _trails[key] = trail.encode();
    }
    return _persist();
  }

  Future<bool> _persist() {
    final write = _write;
    if (write == null) return Future.value(false);
    final task = _queue.then((_) async {
      try {
        return await write(jsonEncode({'version': 1, 'paths': _trails}));
      } on Object catch (error) {
        debugPrint('Path save failed: $error');
        return false;
      }
    });
    _queue = task.then<void>((_) {});
    return task;
  }

  Future<void> flush() => _queue;
}
