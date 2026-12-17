import 'dart:async';

/// Emits `combine(a, b, c)` with the latest value of each stream once all
/// three have emitted, and again after every later event. Errors are
/// forwarded; done when all sources are done.
Stream<R> combineLatest3<A, B, C, R>(
  Stream<A> a,
  Stream<B> b,
  Stream<C> c,
  R Function(A a, B b, C c) combine,
) {
  late StreamController<R> controller;
  final subscriptions = <StreamSubscription<Object?>>[];
  A? va;
  B? vb;
  C? vc;
  var hasA = false, hasB = false, hasC = false;
  var open = 3;

  void emit() {
    if (hasA && hasB && hasC) {
      R result;
      try {
        result = combine(va as A, vb as B, vc as C);
      } catch (e, st) {
        controller.addError(e, st);
        return;
      }
      controller.add(result);
    }
  }

  void done() {
    if (--open == 0) unawaited(controller.close());
  }

  controller = StreamController<R>(
    onListen: () {
      subscriptions
        ..add(
          a.listen(
            (v) {
              va = v;
              hasA = true;
              emit();
            },
            onError: controller.addError,
            onDone: done,
          ),
        )
        ..add(
          b.listen(
            (v) {
              vb = v;
              hasB = true;
              emit();
            },
            onError: controller.addError,
            onDone: done,
          ),
        )
        ..add(
          c.listen(
            (v) {
              vc = v;
              hasC = true;
              emit();
            },
            onError: controller.addError,
            onDone: done,
          ),
        );
    },
    onPause: () {
      for (final s in subscriptions) {
        s.pause();
      }
    },
    onResume: () {
      for (final s in subscriptions) {
        s.resume();
      }
    },
    onCancel: () => Future.wait([for (final s in subscriptions) s.cancel()]),
  );
  return controller.stream;
}
