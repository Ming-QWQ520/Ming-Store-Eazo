import 'package:flutter_test/flutter_test.dart';
import 'package:ming_store/core/network/gh_proxy.dart';

void main() {
  group('GhProxy', () {
    test('开启时把 GitHub 资源拼在 gh-proxy 之后', () {
      const proxy = GhProxy();
      expect(
        proxy.accelerate('https://github.com/owner/repo/releases/download/v1.0.0/app.apk'),
        'https://gh-proxy.com/https://github.com/owner/repo/releases/download/v1.0.0/app.apk',
      );
      expect(
        proxy.accelerate('https://raw.githubusercontent.com/owner/repo/main/README.md'),
        'https://gh-proxy.com/https://raw.githubusercontent.com/owner/repo/main/README.md',
      );
    });

    test('已经带代理前缀的 URL 不会重复加速', () {
      const proxy = GhProxy();
      const already = 'https://gh-proxy.com/https://github.com/owner/repo/releases/download/v1/app.apk';
      expect(proxy.accelerate(already), already);
    });

    test('非 GitHub 域名保持原样', () {
      const proxy = GhProxy();
      expect(proxy.accelerate('https://example.com/app.apk'), 'https://example.com/app.apk');
      expect(proxy.accelerate('https://avatars.githubusercontent.com/u/1'), 'https://avatars.githubusercontent.com/u/1');
      expect(proxy.accelerate('not a url'), 'not a url');
    });

    test('关闭开关后不做任何改写', () {
      const proxy = GhProxy(enabled: false);
      const url = 'https://github.com/owner/repo/releases/download/v1/app.apk';
      expect(proxy.accelerate(url), url);
    });

    test('rawFileUrl 会加速并编码路径', () {
      const proxy = GhProxy();
      final url = proxy.rawFileUrl(owner: 'o', repo: 'r', branch: 'main', path: 'lib/a b.dart');
      expect(url, startsWith('https://gh-proxy.com/https://raw.githubusercontent.com/o/r/main/'));
      expect(url, contains('a%20b.dart'));
    });

    test('releaseAssetUrl 与 accelerate 保持一致', () {
      const proxy = GhProxy();
      const url = 'https://github.com/o/r/releases/download/v1/app.apk';
      expect(proxy.releaseAssetUrl(url), proxy.accelerate(url));
    });

    test('accelerateNullable 处理 null 与空串', () {
      const proxy = GhProxy();
      expect(proxy.accelerateNullable(null), isNull);
      expect(proxy.accelerateNullable('   '), isNull);
      expect(proxy.accelerateNullable('https://github.com/o/r'), 'https://gh-proxy.com/https://github.com/o/r');
    });
  });
}
