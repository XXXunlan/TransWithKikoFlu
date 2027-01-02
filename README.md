<div align="center">
  <img src="assets/icons/app_icon_opaque.png" alt="TransWithKikoFlu" width="120" height="120">

  # TransWithKikoFlu

  [下载 IPA](https://github.com/XXXunlan/TransWithKikoFlu/releases/latest) ｜ [使用指南](#快速上手) ｜ [下载模型](https://github.com/XXXunlan/TransWithKikoFlu/releases/download/model-chickenrice-v2-q5-0/ChickenRice-v2-q5_0.bin) ｜ [上游 KikoFlu](https://github.com/pa-jesusf/KikoFlu)

  **为 KikoFlu 增加本地和在线音频的离线转译与边听边译，目前仅支持 iOS。**

  在 iPhone 上听日语音声、看同步中文字幕，也可以导出整条音轨的 LRC 字幕。

  [![Flutter 3.44.7](https://img.shields.io/badge/Flutter-3.44.7-02569B?logo=flutter)](https://flutter.dev)
  [![iOS 16.4+](https://img.shields.io/badge/iOS-16.4%2B-126982?logo=apple)](#快速上手)
  [![Release](https://img.shields.io/github/v/release/XXXunlan/TransWithKikoFlu?label=Release&color=126982)](https://github.com/XXXunlan/TransWithKikoFlu/releases/latest)
  [![License GPLv3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
</div>

<div align="center">
  <a href="screenshots/iphone-preview.webp"><img src="screenshots/iphone-preview.webp" width="900" alt="TransWithKikoFlu 在 iPhone 上的实机截图，从左到右依次为作品搜索、播放器、离线转译、边听边译和展开的同步字幕"></a>
  <br>
  <sub>iPhone 实机截图 · <a href="screenshots/iphone-preview.webp">查看大图</a> · <a href="#转译界面">查看转译面板</a></sub>
</div>

## 🎧 本分支新增的功能

TransWithKikoFlu 基于 [KikoFlu 3.8.2](https://github.com/pa-jesusf/KikoFlu/tree/d441c7e8df1b4372b1af2d9d1653fd6221dd82a7)，是面向 iPhone 的非官方分支。

- **离线转译**　手机用海南鸡模型把日语语音直接译成中文，无需 API 密钥，也不会把音频上传到转译服务。
- **边听边译**　播放器优先处理你正在听的片段。拖动进度条后，应用会优先翻译新位置附近的对白。
- **保存字幕**　可以把整轨字幕存进字幕库，也可以随时停止并导出已译部分。

本地音轨可从「我的 → 已下载」打开。**在线音轨需要先下载或完整缓存**，模型和音轨都准备好后即可断网使用。

## 转译界面

| 安装模型 | 选择转译模式 | 边听边译 | 分享 LRC |
| :---: | :---: | :---: | :---: |
| [![下载或导入海南鸡模型](screenshots/translation-model.png)](screenshots/translation-model.png) | [![选择边听边译或整轨转译](screenshots/translation-ready.png)](screenshots/translation-ready.png) | [![转译进度与当前对白](screenshots/translation-live.png)](screenshots/translation-live.png) | [![从字幕库分享已生成的 LRC](screenshots/translation-export.png)](screenshots/translation-export.png) |

以上截图由本分支的 Flutter 转译面板使用示例音轨和字幕渲染，点击可查看大图。

## 快速上手

第一次使用建议下载独立版，再在播放器里安装模型。已经装好应用和模型的用户可以从第二步开始播放音轨。

### 第一步　下载并安装应用

需要 iOS 16.4 或更高版本。[最新发布页](https://github.com/XXXunlan/TransWithKikoFlu/releases/latest)提供两款功能相同的未签名 IPA，任选一款按平时的方式侧载即可。

| 你的情况 | 点击下载 |
| --- | --- |
| 首次安装、与原版 KikoFlu 共存，或更新独立版 | [独立版 Standalone](https://github.com/XXXunlan/TransWithKikoFlu/releases/latest/download/TransWithKikoFlu-Standalone.ipa) |
| 替换原版 KikoFlu，或更新覆盖版 | [覆盖版 Overwrite](https://github.com/XXXunlan/TransWithKikoFlu/releases/latest/download/TransWithKikoFlu-Overwrite.ipa) |

> 覆盖版与原版 KikoFlu 的包名相同。覆盖安装前请先备份重要数据。若签名团队或实际包名有变，可能无法原位更新。

### 第二步　打开一条音轨

1. 首次打开时，按原版 KikoFlu 的方式登录。想先试用，可以在登录页点「游客模式」，再点「继续使用游客模式」。
2. 打开作品详情页，点右上角的下载箭头。在「选择下载文件」里勾选一条音轨，点「下载」，等它下载完成。第一次建议选一条较短、有清晰对白的音轨。
3. 点这条音轨开始播放，再点底部小播放器的封面或标题，进入完整播放页。点右上角的**波形按钮**，打开「离线转译」。

已有本地、已下载或完整缓存的音轨，可以直接点开音轨，进入完整播放页。还没缓存完整的在线音轨需要先下载。

### 第三步　安装海南鸡模型

模型是手机用来把日语语音译成中文的文件。**首次使用时安装一次即可。** 如果面板已经显示「模型已就绪」或「重新导入」，可以跳到第四步。

1. 在「离线转译」面板里点 **「下载并安装 · 1.08 GB」**。建议连接 Wi-Fi，并预留约 2.3 GB 空间供下载和安装使用。
2. 保持应用在前台。中途暂停或断网后，再点下载可尝试从上次的位置继续。
3. 下载完成后，应用会自动校验文件。看到「模型已就绪」就可以开始转译。

#### 如果应用内下载不成功

1. 用 Safari [下载 ChickenRice-v2-q5_0.bin（1.08 GB）](https://github.com/XXXunlan/TransWithKikoFlu/releases/download/model-chickenrice-v2-q5-0/ChickenRice-v2-q5_0.bin)。保留原文件，无需解压或改名。
2. 回到播放器，点右上角的波形按钮，选择「导入模型」。
3. 在「文件」里选中刚下载的 `.bin` 文件，点「打开」，等应用提示「模型已就绪」。

如果你已经有旧版的 `ChickenRice-Part1.zip` 和 `ChickenRice-Part2.zip`，可以直接导入这两份 ZIP，同时选中或分两次导入都可以，无需再下载 BIN。使用 LiveContainer 时，如果选完文件点「打开」没有反应，可以开启「修复文件导入」后重试。

### 第四步　看字幕或导出 LRC

- **想边听边看**，点「边听边译」。播放器会暂停，优先翻译当前位置附近的对白，准备好后自动播放。转译面板和播放器都会显示当前这句字幕，点封面可展开字幕列表。拖动进度条后，应用会先处理完手头的片段，再优先翻译新位置，最后补齐前面的内容。
- **想直接拿到字幕文件**，点「整轨转译并保存 LRC」。完成后，应用会把字幕保存到「字幕库」。在转译面板点「分享 LRC」，再选「存储到文件」，就能把 `.lrc` 保存到指定文件夹。

转译时请保持应用在前台。切歌会停止当前任务。如果只想保存一部分，点「停止转译」，再点「导出已译部分」。想看原字幕时，关闭「在播放器显示中文」即可。

从 v4.0.1 起，默认关闭「Metal 加速」，最多使用两个 CPU 线程，尽量让手机操作保持流畅。如果字幕生成速度跟不上播放，可以开启「Metal 加速」再开始转译。

手机发热时，「自动控温」会降低转译速度或暂停处理。「过滤无对白片段」默认关闭，如果开启后发现耳语被漏掉，可以关掉再试。

## 海南鸡模型是怎么来的？

**chickenrice0721 训练了日语转中文的模型，我们把它转换成了适合在手机上运行的版本。** 我们没有再次训练或微调模型。

1. OpenAI 发布了语音识别模型 [Whisper large-v2](https://huggingface.co/openai/whisper-large-v2)。
2. 据[原作者的模型说明](https://huggingface.co/chickenrice0721/whisper-large-v2-translate-zh-v0.2-st)，chickenrice0721 用约 5,000 小时的日语音频和带时间轴的中文字幕微调了 Whisper large-v2，得到能直接把日语语音译成中文的海南鸡 v0.2-st。
3. 我们从作者公开的[模型文件](https://huggingface.co/chickenrice0721/whisper-large-v2-translate-zh-v0.2-st/tree/cc6f01704d188c6ed2d1ab84b83734f964c9a45a) 出发，先将 BF16 权重转换为 GGML F16，再用 [whisper.cpp](https://github.com/ggml-org/whisper.cpp/tree/v1.8.3) 做 Q5_0 量化。量化会降低部分数值的存储精度，减小模型体积。最终得到的就是上面约 1.08 GB 的 BIN 文件。

海南鸡模型沿用原作者标注的 Apache 2.0 许可。模型和应用分开发布，更新应用时通常无需重新下载模型。[模型发布页](https://github.com/XXXunlan/TransWithKikoFlu/releases/tag/model-chickenrice-v2-q5-0)提供校验值、作者署名和许可全文。页面上的 Pre-release 标记用于让 GitHub 的 Latest 始终指向应用安装包。

## 开发者说明

[模块结构与同步上游指南](docs/upstream.md)介绍了播放器如何接入转译模块，以及合并 KikoFlu 更新前如何检查冲突。

<details>
<summary>构建 iOS 应用</summary>

独立版的应用标识为 `io.github.xxxunlan.transwithkikoflu`，覆盖版与原版 KikoFlu 相同，为 `com.meteor.kikoeruflutter`。

main 分支上的 iOS 工作流构建成功后会自动将双包和 SHA256SUMS.txt 发布到 Releases。手动运行时可取消勾选发布选项。公开版本从 v4.0 开始，后续修订依次为 v4.0.1、v4.0.2。内部构建号只用于安装更新。重新运行同一次构建不会覆盖现有 Release。

使用 Xcode 26、Flutter 3.44.7、Python 3.12 和 CocoaPods。生成的框架与对白检测参数保存在本机，首次构建需要联网。详见 [iOS 工作流](.github/workflows/ios.yml)。

```bash
bash tools/prepare_rice.sh
flutter pub get
dart --enable-asserts tools/rice_timeline_test.dart
c++ -std=c++17 tools/rice_window_test.cpp -o /tmp/rice-plan && /tmp/rice-plan
flutter build ios --release --no-codesign --dart-define=SOURCE_COMMIT="$(git rev-parse HEAD)"
python3 tools/package_ios.py build/ios/iphoneos/Runner.app dist
```

</details>

<details>
<summary>从原始权重复现 Q5_0 量化</summary>

如需复现量化过程，可在电脑上从 [原始模型](https://huggingface.co/chickenrice0721/whisper-large-v2-translate-zh-v0.2-st) 转换。预留约 10 GB 空间。请在仓库外保存模型。已有匹配分卷的用户无需重复转换。

```bash
python3 -m pip install numpy
python3 tools/convert_rice.py ../model-cache ../rice-f16.bin
git clone --depth 1 --branch v1.8.3 https://github.com/ggml-org/whisper.cpp ../whisper-rice
cmake -S ../whisper-rice -B ../rice-engine -DBUILD_SHARED_LIBS=OFF -DCMAKE_BUILD_TYPE=Release -DGGML_NATIVE=OFF
cmake --build ../rice-engine --target whisper-quantize -j4
../rice-engine/bin/whisper-quantize ../rice-f16.bin ../ChickenRice-v2-q5_0.bin q5_0
shasum -a 256 ../ChickenRice-v2-q5_0.bin
```

导入器只接收与 [既定摘要](ios/Runner/Rice/Licenses/MODEL.txt) 一致的文件。不同平台和编译选项可能影响量化结果。桌面 CTranslate2 模型不能直接导入。

</details>

## 开源许可

本分支沿用 [GPLv3](LICENSE)。[改动、来源和第三方许可](NOTICE.md) 包含各组件的授权及署名。其他平台保留上游工程，新增转译功能目前仅接入 iOS。
