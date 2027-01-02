import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../models/audio_track.dart';
import '../services/audio_player_service.dart';
import '../services/cache_service.dart';
import '../services/subtitle_library_service.dart';
import '../utils/local_file_url.dart';
import 'package:path_provider/path_provider.dart';
import 'model_download.dart';
import 'timeline.dart';

final riceProvider = ChangeNotifierProvider<RiceController>(
  (ref) => RiceController(),
);

class RiceController extends ChangeNotifier {
  static const _channel = MethodChannel(
    'io.github.xxxunlan.transwithkikoflu/rice',
  );
  final _player = AudioPlayerService.instance;
  late final StreamSubscription<AudioTrack?> _tracks;
  Timer? _cursor;
  ModelDownload? _download;
  bool get downloading => _download != null;
  void pauseDownload() => _download?.cancel();

  AudioTrack? track;
  bool ready = false, metal = false, cool = true, vad = false, show = true;
  bool importing = false, listening = false, waiting = false, stopping = false;
  int missing = 0;
  double progress = 0;
  String status = '请选择本地或已完整缓存的音轨。';
  String? saved, _job;
  bool _closed = false;
  bool get busy => _job != null;
  RiceTimeline timeline = RiceTimeline();
  bool visibleFor(AudioTrack? t) =>
      show && t != null && track == t && timeline.lines.isNotEmpty;
  RiceController() {
    if (Platform.isIOS) _channel.setMethodCallHandler(_update);
    _tracks = _player.currentTrackStream.listen((t) {
      if (track != null && track != t && busy && !importing) cancel();
    });
  }
  void _changed() {
    if (!_closed) notifyListeners();
  }

  void select({bool? useMetal, bool? useCool, bool? useVad, bool? display}) {
    metal = useMetal ?? metal;
    cool = useCool ?? cool;
    vad = useVad ?? vad;
    show = display ?? show;
    _changed();
  }

  Future<void> refresh() async {
    if (busy) return;
    try {
      final data = await _channel.invokeMapMethod<String, dynamic>('status');
      if (busy) return;
      ready = data?['ready'] == true;
      missing = data?['missing'] as int? ?? 0;
    } catch (_) {
      status = '未找到 iOS 转译组件。';
    }
    _changed();
  }

  bool _current(String id) =>
      !_closed && _job == id && !stopping && _player.currentTrack == track;
  String _begin() {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    _job = id;
    stopping = false;
    progress = 0;
    return id;
  }

  void _end(String id) {
    if (_job != id) return;
    _cursor?.cancel();
    _cursor = null;
    _job = null;
    stopping = false;
    importing = false;
    listening = false;
    waiting = false;
    _changed();
  }

  Future<File> _cacheFile() async {
    final directory = await getTemporaryDirectory();
    return File('${directory.path}/${ModelDownload.cacheName}');
  }

  Future<void> _clearCache() async {
    try {
      final file = await _cacheFile();
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // The system can purge the temporary directory at any time.
    } on PlatformException {
      // Cache cleanup must not undo a successful model import.
    }
  }

  Future<void> _install(String id, List<String> paths) async {
    status = '正在校验模型…';
    progress = 0;
    _changed();
    final result = await _channel.invokeMapMethod<String, dynamic>('import', {
      'job': id,
      'paths': paths,
    });
    ready = result?['ready'] == true;
    missing = result?['missing'] as int? ?? 0;
    status = missing != 0 ? '已保存，请补充 Part$missing。' : '模型已就绪。';
    if (ready && missing == 0) await _clearCache();
  }

  Future<void> download() async {
    if (busy || ready || _closed) return;
    final id = _begin();
    importing = true;
    final transfer = ModelDownload();
    _download = transfer;
    status = '正在连接 GitHub…';
    _changed();
    try {
      final file = await _cacheFile();
      await transfer.receive(file, (value) {
        progress = value;
        status = '下载模型  ${(100 * value).toStringAsFixed(1)}%';
        _changed();
      });
      if (transfer.cancelled || _closed) return;
      _download = null;
      await _install(id, [file.path]);
    } on PlatformException catch (e) {
      status = e.message ?? '安装失败，请重新下载或手动导入。';
      await _clearCache();
    } on FileSystemException {
      status = '无法写入模型，请检查可用空间。';
    } catch (_) {
      status = '下载中断，请点下载重试，或从 README 下载 BIN 后手动导入。';
    } finally {
      if (transfer.cancelled) status = '已暂停。再次点击下载可尝试续传。';
      _download = null;
      _end(id);
    }
  }

