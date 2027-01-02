# 同步 KikoFlu 更新

本分支从 [pa-jesusf/KikoFlu 3.8.2](https://github.com/pa-jesusf/KikoFlu/tree/d441c7e8df1b4372b1af2d9d1653fd6221dd82a7) 分出。同步时保留 Git 合并历史，下一次预检就能从最近的共同祖先开始比较。

## 先检查上游更新

首次配置时运行 `git remote add upstream https://github.com/pa-jesusf/KikoFlu.git`。此后在干净的主分支上执行以下命令。

```bash
git fetch upstream main
python3 tools/check_upstream.py upstream/main
```

脚本使用 Python 3 和 Git 2.38 或更高版本。它比较两端已提交的改动，并用 `git merge-tree` 模拟合并，不切换分支、不改工作区或暂存区，也不会推送。退出码 0 表示没有文本冲突，1 表示有冲突，其他值表示检查失败。

如果有更新，在独立分支上处理。

```bash
git switch -c sync/kikoflu
git merge --no-commit --no-ff upstream/main
```

## 合并时检查哪些文件

| 位置 | 维护方式 |
| --- | --- |
| [播放器接入点](../lib/src/rice/feature.dart) | 完整播放器、迷你播放器和字幕组件通过它读取字幕。保留 iOS 波形按钮和显示层，原字幕的加载、编辑和保存继续走上游。 |
| [字幕适配](../lib/src/rice/playback.dart) | 原版的 `lyric_provider.dart` 可直接跟随上游。若上游调整字幕状态或播放位置接口，优先在这里适配。 |
| [转译模块](../lib/src/rice/) 与 [iOS 实现](../ios/Runner/Rice/) | 保留 Dart 通道、模型下载、时间轴、原生推理与许可。检查 AppDelegate 注册、桥接头、Runner 的源码和资源引用。 |
| [分支配置](../lib/src/fork/) | 检查应用名、源码地址、版本显示、更新与模型下载地址。保留关于页的开源声明。 |
| [打包流程](../.github/workflows/ios.yml) | 检查两个包名、模型和框架校验、版本号及发布条件。检查新增资源和 [NOTICE](../NOTICE.md)，避免重新打包已排除的资源。 |

## 合并后验证

```bash
flutter pub get
dart analyze lib/src/rice lib/src/fork lib/src/screens/audio_player_screen.dart lib/src/widgets/mini_player.dart lib/src/widgets/player/lyric_display_widget.dart
flutter test test/rice_playback_test.dart
dart --enable-asserts tools/rice_timeline_test.dart
dart --enable-asserts tools/rice_download_test.dart
c++ -std=c++17 tools/rice_window_test.cpp -o /tmp/rice-plan && /tmp/rice-plan
```

在 iPhone 上检查普通字幕、手动调轴、边听边译、跳转、切歌取消、关闭中文后恢复原字幕和 LRC 导出。确认后再提交合并并发起 PR。合并到 main 后，涉及 iOS、lib 或 tools 的更新会触发构建与发布。
