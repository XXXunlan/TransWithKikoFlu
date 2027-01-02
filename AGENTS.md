# TransWithKikoFlu 开发指南

这是 [XXXunlan/TransWithKikoFlu](https://github.com/XXXunlan/TransWithKikoFlu) 的公开仓库。日常开发从本分支的最新代码开始。上游为 pa-jesusf/KikoFlu，合并更新前阅读 [同步指南](docs/upstream.md)。

## 接手任务

- 先核对工作分支、最近提交和未提交改动。若使用 GitHub 连接器，按远端分支的最新提交读取文件，仅提交本次修改，避免覆盖并行工作。
- [README](README.md) 说明用户操作。[NOTICE](NOTICE.md) 记录资源来源和许可。新功能目前面向 iOS 16.4 及以上，保留上游其他平台的构建路径。
- 日语音频在设备上用海南鸡 Q5_0 模型转成中文字幕。在线音轨需先下载或完整缓存。开发和测试不需要用户的音频、账号、签名或模型权重。请使用合成数据，不要把个人文件、凭据、模型或构建产物提交到仓库。

## 云端开发与测试

Linux 环境选本仓库即可。准备 Bash、Git、Python 3、C++17 编译器、curl、unzip、xz 和 zip。安装阶段需访问 github.com、storage.googleapis.com 和 pub.dev 以获取 Flutter、Dart 及依赖。无需配置密钥或启动常驻服务。

在仓库根目录执行以下命令，每次按目的选一条。

| 命令 | 作用 |
| --- | --- |
| `bash scripts/cloud.sh setup` | 首次配置或依赖变更后使用。按 .fvmrc 安装 Flutter 到用户缓存，运行 flutter pub get 和下列全部检查。可用作 Codex Cloud 的 Install script。 |
| `bash scripts/cloud.sh check` | 复用已安装的依赖，执行核心测试、Dart 静态分析和 Flutter 播放器测试。 |
| `bash scripts/cloud.sh core` | 仅需 Python 3、C++17、Dart 3.12 和本机回环网络。验证分段、温控、字幕时间轴、断点续传和错误响应。此模式不验证 Flutter UI。 |

脚本只为自身设置 PATH。需要单独执行 flutter 或 dart 命令时，可在当前 shell 运行以下命令。

```bash
version=$(python3 -c 'import json; print(json.load(open(".fvmrc"))["flutter"])')
export PATH="${XDG_CACHE_HOME:-$HOME/.cache}/transwithkikoflu/flutter-$version/bin:$PATH"
```

## 改动位置和回归检查

- 播放器通过 `lib/src/rice/feature.dart` 接入。字幕适配在 `playback.dart`，任务和导出在 `controller.dart`，界面在 `panel.dart`。尽量把转译逻辑留在模块内，保留上游原字幕的加载、编辑和保存路径。
- 时间轴在 `lib/src/rice/timeline.dart`。按当前音轨和播放位置选择字幕，处理跳转后的乱序结果。区间左闭右开，静音处清除已结束的台词。手动调轴只影响显示，导出的 LRC 保留原始时间戳。
- 原生代码在 `ios/Runner/Rice/`。修改分段和对齐时联查 WindowPlan.hpp 与 Timing.hpp。推理留在后台队列，Flutter 回调在主线程处理。关注温控、功耗和操作流畅度。
- 下载和导入分别检查 `lib/src/rice/model_download.dart` 和 `ios/Runner/Rice/Import.hpp`。保留模型校验。分支名、仓库和更新链接集中在 `lib/src/fork/`。
- 涉及播放时，在 iPhone 上复测跳转、切歌取消、原字幕恢复、整轨和部分 LRC 导出。交付时区分自动测试、iOS 编译和真机验证，列出未跑的相关检查。

## 构建与发布

- iOS 构建使用 [GitHub Actions](.github/workflows/ios.yml) 的 macOS 运行器。推送到 main 时，修改 ios/、lib/、tools/、pubspec.*、NOTICE.md 或该工作流会触发构建，成功后自动发布。仅验证构建时，手动运行并关闭 publish。
- 保留 Standalone 和 Overwrite 两份未签名 IPA 及 SHA256SUMS.txt。公开版本由 `tools/ios_version.py` 计算。模型由独立工作流发布，不放进 IPA。
- 修改依赖或资源时核对许可证和署名。同步上游时保留两个 Bundle ID、应用名称、模型与更新地址以及源码链接。
