import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kikoeru_flutter/src/fork/info.dart';
import 'package:kikoeru_flutter/src/providers/audio_provider.dart';
import 'package:kikoeru_flutter/src/providers/lyric_provider.dart';
import 'package:kikoeru_flutter/src/rice/feature.dart';
import 'package:kikoeru_flutter/src/rice/model_download.dart';
import 'package:kikoeru_flutter/src/rice/timeline.dart';

void main() {
  test('live cues honor offset and preserve original export timestamps', () {
    final t = RiceTimeline()..put(0, 26000, '[00:01.00]你好\n', [1900]);
    final state = LiveLyrics(t, const Duration(milliseconds: 200));
    expect(state.textAt(const Duration(milliseconds: 1199)), isNull);
    expect(state.textAt(const Duration(milliseconds: 1200)), '你好');
    expect(state.textAt(const Duration(milliseconds: 2100)), isNull);
    expect(state.indexAt(const Duration(seconds: 9)), -1);
    expect(t.lrc, '[00:01.00]你好\n');
    expect(t.lines.single.startTime.inMilliseconds, 1000);
  });

  test('normal playback delegates text to the upstream provider', () {
    final container = ProviderContainer(
      overrides: [
        playbackLyricsProvider.overrideWithValue(LyricState()),
        currentLyricTextProvider.overrideWithValue('原字幕'),
      ],
    );
    addTearDown(container.dispose);
    expect(container.read(playbackLyricTextProvider), '原字幕');
  });

  test(
    'live text follows the current position instead of the last cue',
    () async {
      final t = RiceTimeline()
        ..put(0, 26000, '[00:01.00]第一句\n[00:03.00]第二句\n', [1800, 4100]);
      final container = ProviderContainer(
        overrides: [
          playbackLyricsProvider.overrideWithValue(
            LiveLyrics(t, Duration.zero),
          ),
          positionProvider.overrideWith(
            (ref) => Stream.value(const Duration(milliseconds: 1200)),
          ),
          currentLyricTextProvider.overrideWithValue('原字幕'),
        ],
      );
      addTearDown(container.dispose);
      await container.read(positionProvider.future);
      expect(container.read(playbackLyricTextProvider), '第一句');
    },
  );

  test('release and model downloads point to the fork', () {
    expect(ForkInfo.version('4.0.0'), '4.0');
    expect(ForkInfo.version('4.0.1'), '4.0.1');
    expect(
      ForkInfo.latest,
      'https://github.com/XXXunlan/TransWithKikoFlu/releases/latest',
    );
    expect(
      ModelDownload.source.toString(),
      '${ForkInfo.url}/releases/download/model-chickenrice-v2-q5-0/ChickenRice-v2-q5_0.bin',
    );
  });
}
