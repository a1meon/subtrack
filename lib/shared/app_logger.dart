import 'package:logger/logger.dart';

/// App-wide logger. Local only, never uploaded (docs/architecture.md §11).
///
/// TODO(B1): add a redacting filter/printer that strips cookies, tokens,
/// passwords and email bodies, and write structured logs to a local file.
final Logger appLogger = Logger(printer: SimplePrinter(printTime: true));
