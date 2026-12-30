import '../../utils/json_utils.dart';

/// 信息流 / 搜索结果中的仓库摘要。
class RepoSummary {
  const RepoSummary({
    required this.id,
    required this.name,
    required this.fullName,
    required this.owner,
    required this.ownerAvatarUrl,
    required this.description,
    required this.stars,
    required this.forks,
    required this.language,
    required this.defaultBranch,
    required this.htmlUrl,
    required this.topics,
    required this.updatedAt,
    required this.pushedAt,
    required this.isArchived,
  });

  factory RepoSummary.fromJson(Map<String, dynamic> json) {
    final owner = asMap(json['owner']);
    return RepoSummary(
      id: asInt(json['id']),
      name: asString(json['name']),
      fullName: asString(json['full_name']),
      owner: asString(owner['login']),
      ownerAvatarUrl: asString(owner['avatar_url']),
      description: asStringOrNull(json['description']),
      stars: asInt(json['stargazers_count']),
      forks: asInt(json['forks_count']),
      language: asStringOrNull(json['language']),
      defaultBranch: asString(json['default_branch'], fallback: 'main'),
      htmlUrl: asString(json['html_url']),
      topics: asStringList(json['topics']),
      updatedAt: asDate(json['updated_at']),
      pushedAt: asDate(json['pushed_at']),
      isArchived: asBool(json['archived']),
    );
  }

  final int id;
  final String name;
  final String fullName;
  final String owner;
  final String ownerAvatarUrl;
  final String? description;
  final int stars;
  final int forks;
  final String? language;
  final String defaultBranch;
  final String htmlUrl;
  final List<String> topics;
  final DateTime? updatedAt;
  final DateTime? pushedAt;
  final bool isArchived;
}

/// 仓库详情（含关注者、许可证、主页等完整字段）。
class RepoDetail {
  const RepoDetail({
    required this.id,
    required this.name,
    required this.fullName,
    required this.owner,
    required this.ownerAvatarUrl,
    required this.ownerType,
    required this.ownerHtmlUrl,
    required this.description,
    required this.topics,
    required this.stars,
    required this.watchers,
    required this.subscribers,
    required this.forks,
    required this.openIssuesCount,
    required this.defaultBranch,
    required this.language,
    required this.licenseName,
    required this.homepage,
    required this.htmlUrl,
    required this.sizeKb,
    required this.isPrivate,
    required this.isArchived,
    required this.isFork,
    required this.createdAt,
    required this.updatedAt,
    required this.pushedAt,
  });

  factory RepoDetail.fromJson(Map<String, dynamic> json, {List<String>? topics}) {
    final owner = asMap(json['owner']);
    final license = asMap(json['license']);
    return RepoDetail(
      id: asInt(json['id']),
      name: asString(json['name']),
      fullName: asString(json['full_name']),
      owner: asString(owner['login']),
      ownerAvatarUrl: asString(owner['avatar_url']),
      ownerType: asString(owner['type'], fallback: 'User'),
      ownerHtmlUrl: asString(owner['html_url']),
      description: asStringOrNull(json['description']),
      topics: topics ?? asStringList(json['topics']),
      stars: asInt(json['stargazers_count']),
      watchers: asInt(json['watchers_count'], fallback: asInt(json['stargazers_count'])),
      subscribers: asInt(json['subscribers_count']),
      forks: asInt(json['forks_count']),
      openIssuesCount: asInt(json['open_issues_count']),
      defaultBranch: asString(json['default_branch'], fallback: 'main'),
      language: asStringOrNull(json['language']),
      licenseName: asStringOrNull(license['spdx_id']) ?? asStringOrNull(license['name']),
      homepage: asStringOrNull(json['homepage']),
      htmlUrl: asString(json['html_url']),
      sizeKb: asInt(json['size']),
      isPrivate: asBool(json['private']),
      isArchived: asBool(json['archived']),
      isFork: asBool(json['fork']),
      createdAt: asDate(json['created_at']),
      updatedAt: asDate(json['updated_at']),
      pushedAt: asDate(json['pushed_at']),
    );
  }

  final int id;
  final String name;
  final String fullName;
  final String owner;
  final String ownerAvatarUrl;
  final String ownerType;
  final String ownerHtmlUrl;
  final String? description;
  final List<String> topics;
  final int stars;
  final int watchers;
  final int subscribers;
  final int forks;
  final int openIssuesCount;
  final String defaultBranch;
  final String? language;
  final String? licenseName;
  final String? homepage;
  final String htmlUrl;
  final int sizeKb;
  final bool isPrivate;
  final bool isArchived;
  final bool isFork;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? pushedAt;
}

