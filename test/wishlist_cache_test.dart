import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/data/services/wishlist_cache.dart';

void main() {
  test(
    '38 cards and a duplicate share two batches, scrolling back hits cache',
    () async {
      final calls = <List<String>>[];
      final c = WishlistCache((uid, ids) async {
        calls.add(ids);
        return {'p1'};
      })..account('a');
      final streams = [
        for (int i = 0; i < 38; i++) c.watch('p$i').listen((_) {}),
      ];
      final values = <Heart>[];
      final extra = c.watch('p1').listen(values.add);
      await Future<void>.delayed(const Duration(milliseconds:100));
      expect(calls.map((e) => e.length), [30, 8]);
      expect(values.last.saved, true);
      for (final s in streams) {
        await s.cancel();
      }
      await extra.cancel();
      final again = c.watch('p1').listen(values.add);
      await Future<void>.delayed(const Duration(milliseconds:100));
      expect(calls.length, 2);
      expect(values.last.saved, true);
      await again.cancel();
    },
  );
  test('Guest and cancelled cards do not issue lookups', () async {
    int calls = 0;
    final c = WishlistCache((uid, ids) async {
      calls++;
      return {};
    });
    final stream = c.watch('x').listen((_) {});
    await Future<void>.delayed(const Duration(milliseconds:100));
    c.account('a');
    await stream.cancel();
    await Future<void>.delayed(const Duration(milliseconds:100));
    expect(calls, 0);
  });
  test('Old responses do not leak after switching users', () async {
    final pending = Completer<Set<String>>();
    final c = WishlistCache(
      (uid, ids) async => uid == 'a' ? pending.future : <String>{},
    )..account('a');
    final states = <Heart>[];
    final s = c.watch('x').listen(states.add);
    await Future<void>.delayed(const Duration(milliseconds:100));
    c.account('b');
    pending.complete({'x'});
    await Future<void>.delayed(const Duration(milliseconds:100));
    expect(states.every((e) => !e.saved), true);
    c.remember('b', 'x', true);
    await Future<void>.delayed(Duration.zero);
    expect(states.last.saved, true);
    c.account(null);
    await Future<void>.delayed(Duration.zero);
    expect(states.last.saved, false);
    await s.cancel();
  });
  test(
    'Failed writes roll back two hearts and overlapping taps are rejected',
    () async {
      final c = WishlistCache((uid, ids) async => {'x'})..account('a');
      final a = <Heart>[], b = <Heart>[];
      final s = c.watch('x').listen(a.add), r = c.watch('x').listen(b.add);
      await Future<void>.delayed(const Duration(milliseconds:100));
      final write = Completer<bool>();
      final failure = expectLater(
        c.toggle('a', 'x', () => write.future),
        throwsStateError,
      );
      await Future<void>.delayed(Duration.zero);
      expect(a.last, (saved: false, busy: true));
      expect(a.last, b.last);
      await expectLater(c.toggle('a', 'x', () async => true), throwsStateError);
      write.completeError(StateError('denied'));
      await failure;
      await Future<void>.delayed(Duration.zero);
      expect(a.last, (saved: true, busy: false));
      expect(a.last, b.last);
      await s.cancel();
      await r.cancel();
    },
  );
  test('Late lookup cannot replace committed save', () async {
    final pending = Completer<Set<String>>();
    final c = WishlistCache((uid, ids) => pending.future)..account('a');
    final states = <Heart>[];
    final s = c.watch('x').listen(states.add);
    await Future<void>.delayed(const Duration(milliseconds:100));
    await c.toggle('a', 'x', () async => true);
    pending.complete({});
    await Future<void>.delayed(Duration.zero);
    expect(states.last, (saved: true, busy: false));
    await s.cancel();
  });
  test('Failed fetches are retried on revisit', () async {
    int calls = 0;
    final c = WishlistCache((uid, ids) async {
      if (++calls == 1) throw StateError('offline');
      return {'x'};
    })..account('a');
    final states = <Heart>[];
    final s = c.watch('x').listen(states.add);
    await Future<void>.delayed(const Duration(milliseconds:100));
    await s.cancel();
    final again = c.watch('x').listen(states.add);
    await Future<void>.delayed(const Duration(milliseconds:100));
    expect(calls, 2);
    expect(states.last.saved, true);
    await again.cancel();
  });
}
