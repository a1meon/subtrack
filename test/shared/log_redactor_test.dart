import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:subtrack/shared/app_logger.dart';
import 'package:subtrack/shared/log_redactor.dart';
import 'package:subtrack/shared/secret.dart';

void main() {
  String r(String s) => LogRedactor.redact(s);

  test('redacts tokens, cookies, passwords, JWTs and e-mails', () {
    expect(r('Authorization: Bearer abc.def-123'), 'Authorization: ***');
    expect(r('got Bearer abc123 back'), 'got Bearer *** back');
    expect(r('Cookie: a=1; b=2'), 'Cookie: ***');
    expect(
      r('{"password": "hunter2", "plan": "Plus"}'),
      '{"password": ***, "plan": "Plus"}',
    );
    expect(r('access_token=xyz&x=1'), 'access_token=***&x=1');
    expect(r('t eyJhbGc.eyJzdWIi.sig_1 end'), 't *** end');
    expect(r('mail me at someone@example.com'), 'mail me at <email>');
    expect(r('plan Plus renews 2027-01-31'), 'plan Plus renews 2027-01-31');
    expect(
      r(
        'key=sb_'
        'publishable_fakeKey_123 and sb_'
        'secret_fakeSec_456',
      ),
      'key=*** and ***',
    );
    expect(r('publishable_key=abc123 ok'), 'publishable_key=*** ok');
  });

  test('Secret prints as ***', () {
    expect('${const Secret('tok')}', '***');
  });

  test('RedactingPrinter redacts printed lines', () {
    final printer = RedactingPrinter(SimplePrinter());
    final lines = printer.log(LogEvent(Level.info, 'token=abc user a@b.co'));
    expect(lines.single, contains('token=***'));
    expect(lines.single, contains('<email>'));
    expect(lines.single, isNot(contains('abc')));
  });
}
