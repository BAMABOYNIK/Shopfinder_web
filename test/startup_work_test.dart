import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/data/services/startup_work.dart';

void main() {
  test(
    'concurrent GPS callers share one result and can refresh later',
    () async {
      final work = SharedWork();
      final fix = Completer<bool>();
      final first = work.run(() => fix.future);
      expect(work.run(() async => false), same(first));
      fix.complete(true);
      expect(await first, isTrue);
      expect(await work.run(() async => false), isFalse);
    },
  );

  test('location error leaves the next request usable', () async {
    final work = SharedWork();
    await expectLater(
      work.run(() => throw StateError('offline')),
      throwsStateError,
    );
    expect(await work.run(() async => true), isTrue);
  });

  testWidgets('poll only while visible and signed in with one timer', (
    tester,
  ) async {
    int n = 0;
    final p = ForegroundPoller(() {
      n++;
    });
    p.lifecycle(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 6));
    expect(n, 0);
    p.signedIn = true;
    p.signedIn = true;
    await tester.pump(const Duration(seconds: 6));
    expect(n, 2);
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.detached,
    ]) {
      p.lifecycle(state);
      await tester.pump(const Duration(seconds: 9));
      expect(n, 2);
    }
    p.lifecycle(AppLifecycleState.resumed);
    p.lifecycle(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 3));
    expect(n, 3);
    p.signedIn = false;
    await tester.pump(const Duration(seconds: 9));
    expect(n, 3);
  });

  test('token suppression expires and never crosses sessions or rotation', () {
    final events = TokenEvents();
    final t = DateTime.utc(2026);
    events.mark('u', 'x', now: t);
    expect(events.recent('u', 'x', now: t), isTrue);
    expect(events.recent('v', 'x', now: t), isFalse);
    expect(events.recent('u', 'y', now: t), isFalse);
    expect(
      events.recent('u', 'x', now: t.add(const Duration(minutes: 30))),
      isFalse,
    );
    events.clear();
    expect(events.recent('u', 'x', now: t), isFalse);
  });

  test('push callbacks run in order even after a registration error', () async {
    final events = TokenEvents();
    final steps = <int>[];
    final gate = Completer<void>();
    events.enqueue(() async {
      steps.add(1);
      await gate.future;
      steps.add(2);
      throw StateError('offline');
    });
    final last = events.enqueue(() async {
      steps.add(3);
    });
    await Future<void>.delayed(Duration.zero);
    expect(steps, [1]);
    gate.complete();
    await last;
    expect(steps, [1, 2, 3]);
  });
}
