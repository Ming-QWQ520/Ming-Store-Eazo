import 'package:flutter_test/flutter_test.dart';
import 'package:ming_store/shared/utils/formatters.dart';

void main() {
  group('formatters', () {
    test('formatBytes', () {
      expect(formatBytes(0), '0 B');
      expect(formatBytes(512), '512 B');
      expect(formatBytes(1024), '1.00 KB');
      expect(formatBytes(1536), '1.50 KB');
      expect(formatBytes(1024 * 1024), '1.00 MB');
      expect(formatBytes(1024 * 1024 * 1024), '1.00 GB');
      expect(formatBytes(-1), '--');
    });

    test('formatSpeed', () {
      expect(formatSpeed(0), '0 B/s');
      expect(formatSpeed(2048), '2.00 KB/s');
    });

    test('formatCount', () {
      expect(formatCount(999), '999');
      expect(formatCount(1200), '1.2k');
      expect(formatCount(12000), '12k');
      expect(formatCount(1200000), '1.2M');
    });

    test('formatRelativeTime', () {
      final now = DateTime.utc(2026, 12, 30, 12);
      expect(formatRelativeTime(now.subtract(const Duration(seconds: 30)), now: now), '刚刚');
      expect(formatRelativeTime(now.subtract(const Duration(minutes: 5)), now: now), '5 分钟前');
      expect(formatRelativeTime(now.subtract(const Duration(hours: 3)), now: now), '3 小时前');
      expect(formatRelativeTime(now.subtract(const Duration(days: 2)), now: now), '2 天前');
      expect(formatRelativeTime(now.subtract(const Duration(days: 65)), now: now), '2 个月前');
      expect(formatRelativeTime(now.subtract(const Duration(days: 800)), now: now), '2 年前');
      expect(formatRelativeTime(null), '--');
    });

    test('formatDuration', () {
      expect(formatDuration(const Duration(seconds: 42)), '42s');
      expect(formatDuration(const Duration(minutes: 3, seconds: 5)), '3m 5s');
      expect(formatDuration(const Duration(hours: 1, minutes: 2)), '1h 2m');
      expect(formatDuration(null), '--');
    });
  });
}
