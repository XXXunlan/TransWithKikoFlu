import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/audio_provider.dart';
import '../providers/lyric_provider.dart';
import 'controller.dart';
import 'timeline.dart';

class RiceButton extends ConsumerWidget {
  const RiceButton({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rice = ref.watch(riceProvider);
    return IconButton(
      tooltip: rice.busy ? rice.status : '离线转译',
      icon: rice.busy
          ? SizedBox.square(
              dimension: 23,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                value: rice.progress > 0 ? rice.progress : null,
              ),
            )
          : const Icon(Icons.graphic_eq_rounded),
      onPressed: () {
        unawaited(rice.refresh());
        showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (_) => const _Panel(),
        );
      },
    );
  }
}

class _Panel extends ConsumerWidget {
  const _Panel();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rice = ref.watch(riceProvider);
    final audio = ref.watch(currentTrackProvider).valueOrNull;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canStart = rice.ready && !rice.busy && audio != null;
    final lines = rice.timeline.lines;
    final same = audio == rice.track;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .82,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
          children: [
            Text('离线转译', style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              audio?.title ?? '请先打开一条音轨',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        rice.ready
                            ? Icons.check_circle_outline
                            : Icons.download_outlined,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '海南鸡 V2 · Q5',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      TextButton(
                        onPressed: rice.busy ? null : rice.pick,
                        child: Text(
                          rice.missing != 0
                              ? '导入 Part${rice.missing}'
                              : rice.ready
                              ? '重新导入'
                              : '导入模型',
                        ),
                      ),
                    ],
                  ),
                  if (!rice.ready && !rice.busy) ...[
                    FilledButton.tonalIcon(
                      onPressed: rice.download,
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('下载并安装 · 1.08 GB'),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '从 GitHub 下载，请保持前台并预留约 2.3 GB 空间。已有 BIN 或两份 ZIP 可直接导入。',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  if (rice.downloading)
                    TextButton(
                      onPressed: rice.pauseDownload,
                      child: const Text('暂停下载'),
                    ),
                  if (rice.busy)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: LinearProgressIndicator(
                        value: rice.progress == 0 ? null : rice.progress,
                      ),
                    ),
                  Text(rice.status, style: theme.textTheme.bodyMedium),
                  if (same &&
                      !rice.importing &&
                      (rice.busy || lines.isNotEmpty))
                    const _CurrentSubtitle(),
                ],
              ),
            ),
            if (rice.busy && !rice.importing) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: rice.stopping ? null : rice.cancel,
                child: const Text('停止转译'),
              ),
              Text('收起面板后可以继续看字幕，请保持应用在前台。', style: theme.textTheme.bodySmall),
            ],
            if (same && lines.isNotEmpty)
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('在播放器显示中文'),
                value: rice.show,
                onChanged: (v) => rice.select(display: v),
              ),
            if (!rice.busy && lines.isNotEmpty)
              TextButton.icon(
                onPressed: rice.share,
                icon: const Icon(Icons.ios_share),
                label: Text(rice.progress < 1 ? '导出已译部分' : '分享 LRC'),
              ),
            if (!rice.busy) ...[
              const SizedBox(height: 14),
              FilledButton.icon(
                icon: const Icon(Icons.headphones),
                label: const Text('边听边译'),
                onPressed: !canStart
                    ? null
                    : () {
                        unawaited(rice.start(audio, listen: true));
                      },
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.subtitles_outlined),
                label: const Text('整轨转译并保存 LRC'),
                onPressed: !canStart
                    ? null
                    : () => rice.start(audio, listen: false),
              ),
              const SizedBox(height: 6),
              Text(
                '使用本地、下载或完整缓存的音轨。边听边译会先短暂停播，优先翻译当前位置，再自动播放。完成后保存到字幕库。',
                style: theme.textTheme.bodySmall,
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Metal 加速'),
                subtitle: const Text('默认用两个 CPU 线程，给界面留出 GPU。若转译跟不上播放，可开启加速。'),
                value: rice.metal,
                onChanged: (v) => rice.select(useMetal: v),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('自动控温'),
                value: rice.cool,
                onChanged: (v) => rice.select(useCool: v),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('过滤无对白片段'),
                subtitle: const Text('若漏掉耳语，请关掉过滤。'),
                value: rice.vad,
                onChanged: (v) => rice.select(useVad: v),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Subscribe only the preview to playback ticks, not the whole settings sheet.
class _CurrentSubtitle extends ConsumerWidget {
  const _CurrentSubtitle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rice = ref.watch(riceProvider);
    final offset = ref.watch(
      lyricControllerProvider.select((s) => s.timelineOffset),
    );
    final position = ref.watch(positionProvider).valueOrNull;
    if (position == null) return const SizedBox.shrink();
    final timeline = rice.timeline;
    final time = position - offset;
    final index = RiceTimeline.activeIndex(timeline.lines, time);
    final String text;
    if (index >= 0) {
      text = timeline.lines[index].text;
    } else if (timeline.covers(time.inMilliseconds)) {
      text = '♪';
    } else {
      text = rice.busy ? '正在等待当前位置的字幕…' : '当前位置暂无字幕';
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(text, textAlign: TextAlign.center),
    );
  }
}
