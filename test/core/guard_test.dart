import 'package:flutter_test/flutter_test.dart';
import 'package:ming_store/app/router/routes.dart';
import 'package:ming_store/features/detail/router_parts.dart';

void main() {
  group('guardLocation 路由守卫', () {
    test('空路径与根路径重定向到首页', () {
      expect(
        guardLocation(location: '', pathParameters: const {}, queryParameters: const {}),
        Routes.feed,
      );
      expect(
        guardLocation(location: '/', pathParameters: const {}, queryParameters: const {}),
        Routes.feed,
      );
    });

    test('仓库路径缺少 owner 或 repo 时回首页', () {
      expect(
        guardLocation(location: '/repo', pathParameters: const {}, queryParameters: const {}),
        Routes.feed,
      );
      expect(
        guardLocation(
          location: '/repo/flutter',
          pathParameters: const {'owner': 'flutter'},
          queryParameters: const {},
        ),
        Routes.feed,
      );
    });

    test('非法的 owner/repo 字符被拦截', () {
      expect(
        guardLocation(
          location: '/repo/../etc/passwd',
          pathParameters: const {'owner': '..', 'repo': 'passwd'},
          queryParameters: const {},
        ),
        Routes.feed,
      );
      expect(
        guardLocation(
          location: '/repo/flutter/flutter%20x',
          pathParameters: const {'owner': 'flutter', 'repo': 'flutter x'},
          queryParameters: const {},
        ),
        Routes.feed,
      );
    });

    test('合法仓库路径放行', () {
      expect(
        guardLocation(
          location: '/repo/flutter/flutter',
          pathParameters: const {'owner': 'flutter', 'repo': 'flutter'},
          queryParameters: const {},
        ),
        isNull,
      );
      expect(
        guardLocation(
          location: '/repo/Ming-QWQ520/Ming-Store-Eazo',
          pathParameters: const {'owner': 'Ming-QWQ520', 'repo': 'Ming-Store-Eazo'},
          queryParameters: const {},
        ),
        isNull,
      );
    });

    test('文件页缺少 path 时回退到仓库页', () {
      expect(
        guardLocation(
          location: '/repo/flutter/flutter/blob',
          pathParameters: const {'owner': 'flutter', 'repo': 'flutter'},
          queryParameters: const {},
        ),
        Routes.repo('flutter', 'flutter'),
      );
      expect(
        guardLocation(
          location: '/repo/flutter/flutter/blob',
          pathParameters: const {'owner': 'flutter', 'repo': 'flutter'},
          queryParameters: const {'path': 'lib/main.dart', 'branch': 'main'},
        ),
        isNull,
      );
    });

    test('其它路径不受影响', () {
      expect(
        guardLocation(location: '/settings', pathParameters: const {}, queryParameters: const {}),
        isNull,
      );
      expect(
        guardLocation(location: '/downloads', pathParameters: const {}, queryParameters: const {}),
        isNull,
      );
    });
  });

  group('Routes 路径构造', () {
    test('仓库与子路径拼接正确', () {
      expect(Routes.repo('flutter', 'flutter'), '/repo/flutter/flutter');
      expect(Routes.repoIssue('a', 'b', 7), '/repo/a/b/issues/7');
      expect(Routes.repoCommit('a', 'b', 'abc123'), '/repo/a/b/commits/abc123');
      expect(
        Routes.repoBlob('a', 'b', 'main', 'lib/x.dart'),
        '/repo/a/b/blob?branch=main&path=${Uri.encodeQueryComponent('lib/x.dart')}',
      );
      expect(Routes.settingsProviderEdit('deepseek'), '/settings/providers/deepseek');
    });
  });
}
