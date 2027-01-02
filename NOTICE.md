# TransWithKikoFlu

TransWithKikoFlu 是 KikoFlu 的独立修改版。原作者与上游贡献者保留各自的版权。项目按 [GNU GPL 第 3 版](LICENSE) 发布，不提供担保。第三方组件沿用原许可证。

## 来源与改动

- 上游为 [pa-jesusf/KikoFlu 3.8.2](https://github.com/pa-jesusf/KikoFlu/tree/d441c7e8df1b4372b1af2d9d1653fd6221dd82a7)，保留 Meteor-Sage 及其他贡献者的署名。应用图标和登录图标取自同一仓库，按上游随项目提供的许可使用。
- 2027-01-01，TransWithKikoFlu 贡献者修改了 iOS Runner、播放器、字幕显示、登录页、关于页、资源配置和构建流程，新增本地模型导入、日语转中文、按播放位置调度、温控与 LRC 导出。修改版不打包上游隐私预览截图或第三方标签快照。
- 2027-01-02，TransWithKikoFlu 贡献者新增独立版与覆盖版打包、自动发布、三段式版本管理及应用内模型下载。
- 2027-01-02，TransWithKikoFlu 贡献者改进了静音对齐、片段调度与资源控制，拆分了播放字幕适配层和分支配置。中文 README 顶部的预览图由五张 iPhone 实机截图拼接而成，截图中的作品封面 © NEXON Games & Yostar。「转译界面」一节的截图由本分支使用示例数据渲染。
- [对应源码及构建脚本](https://github.com/XXXunlan/TransWithKikoFlu) 可免费获取。官方工作流生成的每个安装包在“关于”页链接到构建时的提交。也可从构建记录中的提交下载同版源码。重新分发二进制时请同步提供对应源码、构建脚本、修改声明和许可。

## 第三方组件

- [whisper.cpp v1.8.3](https://github.com/ggml-org/whisper.cpp/tree/v1.8.3) 使用 MIT 许可。构建脚本下载官方 iOS arm64 框架并验证 SHA-256。包含 ggml 的 CPU 与 Metal 内核，相关署名见 [ggml-components.txt](ios/Runner/Rice/Licenses/ggml-components.txt)。
- [ASMR Segmenter](https://github.com/lycs-selling-doors/asmr-segmenter/tree/fff8915d614b5eea26647243d9d602de23c17c81) 的代码和发布权重使用 MIT 许可。本项目将双声道特征和推理过程移植到 C++，构建时用 tools/pack_vad.py 从校验过的 R18 ONNX 文件提取参数并生成 Speech.dat。应用使用它筛选整段音频。
- [ChickenRice v0.2-st](https://huggingface.co/chickenrice0721/whisper-large-v2-translate-zh-v0.2-st/tree/cc6f01704d188c6ed2d1ab84b83734f964c9a45a) 由 chickenrice0721 微调，模型卡标注 Apache-2.0。基础模型及梅尔滤波器来自 [OpenAI Whisper](https://github.com/openai/whisper)，使用 MIT 许可。用户可选择下载或导入 Q5_0 权重。源码与 IPA 不包含该转译模型。[单独的模型发布页](https://github.com/XXXunlan/TransWithKikoFlu/releases/tag/model-chickenrice-v2-q5-0) 提供模型、许可与校验值。格式转换和摘要见 [MODEL.txt](ios/Runner/Rice/Licenses/MODEL.txt)。
- [视频播放器组件 hls.js 1.4.10](https://github.com/video-dev/hls.js/tree/v1.4.10) 由 media_kit 带入，使用 Apache-2.0，保留 Dailymotion 与 Brightcove 的署名。
- iOS 网络状态检测、文件选择器、图片预览和数据库引入的 Reachability、DKCamera、DKImagePickerController、DKPhotoGallery、SDWebImage、SwiftyGif、TOCropViewController 和 FMDB 均保留 [MIT 许可与原作者声明](ios/Runner/Rice/Licenses/iOS-components.txt)。
- 上游本地补丁 [real_liquid_glass](third_party/real_liquid_glass/LICENSE) 使用 MIT，[just_audio_media_kit](third_party/just_audio_media_kit/LICENSE) 使用 Unlicense。应用内的许可页列出 Flutter、字体及 Dart 依赖的声明。依赖版本见 pubspec.lock 和 ios/Podfile.lock。
- [TransWithAI 桌面项目](https://github.com/TransWithAI/Faster-Whisper-TransWithAI-ChickenRice) 提供了工作流程参考。本项目通过 whisper.cpp 在设备上运行模型。

转译相关许可全文和署名见 [Licenses](ios/Runner/Rice/Licenses)。ChickenRice.txt 提供 Apache-2.0 全文，亦适用于 hls.js。外部服务器提供的内容、用户导入的音频及生成的字幕不在项目的 GPL 授权范围内。
