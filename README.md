# TransWithKikoFlu

基于 [KikoFlu 3.8.2](https://github.com/pa-jesusf/KikoFlu) 的非官方 iOS 分支。在 iPhone 上把日语音声译成中文字幕，播放时同步显示，完成后保存为 LRC。转译在设备上进行，不会将音频发送到转译服务。

## 下载 iPhone 版

[最新 Release](https://github.com/XXXunlan/TransWithKikoFlu/releases/latest) 提供两份功能相同的未签名 IPA。最低系统版本为 iOS 16.4。一般只需下载一份。

| 下载 | 用途 | Bundle ID |
| --- | --- | --- |
| [独立版 Standalone](https://github.com/XXXunlan/TransWithKikoFlu/releases/latest/download/TransWithKikoFlu-Standalone.ipa) | 与原版并存，或更新此前的 TransWithKikoFlu 独立版 | `io.github.xxxunlan.transwithkikoflu` |
| [覆盖版 Overwrite](https://github.com/XXXunlan/TransWithKikoFlu/releases/latest/download/TransWithKikoFlu-Overwrite.ipa) | 尝试覆盖原版 KikoFlu | `com.meteor.kikoeruflutter` |

## 在 iPhone 上使用

1. 用自己的签名或侧载环境安装 IPA。覆盖前请先备份，保留原应用，在 LiveContainer 里选择替换并沿用原数据容器。侧载工具改写应用标识或更改签名身份可能影响覆盖安装。两个版本的模型、登录信息和下载内容相互独立。
2. 打开本地、已下载或完整缓存的音轨，点击播放器右上角的波形按钮。导入匹配的 ChickenRice Q5_0 BIN 或两份配套 ZIP。可以分两次导入 ZIP。使用 LiveContainer 时，若选完文件没有反应，可开启“修复文件导入”。
3. 选择“边听边译”或“整轨转译并保存 LRC”。前者先预译当前 26 秒片段，再自动播放。拖动后，程序处理完手头片段就会优先翻译新位置，最后补齐前面的空缺。
4. 收起面板查看同步字幕，点击封面展开。切换“在播放器显示中文”可查看原字幕。切歌会停止旧任务，停止后可以导出已译部分。整轨完成后程序会将 LRC 存入字幕库。

请在转译时保持应用处于前台。自动控温会在发热时减少线程或暂停推理。对白过滤默认关闭，开启后可能漏掉耳语。在线浏览和 KikoFlu 原有的网络功能仍需要联网。

## 构建

main 分支上的 iOS 工作流构建成功后会自动将双包和 SHA256SUMS.txt 发布到 Releases。手动运行时可取消勾选发布选项。版本标签由基础版本和构建号组成，例如 v3.8.2.103。重新运行同一次构建不会覆盖现有 Release。

使用 Xcode 26、Flutter 3.44.7、Python 3.12 和 CocoaPods。生成的框架与对白检测参数保存在本机，首次构建需要联网。详见 [iOS 工作流](.github/workflows/ios.yml)。

```bash
bash tools/prepare_rice.sh
flutter pub get
dart --enable-asserts tools/rice_timeline_test.dart
c++ -std=c++17 tools/rice_window_test.cpp -o /tmp/rice-plan && /tmp/rice-plan
flutter build ios --release --no-codesign --dart-define=SOURCE_COMMIT="$(git rev-parse HEAD)"
python3 tools/package_ios.py build/ios/iphoneos/Runner.app dist
```

## 准备外部转译模型

没有现成的分卷时，可在电脑上从 [原始模型](https://huggingface.co/chickenrice0721/whisper-large-v2-translate-zh-v0.2-st) 转换。预留约 10 GB 空间。请在仓库外保存模型。已有匹配分卷的用户无需重复转换。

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

## 开源许可

本分支沿用 [GPLv3](LICENSE)。[改动、来源和第三方许可](NOTICE.md) 包含各组件的授权及署名。其他平台保留上游工程，新增转译功能目前仅接入 iOS。
