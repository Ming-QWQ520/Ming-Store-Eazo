/// 语义化路由路径（go_router）。
class Routes {
  const Routes._();

  static const String feed = '/feed';
  static const String search = '/search';
  static const String downloads = '/downloads';
  static const String library = '/library';
  static const String settings = '/settings';
  static const String settingsProviders = '/settings/providers';
  static const String settingsToken = '/settings/token';
  static const String settingsGlass = '/settings/glass';
  static String settingsProviderEdit(String providerId) => '/settings/providers/$providerId';

  static String repo(String owner, String repo) => '/repo/$owner/$repo';
  static String repoIssues(String owner, String repo) => '/repo/$owner/$repo/issues';
  static String repoIssue(String owner, String repo, int number) => '/repo/$owner/$repo/issues/$number';
  static String repoPulls(String owner, String repo) => '/repo/$owner/$repo/pulls';
  static String repoPull(String owner, String repo, int number) => '/repo/$owner/$repo/pulls/$number';
  static String repoActions(String owner, String repo) => '/repo/$owner/$repo/actions';
  static String repoActionRun(String owner, String repo, int runId) => '/repo/$owner/$repo/actions/$runId';
  static String repoCommit(String owner, String repo, String sha) => '/repo/$owner/$repo/commits/$sha';
  static String repoBlob(String owner, String repo, String branch, String path) =>
      '/repo/$owner/$repo/blob?branch=${Uri.encodeQueryComponent(branch)}&path=${Uri.encodeQueryComponent(path)}';
}
