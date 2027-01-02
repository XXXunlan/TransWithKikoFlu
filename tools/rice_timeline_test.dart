import 'package:kikoeru_flutter/src/rice/timeline.dart';

void main() {
  final t = RiceTimeline();
  int current(int ms) =>
      RiceTimeline.activeIndex(t.lines, Duration(milliseconds: ms));
  t.put(24500, 52000, '[00:24.80]后半段\n', [26400]);
  assert(t.covers(24500) && !t.covers(24499));
  assert(current(24800) == 0 && current(26400) == -1);
  final before = t.lines.single;
  t.put(0, 24500, '[00:01.50]前半段\n[00:24.10]边缘\n', [3100, 28500]);
  assert(
    identical(t.lines.last, before),
  ); // earlier window did not reparse existing cues
  assert(current(1499) == -1 && current(1500) == 0 && current(3100) == -1);
  assert(current(24499) == 1 && current(24500) == -1);
  assert(current(24800) == 2 && current(34000) == -1);
  t.put(24500, 52000, '[00:24.80]后半段\n', [26400]);
  t.put(76000, 104000, '[01:18.50]拖动\n', [81000]);
  assert(current(78000) == -1 && current(79000) == 3 && current(1550) == 0);
  assert(!t.covers(52000) && !t.covers(75000));
  t.put(52000, 76000, '', []);
  assert(
    t.lines.length == 4 && t.count == 4 && t.covers(52000) && !t.covers(104000),
  );
  assert(t.lrc == '[00:01.50]前半段\n[00:24.10]边缘\n[00:24.80]后半段\n[01:18.50]拖动\n');
  t.put(0, 24500, '', []);
  assert(t.lines.length == 2 && current(1550) == -1);
}
