import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/domain/entities/actions_entities.dart';
import '../../core/domain/entities/issue_entities.dart';
import '../../core/domain/entities/repo_entities.dart';
import '../../core/providers/core_providers.dart';

part 'repo_detail_controllers.g.dart';

/// 仓库详情聚合（详情 + topics + 分支列表）。
class RepoBundle {
  const RepoBundle({required this.detail, required this.topics, required this.branches});

  final RepoDetail detail;
  final List<String> topics;
  final List<BranchInfo> branches;
}

@riverpod
Future<RepoBundle> repoBundle(Ref ref, String owner, String repo) async {
  final repository = ref.watch(githubRepositoryProvider);
  final detail = await repository.fetchRepoDetail(owner: owner, repo: repo);
  List<String> topics;
  try {
    topics = await repository.fetchTopics(owner: owner, repo: repo);
  } on Object {
    topics = detail.topics;
  }
  List<BranchInfo> branches;
  try {
    branches = await repository.fetchBranches(owner: owner, repo: repo);
  } on Object {
    branches = [BranchInfo(name: detail.defaultBranch, isProtected: false)];
  }
  return RepoBundle(detail: detail, topics: topics, branches: branches);
}

@riverpod
Future<String> readmeContent(Ref ref, String owner, String repo, String branch) async {
  final repository = ref.watch(githubRepositoryProvider);
  return repository.fetchReadme(owner: owner, repo: repo, ref: branch);
}

/// 当前分支选择（每个仓库一份，null 表示使用默认分支）。
@riverpod
class BranchSelection extends _$BranchSelection {
  @override
  String? build(String owner, String repo) => null;

  void select(String branch) {
    state = branch;
  }
}

@riverpod
Future<List<RepoContentEntry>> directoryContents(
  Ref ref,
  String owner,
  String repo,
  String branch,
  String path,
) async {
  return ref.watch(githubRepositoryProvider).fetchContents(
        owner: owner,
        repo: repo,
        path: path,
        ref: branch,
      );
}

@riverpod
Future<FileContent> fileContent(
  Ref ref,
  String owner,
  String repo,
  String branch,
  String path,
) async {
  return ref.watch(githubRepositoryProvider).fetchFile(
        owner: owner,
        repo: repo,
        path: path,
        ref: branch,
      );
}

class IssueBundle {
  const IssueBundle({required this.issue, required this.comments});

  final IssueSummary issue;
  final List<IssueComment> comments;
}

@riverpod
Future<IssueBundle> issueDetail(Ref ref, String owner, String repo, int number) async {
  final repository = ref.watch(githubRepositoryProvider);
  final issue = await repository.fetchIssue(owner: owner, repo: repo, number: number);
  List<IssueComment> comments;
  try {
    comments = await repository.fetchIssueComments(owner: owner, repo: repo, number: number);
  } on Object {
    comments = const [];
  }
  return IssueBundle(issue: issue, comments: comments);
}

class PullBundle {
  const PullBundle({required this.pull, required this.files, required this.comments});

  final PullSummary pull;
  final List<PullFile> files;
  final List<IssueComment> comments;
}

@riverpod
Future<PullBundle> pullDetail(Ref ref, String owner, String repo, int number) async {
  final repository = ref.watch(githubRepositoryProvider);
  final pull = await repository.fetchPull(owner: owner, repo: repo, number: number);
  List<PullFile> files;
  try {
    files = await repository.fetchPullFiles(owner: owner, repo: repo, number: number);
  } on Object {
    files = const [];
  }
  List<IssueComment> comments;
  try {
    comments = await repository.fetchIssueComments(owner: owner, repo: repo, number: number);
  } on Object {
    comments = const [];
  }
  return PullBundle(pull: pull, files: files, comments: comments);
}

@riverpod
Future<List<WorkflowJob>> workflowRunJobs(Ref ref, String owner, String repo, int runId) async {
  return ref.watch(githubRepositoryProvider).fetchWorkflowRunJobs(
        owner: owner,
        repo: repo,
        runId: runId,
      );
}

@riverpod
Future<CommitDetail> commitDetail(Ref ref, String owner, String repo, String sha) async {
  return ref.watch(githubRepositoryProvider).fetchCommit(owner: owner, repo: repo, sha: sha);
}
