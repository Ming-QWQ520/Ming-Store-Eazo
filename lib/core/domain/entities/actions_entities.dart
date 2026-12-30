import '../../utils/json_utils.dart';

class WorkflowRun {
  const WorkflowRun({
    required this.id,
    required this.name,
    required this.displayTitle,
    required this.status,
    required this.conclusion,
    required this.branch,
    required this.event,
    required this.runNumber,
    required this.createdAt,
    required this.updatedAt,
    required this.htmlUrl,
  });

  factory WorkflowRun.fromJson(Map<String, dynamic> json) => WorkflowRun(
        id: asInt(json['id']),
        name: asString(json['name'], fallback: 'workflow'),
        displayTitle: asString(json['display_title']),
        status: asString(json['status'], fallback: 'queued'),
        conclusion: asStringOrNull(json['conclusion']),
        branch: asString(json['head_branch']),
        event: asString(json['event'], fallback: 'push'),
        runNumber: asInt(json['run_number']),
        createdAt: asDate(json['created_at']),
        updatedAt: asDate(json['updated_at']),
        htmlUrl: asString(json['html_url']),
      );

  final int id;
  final String name;
  final String displayTitle;
  final String status;
  final String? conclusion;
  final String branch;
  final String event;
  final int runNumber;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String htmlUrl;

  bool get isRunning => status == 'in_progress' || status == 'queued';

  Duration? get duration {
    final start = createdAt;
    final end = updatedAt;
    if (start == null || end == null) return null;
    final diff = end.difference(start);
    return diff.isNegative ? null : diff;
  }
}

class WorkflowJob {
  const WorkflowJob({
    required this.id,
    required this.name,
    required this.status,
    required this.conclusion,
    required this.startedAt,
    required this.completedAt,
    required this.steps,
  });

  factory WorkflowJob.fromJson(Map<String, dynamic> json) => WorkflowJob(
        id: asInt(json['id']),
        name: asString(json['name'], fallback: 'job'),
        status: asString(json['status'], fallback: 'queued'),
        conclusion: asStringOrNull(json['conclusion']),
        startedAt: asDate(json['started_at']),
        completedAt: asDate(json['completed_at']),
        steps: asMapList(json['steps']).map(WorkflowStep.fromJson).toList(growable: false),
      );

  final int id;
  final String name;
  final String status;
  final String? conclusion;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final List<WorkflowStep> steps;

  Duration? get duration {
    final start = startedAt;
    final end = completedAt;
    if (start == null || end == null) return null;
    final diff = end.difference(start);
    return diff.isNegative ? null : diff;
  }
}

class WorkflowStep {
  const WorkflowStep({
    required this.name,
    required this.status,
    required this.conclusion,
    required this.number,
  });

  factory WorkflowStep.fromJson(Map<String, dynamic> json) => WorkflowStep(
        name: asString(json['name']),
        status: asString(json['status'], fallback: 'queued'),
        conclusion: asStringOrNull(json['conclusion']),
        number: asInt(json['number']),
      );

  final String name;
  final String status;
  final String? conclusion;
  final int number;
}
