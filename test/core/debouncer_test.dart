import 'package:flutter_test/flutter_test.dart';
import 'package:verengai/core/utils/debouncer.dart';

void main() {
  test('collapses a burst into a single call', () async {
    final debouncer = Debouncer(const Duration(milliseconds: 40));
    var calls = 0;

    for (var i = 0; i < 10; i++) {
      debouncer.run(() => calls++);
    }
    expect(calls, 0);

    await Future<void>.delayed(const Duration(milliseconds: 90));
    expect(calls, 1);
    debouncer.dispose();
  });

  test('flush runs the pending action immediately', () {
    // This is the path taken when the app is going to the background, where waiting out the timer
    // is not an option.
    final debouncer = Debouncer(const Duration(seconds: 10));
    var calls = 0;

    debouncer.run(() => calls++);
    expect(debouncer.hasPending, isTrue);
    debouncer.flush();

    expect(calls, 1);
    expect(debouncer.hasPending, isFalse);
    debouncer.dispose();
  });

  test('flush with nothing pending does nothing', () {
    final debouncer = Debouncer(const Duration(milliseconds: 10))..flush();
    expect(debouncer.hasPending, isFalse);
    debouncer.dispose();
  });

  test('cancel drops the pending action', () async {
    final debouncer = Debouncer(const Duration(milliseconds: 20));
    var calls = 0;

    debouncer.run(() => calls++);
    debouncer.cancel();
    await Future<void>.delayed(const Duration(milliseconds: 60));

    expect(calls, 0);
    debouncer.dispose();
  });
}
