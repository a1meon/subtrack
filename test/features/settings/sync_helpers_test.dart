import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/features/settings/sync_error_copy.dart';
import 'package:subtrack/features/settings/sync_format.dart';
import 'package:subtrack/features/settings/sync_validation.dart';

void main() {
  group('sync_validation', () {
    test('normalizes and validates emails', () {
      expect(normalizeSyncEmail('  User@Example.COM '), 'user@example.com');
      expect(validateSyncEmail(''), '请输入邮箱地址');
      expect(validateSyncEmail('   '), '请输入邮箱地址');
      expect(validateSyncEmail('invalid'), '请输入有效的邮箱地址');
      expect(validateSyncEmail('a@b'), '请输入有效的邮箱地址');
      expect(validateSyncEmail('user@example.com'), isNull);
    });

    test(
      'normalizes and validates 6-digit OTP codes and confirmation links',
      () {
        expect(normalizeOtpCode(' 123 456 '), '123456');
        expect(normalizeOtpCode('123-456'), '123456');
        expect(validateOtpCode(''), '请输入邮件中的验证码或链接');
        expect(validateOtpCode('12345'), '验证码不完整，请核对，或粘贴邮件中的链接');
        expect(validateOtpCode('12345a'), '验证码不完整，请核对，或粘贴邮件中的链接');
        expect(validateOtpCode('123456'), isNull);
        expect(validateOtpCode('123 456'), isNull);
        expect(
          validateOtpCode(
            'http://localhost:3000/#access_token=abc&refresh_token=def',
          ),
          isNull,
        );
      },
    );
  });

  group('sync_format', () {
    final now = DateTime(2026, 12, 17, 10, 30);

    test('formats detail timestamps', () {
      expect(formatLastSyncedDetail(null, now), '尚未同步');
      expect(
        formatLastSyncedDetail(DateTime(2026, 12, 17, 10, 29, 30), now),
        '刚刚',
      );
      expect(
        formatLastSyncedDetail(DateTime(2026, 12, 17, 10, 25), now),
        '5 分钟前',
      );
      expect(
        formatLastSyncedDetail(DateTime(2026, 12, 17, 8, 15), now),
        '今天 08:15',
      );
      expect(
        formatLastSyncedDetail(DateTime(2026, 12, 16, 19, 5), now),
        '昨天 19:05',
      );
      expect(
        formatLastSyncedDetail(DateTime(2026, 12, 10, 9, 0), now),
        '12月10日 09:00',
      );
    });

    test('formats compact status timestamps', () {
      expect(formatLastSyncedCompact(null, now), '已同步');
      expect(
        formatLastSyncedCompact(DateTime(2026, 12, 17, 10, 29, 40), now),
        '刚刚同步',
      );
      expect(
        formatLastSyncedCompact(DateTime(2026, 12, 17, 10, 18), now),
        '12 分钟前同步',
      );
      expect(
        formatLastSyncedCompact(DateTime(2026, 12, 17, 9, 0), now),
        '上次同步 今天 09:00',
      );
    });
  });

  group('sync_error_copy', () {
    test('resolveSyncErrorMessage falls back on null or blank messages', () {
      expect(resolveSyncErrorMessage(null), defaultSyncErrorMessage);
      expect(resolveSyncErrorMessage(''), defaultSyncErrorMessage);
      expect(resolveSyncErrorMessage('   \n\t '), defaultSyncErrorMessage);
      expect(resolveSyncErrorMessage('  鉴权失败  '), '鉴权失败');
    });
  });
}
