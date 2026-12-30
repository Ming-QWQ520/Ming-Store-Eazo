import '../entities/actions_entities.dart';
import '../entities/issue_entities.dart';
import '../entities/release_entities.dart';
import '../entities/repo_entities.dart';

/// 分页结果。
class PageSlice<T> {
  const PageSlice({required this.items, required this.hasMore});

  final List<T> items;
  final bool hasMore;
}

/// 信息流排序方式。
enum FeedSort { stars, updated, created }

/// GitHub 数据访问接口（Domain 层）。
abstract class GitHubRepository {
  Future<PageSlice<RepoSummary>> fetchFeed({
    int page,
    int perPage,
    FeedSort sort,
    DateTime? now,
  });

  Future<PageSlice<RepoSummary>> searchRepos({
    required String query,
    int page,
    int perPage,
    String? language,
    int? minStars,
    int? pushedWithinDays,
    String sort,
  });

  Future<RepoDetail> fetchRepoDetail({required String owner, required String repo});

  Future<List<String>> fetchTopics({required String owner, required String repo});

  Future<String> fetchReadme({required String owner, required String repo, String? ref});

  Future<PageSlice<IssueSummary>> fetchIssues({
    required String owner,
    required String repo,
    String state,
    int page,
    int perPage,
  });

  Future<IssueSummary> fetchIssue({
    required String owner,
    required String repo,
    required int number,
  });

  Future<List<IssueComment>> fetchIssueComments({
    required String owner,
    required String repo,
    required int number,
    int page,
    int perPage,
  });

  Future<PageSlice<PullSummary>> fetchPulls({
    required String owner,
    required String repo,
    String state,
    int page,
    int perPage,
  });

  Future<PullSummary> fetchPull({
    required String owner,
    required String repo,
    required int number,
  });

  Future<List<PullFile>> fetchPullFiles({
    required String owner,
    required String repo,
    required int number,
  });

  Future<PageSlice<WorkflowRun>> fetchWorkflowRuns({
    required String owner,
    required String repo,
    int page,
    int perPage,
  });

  Future<List<WorkflowJob>> fetchWorkflowRunJobs({
    required String owner,
    required String repo,
    required int runId,
  });

  Future<PageSlice<Contributor>> fetchContributors({
    required String owner,
    required String repo,
    int page,
    int perPage,
  });

  Future<List<BranchInfo>> fetchBranches({required String owner, required String repo});

  Future<List<RepoContentEntry>> fetchContents({
    required String owner,
    required String repo,
    String? path,
    required String ref,
  });

  Future<FileContent> fetchFile({
    required String owner,
    required String repo,
    required String path,
    required String ref,
  });

  Future<PageSlice<CommitSummary>> fetchCommits({
    required String owner,
    required String repo,
    required String branch,
    int page,
    int perPage,
  });

  Future<CommitDetail> fetchCommit({
    required String owner,
    required String repo,
    required String sha,
  });

  Future<ReleaseInfo?> fetchLatestRelease({required String owner, required String repo});

  Future<String?> fetchReleaseAssetText(String url);
}
