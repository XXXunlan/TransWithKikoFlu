import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/audio_provider.dart';
import '../providers/lyric_provider.dart';
import 'controller.dart';
import 'timeline.dart';

/// A display-only projection. Never replace the upstream controller's lyrics:
/// editing, automatic loading and subtitle-library writes belong to KikoFlu.
final class LiveLyrics extends LyricState {
  LiveLyrics(RiceTimeline timeline, Duration offset)
    : super(
        lyrics: offset == Duration.zero
            ? timeline.lines
            : timeline.lines.map((line) => line.applyOffset(offset)).toList(),
        isAILyric: true,
      );

  int indexAt(Duration position) => RiceTimeline.activeIndex(lyrics, position);

  String? textAt(Duration position) {
    final i = indexAt(position);
    return i < 0 ? null : lyrics[i].text;
  }
}

/// Normal playback uses the unmodified upstream state. A user-adjusted
/// offset is applied only when the projection changes, not on every tick.
final playbackLyricsProvider = Provider<LyricState>((ref) {
  final original = ref.watch(lyricControllerProvider);
  if (!Platform.isIOS) return original;
  final rice = ref.watch(riceProvider);
  final track = ref.watch(currentTrackProvider).valueOrNull;
  if (!rice.visibleFor(track)) return original;
  return LiveLyrics(rice.timeline, original.timelineOffset);
});

final playbackLyricTextProvider = Provider<String?>((ref) {
  final state = ref.watch(playbackLyricsProvider);
  if (state is! LiveLyrics) return ref.watch(currentLyricTextProvider);
  final position = ref.watch(positionProvider).valueOrNull;
  return position == null ? null : state.textAt(position);
});

/// Preview the current cue even if the user hid the player overlay.
final ricePreviewProvider = Provider<String?>((ref) {
  final rice = ref.watch(riceProvider);
  final offset = ref.watch(
    lyricControllerProvider.select((s) => s.timelineOffset),
  );
  final position = ref.watch(positionProvider).valueOrNull;
  if (position == null) return null;
  final timeline = rice.timeline;
  final time = position - offset;
  final i = RiceTimeline.activeIndex(timeline.lines, time);
  if (i >= 0) return timeline.lines[i].text;
  if (timeline.covers(time.inMilliseconds)) return '♪';
  return rice.busy ? '正在等待当前位置的字幕…' : '当前位置暂无字幕';
});
