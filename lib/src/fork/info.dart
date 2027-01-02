/// Shared by the app, update checker and model downloader. Keep this file
/// independent of Flutter so model and version checks also run with plain Dart.
abstract final class ForkInfo {
  static const name = 'TransWithKikoFlu';
  static const repository = 'XXXunlan/$name';
  static const url = 'https://github.com/$repository';
  static const latest = '$url/releases/latest';
  static const latestApi =
      'https://api.github.com/repos/$repository/releases/latest';
  static const revision = String.fromEnvironment(
    'SOURCE_COMMIT',
    defaultValue: 'main',
  );
  static const source = '$url/tree/$revision';

  static String version(String installed) =>
      installed.endsWith('.0') && installed.split('.').length == 3
      ? installed.substring(0, installed.length - 2)
      : installed;
}
