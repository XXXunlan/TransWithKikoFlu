import '../lib/src/rice/timeline.dart';
void main() {
  final t = RiceTimeline();
  t.put(1,'[00:27.10]后半段\n');
  assert(t.covers(26001) && !t.covers(2));
  t.put(0,'[00:01.50]前半段\n');
  t.put(1,'[00:27.10]后半段\n');
  t.put(2,'');
  assert(t.lines.length == 2 && t.count == 3 && t.covers(52000));
  assert(t.lines.first.endTime.inMilliseconds == 6500);
  assert(t.lrc=='[00:01.50]前半段\n[00:27.10]后半段\n');
  print('Chronology, silence, seeking and idempotence OK');
}
