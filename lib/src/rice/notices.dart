import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

void registerTransWithKikoFluLicenses() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'TransWithKikoFlu',
    ], await rootBundle.loadString('NOTICE.md'));
    const notices = {
      'whisper.cpp.txt': ['whisper.cpp'],
      'ggml-components.txt': ['ggml'],
      'ASMR-Segmenter.txt': ['ASMR Segmenter'],
      'MODEL.txt': ['ChickenRice (external)'],
      'ChickenRice.txt': ['ChickenRice (external)', 'hls.js'],
      'whisper.txt': ['OpenAI Whisper'],
      'iOS-components.txt': [
        'Reachability',
        'DKCamera',
        'DKImagePickerController',
        'DKPhotoGallery',
        'SDWebImage',
        'SwiftyGif',
        'TOCropViewController',
        'FMDB',
      ],
      'hls.js.txt': ['hls.js'],
    };
    for (final item in notices.entries) {
      final text = await rootBundle.loadString(
        'ios/Runner/Rice/Licenses/${item.key}',
      );
      yield LicenseEntryWithLineBreaks(item.value, text);
    }
  });
}
