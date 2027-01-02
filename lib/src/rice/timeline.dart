import 'dart:collection';
import '../models/lyric/lyric_line.dart';
import '../models/lyric/parsers/lrc_lyric_parser.dart';

/// Native windows may arrive out of order after a seek. Their split points
/// move with the audio, so coverage cannot be inferred from a window number.
class RiceTimeline {
  final _windows = SplayTreeMap<int, ({int end, String lrc})>();
  List<LyricLine> lines = const [];
  String get lrc => _windows.values.map((w) => w.lrc).join();
  int get count => _windows.length;

  bool covers(int ms) {
    final key = _windows.lastKeyBefore(ms + 1);
    return key != null && ms < _windows[key]!.end;
  }

  // Use [start, end) everywhere, including in silent or untranslated gaps.
  static int activeIndex(List<LyricLine> rows, Duration position) {
    final i = _lowerBound(rows, position.inMicroseconds + 1) - 1;
    return i >= 0 && position < rows[i].endTime ? i : -1;
  }

  static int _lowerBound(List<LyricLine> rows, int micros) {
    int lo = 0, hi = rows.length;
    while (lo < hi) {
      final mid = (lo + hi) ~/ 2;
      if (rows[mid].startTime.inMicroseconds < micros) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  void put(int startMs, int endMs, String text, List<int> ends) {
    if (startMs < 0 || endMs <= startMs) return;
    final previous = _windows[startMs];
    _windows[startMs] = (end: endMs, lrc: text);
    if (text.isEmpty && previous == null) return;

    final rows = LrcLyricParser.parse(text);
    final insert = <LyricLine>[];
    for (int i = 0; i < rows.length; i++) {
      final row = rows[i];
      final start = row.startTime.inMilliseconds;
      if (start < startMs || start >= endMs) continue;
      final limit = i + 1 < rows.length
          ? rows[i + 1].startTime.inMilliseconds.clamp(start, endMs)
          : endMs;
      final end = ends.length == rows.length
          ? ends[i]
          : row.endTime.inMilliseconds;
      if (limit > start) {
        insert.add(
          row.copyWith(
            endTime: Duration(milliseconds: end.clamp(start + 1, limit)),
          ),
        );
      }
    }
    final from = _lowerBound(lines, startMs * 1000);
    final to = previous == null
        ? from
        : _lowerBound(lines, previous.end * 1000);
    lines = List.unmodifiable([
      ...lines.take(from),
      ...insert,
      ...lines.skip(to),
    ]);
  }
}