  Future<void> pick() async {
    if (busy) return;
    final id = _begin();
    importing = true;
    status = '选择一份或两份模型分卷…';
    _changed();
    try {
      final selection = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: true,
        withData: false,
      );
      if (selection == null) {
        status = '取消选择';
        return;
      }
      final paths = selection.paths.whereType<String>().toList();
      if (paths.isEmpty ||
          paths.length > 2 ||
          paths.length != selection.count) {
        status = '请选择一个完整 BIN，或一至两个原始 ZIP。';
        return;
      }
      await _install(id, paths);
    } on PlatformException catch (e) {
      status = e.message ?? '模型导入失败';
    } catch (_) {
      status = '无法打开模型，请检查“修复文件导入”。';
    } finally {
      _end(id);
    }
  }

  Future<void> _update(MethodCall call) async {
    if (_closed ||
        call.method != 'update' ||
        call.arguments['job'] != _job ||
        stopping) {
      return;
    }
    final data = call.arguments['data'] as Map;
    if (importing) {
      final pct = data['percent'] as int;
      progress = pct / 100;
      status = '正在校验模型  $pct%';
      _changed();
      return;
    }
    if (track == null || track != _player.currentTrack) return;
    if (data['cooling'] == true) {
      status = '手机较热，正在等待降温。';
      _changed();
      return;
    }
    final endMs = data['endMs'] as int;
    timeline.put(
      data['startMs'] as int,
      endMs,
      data['lrc'] as String,
      (data['ends'] as List).cast<int>(),
    );
    progress = timeline.count / (data['total'] as int);
    status = '已译 ${timeline.lines.length} 行 · ${(progress * 100).round()}%';
    final ms = _player.position.inMilliseconds;
    // Avoid resuming into a gap when listening starts near a split.
    final last = data['window'] as int == (data['total'] as int) - 1;
    if (waiting &&
        timeline.covers(ms) &&
        (timeline.covers(ms + 4000) ||
            (last && endMs <= ms + 4000) ||
            progress >= 1)) {
      waiting = false;
      if (!_player.playerState.playing) {
        try {
          await _player.play();
        } catch (_) {
          status = '请手动点播放，转译会继续。';
        }
      }
    }
    _changed();
  }

  Future<void> start(AudioTrack audio, {required bool listen}) async {
    if (busy || !ready || audio != _player.currentTrack) return;
    final id = _begin();
    track = audio;
    timeline = RiceTimeline();
    saved = null;
    show = true;
    listening = listen;
    status = '检查本地音轨…';
    _changed();
    bool pausedByUs = false;
    try {
      var path = LocalFileUrl.pathFromUrl(audio.url);
      if (path == null || !await File(path).exists()) {
        final hash = audio.hash;
        path = hash == null || hash.isEmpty
            ? null
            : await CacheService.getCachedAudioFile(hash);
      }
      if (!_current(id)) return;
      if (path == null || !await File(path).exists()) {
        status = '请先下载这条音轨，再开始转译。';
        return;
      }
      if (!_current(id)) return;
      if (listen) {
        waiting = true;
        if (_player.playerState.playing) {
          pausedByUs = true;
          await _player.pause();
        }
        if (!_current(id)) return;
        _cursor = Timer.periodic(const Duration(milliseconds: 350), (_) {
          if (!_current(id)) return;
          unawaited(
            _channel.invokeMethod<void>('position', {
              'job': id,
              'ms': _player.position.inMilliseconds,
            }),
          );
        });
      }
      status = listen ? '正在预译当前片段，完成后自动播放…' : '正在加载海南鸡 Q5…';
      _changed();
      await _channel.invokeMethod<void>('translate', {
        'job': id,
        'path': path,
        'listen': listen,
        'metal': metal,
        'cool': cool,
        'vad': vad,
        'ms': _player.position.inMilliseconds,
      });
      if (!_current(id)) return;
      if (timeline.lines.isEmpty) {
        status = '未识别到对白，可关闭过滤后重试。';
        return;
      }
      status = '正在保存 LRC…';
      _changed();
      await _save(partial: false, current: () => _current(id));
      status = '已保存 ${timeline.lines.length} 行至字幕库。';
    } on PlatformException catch (e) {
      status = e.message ?? '转译失败';
    } catch (_) {
      status = progress >= 1 ? '保存失败，请重试导出。' : '未能处理音轨，请重试。';
    } finally {
      if (stopping) status = '已停止，已生成 ${timeline.lines.length} 行。';
      final resume =
          pausedByUs &&
          waiting &&
          _player.currentTrack == audio &&
          !_player.playerState.playing &&
          !_closed;
      _end(id);
      if (resume) unawaited(_player.play().catchError((Object _) {}));
    }
  }

  void cancel() {
    final id = _job;
    if (id == null || importing || stopping) return;
    stopping = true;
    status = '正在停止…';
    _changed();
    unawaited(_channel.invokeMethod<void>('cancel', {'job': id}));
  }

  Future<void> _save({required bool partial, bool Function()? current}) async {
    final base = SubtitleLibraryService.removeAudioExtension(track!.title);
    final safe = base.replaceAll(RegExp(r'[/\\]'), '_');
    saved = await SubtitleLibraryService.saveSubtitleBytes(
      '$safe${partial ? ".partial" : ""}.lrc',
      utf8.encode(timeline.lrc),
      stillCurrent: current,
    );
  }

  Future<void> share() async {
    if (busy || timeline.lines.isEmpty) return;
    try {
      if (saved == null || !await File(saved!).exists()) {
        await _save(partial: progress < 1);
      }
      await Share.shareXFiles([XFile(saved!)]);
    } catch (_) {
      status = '无法分享文件，请检查字幕库存储权限。';
      _changed();
    }
  }

  @override
  void dispose() {
    _closed = true;
    pauseDownload();
    cancel();
    _cursor?.cancel();
    _tracks.cancel();
    if (Platform.isIOS) _channel.setMethodCallHandler(null);
    super.dispose();
  }
}
