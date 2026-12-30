import 'package:flutter/material.dart';

import 'tabs/actions_tab.dart';
import 'tabs/issues_tab.dart';
import 'tabs/pulls_tab.dart';

/// /repo/:owner/:repo/issues
class IssuesListPage extends StatelessWidget {
  const IssuesListPage({super.key, required this.owner, required this.repo});

  final String owner;
  final String repo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('$owner/$repo 议题')),
      body: IssuesTab(owner: owner, repo: repo),
    );
  }
}

/// /repo/:owner/:repo/pulls
class PullsListPage extends StatelessWidget {
  const PullsListPage({super.key, required this.owner, required this.repo});

  final String owner;
  final String repo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('$owner/$repo 拉取请求')),
      body: PullsTab(owner: owner, repo: repo),
    );
  }
}

/// /repo/:owner/:repo/actions
class ActionsListPage extends StatelessWidget {
  const ActionsListPage({super.key, required this.owner, required this.repo});

  final String owner;
  final String repo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('$owner/$repo Actions')),
      body: ActionsTab(owner: owner, repo: repo),
    );
  }
}
