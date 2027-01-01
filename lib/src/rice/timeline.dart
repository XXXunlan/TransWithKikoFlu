import 'dart:collection';
import '../models/lyric/lyric_line.dart';
import '../models/lyric/parsers/lrc_lyric_parser.dart';

/// Windows may finish in a different order from the original audio.
class RiceTimeline {
  static const windowMs = 26000;
  final _windows = SplayTreeMap<int, String>();
  List<LyricLine> lines = const [];
  String get lrc => _windows.values.join();
  int get count => _windows.length;
  bool covers(int ms) => _windows.containsKey(ms ~/ windowMs);
  void put(int i, String text) {
    _windows[i] = text;
    final merged = <LyricLine>[];
    for (final entry in _windows.entries) {
      if (entry.value.isEmpty) continue;
      final rows = LrcLyricParser.parse(entry.value);
      if (rows.isEmpty) continue;
      if (merged.isNotEmpty &&
          rows.first.startTime - merged.last.startTime <
              const Duration(seconds: 6)) {
        merged.last = merged.last.copyWith(endTime: rows.first.startTime);
      }
      merged.addAll(rows);
    }
    lines = List.unmodifiable(merged);
  }
}
