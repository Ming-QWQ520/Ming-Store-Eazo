import '../../utils/json_utils.dart';

class IssueLabel {
  const IssueLabel({required this.name, required this.color});

  factory IssueLabel.fromJson(Map<String, dynamic> json) => IssueLabel(
        name: asString(json['name']),
        color: asString(json['color'], fallback: '888888'),
      );

  final String name;
  final String color;
}

class IssueSummary {
  const IssueSummary({
    required this.number,
    required this.title,
    required this.state,
    required this.isPullRequest,
    required this.author,
    required this.avatarUrl,
    required this.createdAt,
    required this.updatedAt,
    required this.comments,
    required this.labels,
    required this.htmlUrl,
    required this.body,
  });

  factory IssueSummary.fromJson(Map<String, dynamic> json) {
    final user = asMap(json['user']);
    return IssueSummary(
      number: asInt(json['number']),
      title: asString(json['title']),
      state: asString(json['state'], fallback: 'open'),
      isPullRequest: json['pull_request'] != null,
      author: asString(user['login'], fallback: 'ghost'),
      avatarUrl: asString(user['avatar_url']),
      createdAt: asDate(json['created_at']),
      updatedAt: asDate(json['updated_at']),
      comments: asInt(json['comments']),
      labels: asMapList(json['labels']).map(IssueLabel.fromJson).toList(growable: false),
      htmlUrl: asString(json['html_url']),
      body: asStringOrNull(json['body']),
    );
  }

  final int number;
  final String title;
  final String state;
  final bool isPullRequest;
  final String author;
  final String avatarUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int comments;
  final List<IssueLabel> labels;
  final String htmlUrl;
  final String? body;

  bool get isOpen => state == 'open';
}

class IssueComment {
  const IssueComment({
    required this.id,
    required this.author,
    required this.avatarUrl,
    required this.body,
    required this.createdAt,
    required this.htmlUrl,
  });

  factory IssueComment.fromJson(Map<String, dynamic> json) {
    final user = asMap(json['user']);
    return IssueComment(
      id: asInt(json['id']),
      author: asString(user['login'], fallback: 'ghost'),
      avatarUrl: asString(user['avatar_url']),
      body: asString(json['body']),
      createdAt: asDate(json['created_at']),
      htmlUrl: asString(json['html_url']),
    );
  }

  final int id;
  final String author;
  final String avatarUrl;
  final String body;
  final DateTime? createdAt;
  final String htmlUrl;
}

class PullSummary {
  const PullSummary({
    required this.number,
    required this.title,
    required this.state,
    required this.isDraft,
    required this.author,
    required this.avatarUrl,
    required this.createdAt,
    required this.updatedAt,
    required this.headBranch,
    required this.baseBranch,
    required this.comments,
    required this.htmlUrl,
    required this.body,
  });

  factory PullSummary.fromJson(Map<String, dynamic> json) {
    final user = asMap(json['user']);
    final head = asMap(json['head']);
    final base = asMap(json['base']);
    return PullSummary(
      number: asInt(json['number']),
      title: asString(json['title']),
      state: asString(json['state'], fallback: 'open'),
      isDraft: asBool(json['draft']),
      author: asString(user['login'], fallback: 'ghost'),
      avatarUrl: asString(user['avatar_url']),
      createdAt: asDate(json['created_at']),
      updatedAt: asDate(json['updated_at']),
      headBranch: asString(head['ref']),
      baseBranch: asString(base['ref']),
      comments: asInt(json['comments']),
      htmlUrl: asString(json['html_url']),
      body: asStringOrNull(json['body']),
    );
  }

  final int number;
  final String title;
  final String state;
  final bool isDraft;
  final String author;
  final String avatarUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String headBranch;
  final String baseBranch;
  final int comments;
  final String htmlUrl;
  final String? body;

  bool get isOpen => state == 'open';
}

class PullFile {
  const PullFile({
    required this.filename,
    required this.status,
    required this.additions,
    required this.deletions,
    required this.patch,
  });

  factory PullFile.fromJson(Map<String, dynamic> json) => PullFile(
        filename: asString(json['filename']),
        status: asString(json['status'], fallback: 'modified'),
        additions: asInt(json['additions']),
        deletions: asInt(json['deletions']),
        patch: asStringOrNull(json['patch']),
      );

  final String filename;
  final String status;
  final int additions;
  final int deletions;
  final String? patch;
}
