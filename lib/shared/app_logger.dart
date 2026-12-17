import 'package:logger/logger.dart';

import 'log_redactor.dart';

/// App-wide logger. Local only, never uploaded (docs/architecture.md §11).
///
/// Every line goes through [LogRedactor], so cookies, tokens, passwords and
/// e-mail addresses never reach the console. Values of type `Secret` print
/// as `***` anyway. A local log file is not written yet (needs a path
/// provider dependency; left for a later task).
final Logger appLogger = Logger(
  printer: RedactingPrinter(SimplePrinter(printTime: true)),
);

/// Wraps another [LogPrinter] and redacts its output lines.
class RedactingPrinter extends LogPrinter {
  RedactingPrinter(this._inner);

  final LogPrinter _inner;

  @override
  Future<void> init() => _inner.init();

  @override
  Future<void> destroy() => _inner.destroy();

  @override
  List<String> log(LogEvent event) => [
    for (final line in _inner.log(event)) LogRedactor.redact(line),
  ];
}