class RepoContentEntry {
  const RepoContentEntry({
    required this.name,
    required this.path,
    required this.type,
    required this.size,
  });

  factory RepoContentEntry.fromJson(Map<String, dynamic> json) => RepoContentEntry(
        name: asString(json['name']),
        path: asString(json['path']),
        type: asString(json['type'], fallback: 'file'),
        size: asInt(json['size']),
      );

  final String name;
  final String path;
  final String type;
  final int size;

  bool get isDirectory => type == 'dir';
}

class FileContent {
  const FileContent({
    required this.path,
    required this.name,
    required this.size,
    required this.content,
    required this.isBinary,
    required this.downloadUrl,
  });

  final String path;
  final String name;
  final int size;
  final String content;
  final bool isBinary;
  final String downloadUrl;
}

class BranchInfo {
  const BranchInfo({required this.name, required this.isProtected});

  factory BranchInfo.fromJson(Map<String, dynamic> json) => BranchInfo(
        name: asString(json['name']),
        isProtected: asBool(json['protected']),
      );

  final String name;
  final bool isProtected;
}

class Contributor {
  const Contributor({
    required this.login,
    required this.avatarUrl,
    required this.contributions,
    required this.htmlUrl,
    required this.type,
  });

  factory Contributor.fromJson(Map<String, dynamic> json) => Contributor(
        login: asString(json['login']),
        avatarUrl: asString(json['avatar_url']),
        contributions: asInt(json['contributions']),
        htmlUrl: asString(json['html_url']),
        type: asString(json['type'], fallback: 'User'),
      );

  final String login;
  final String avatarUrl;
  final int contributions;
  final String htmlUrl;
  final String type;
}

class CommitSummary {
  const CommitSummary({
    required this.sha,
    required this.message,
    required this.authorName,
    required this.authorLogin,
    required this.avatarUrl,
    required this.date,
    required this.htmlUrl,
  });

  factory CommitSummary.fromJson(Map<String, dynamic> json) {
    final commit = asMap(json['commit']);
    final author = asMap(commit['author']);
    final user = asMap(json['author']);
    return CommitSummary(
      sha: asString(json['sha']),
      message: asString(commit['message']),
      authorName: asString(author['name'], fallback: asString(user['login'], fallback: '未知')),
      authorLogin: asStringOrNull(user['login']),
      avatarUrl: asStringOrNull(user['avatar_url']),
      date: asDate(author['date']),
      htmlUrl: asString(json['html_url']),
    );
  }

  final String sha;
  final String message;
  final String authorName;
  final String? authorLogin;
  final String? avatarUrl;
  final DateTime? date;
  final String htmlUrl;

  String get shortSha => sha.length > 7 ? sha.substring(0, 7) : sha;

  String get title => message.split('\n').first;
}

class CommitFile {
  const CommitFile({
    required this.filename,
    required this.status,
    required this.additions,
    required this.deletions,
    required this.patch,
    required this.previousFilename,
  });

  factory CommitFile.fromJson(Map<String, dynamic> json) => CommitFile(
        filename: asString(json['filename']),
        status: asString(json['status'], fallback: 'modified'),
        additions: asInt(json['additions']),
        deletions: asInt(json['deletions']),
        patch: asStringOrNull(json['patch']),
        previousFilename: asStringOrNull(json['previous_filename']),
      );

  final String filename;
  final String status;
  final int additions;
  final int deletions;
  final String? patch;
  final String? previousFilename;
}

class CommitDetail {
  const CommitDetail({
    required this.sha,
    required this.message,
    required this.authorName,
    required this.avatarUrl,
    required this.date,
    required this.additions,
    required this.deletions,
    required this.files,
  });

  factory CommitDetail.fromJson(Map<String, dynamic> json) {
    final commit = asMap(json['commit']);
    final author = asMap(commit['author']);
    final user = asMap(json['author']);
    final stats = asMap(json['stats']);
    return CommitDetail(
      sha: asString(json['sha']),
      message: asString(commit['message']),
      authorName: asString(author['name'], fallback: asString(user['login'], fallback: '未知')),
      avatarUrl: asStringOrNull(user['avatar_url']),
      date: asDate(author['date']),
      additions: asInt(stats['additions']),
      deletions: asInt(stats['deletions']),
      files: asMapList(json['files']).map(CommitFile.fromJson).toList(growable: false),
    );
  }

  final String sha;
  final String message;
  final String authorName;
  final String? avatarUrl;
  final DateTime? date;
  final int additions;
  final int deletions;
  final List<CommitFile> files;

  String get shortSha => sha.length > 7 ? sha.substring(0, 7) : sha;
}
