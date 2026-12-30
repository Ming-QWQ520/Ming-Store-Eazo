/// JSON 解析小工具：把所有来自网络的动态值安全地转换成强类型字段。
library;

String asString(Object? value, {String fallback = ''}) {
  if (value == null) return fallback;
  if (value is String) return value;
  return '$value';
}

String? asStringOrNull(Object? value) {
  if (value == null) return null;
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  return '$value';
}

int asInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

int? asIntOrNull(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double asDouble(Object? value, {double fallback = 0}) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

bool asBool(Object? value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is String) return value.toLowerCase() == 'true';
  return fallback;
}

DateTime? asDate(Object? value) {
  if (value is String) return DateTime.tryParse(value)?.toUtc();
  return null;
}

List<String> asStringList(Object? value) {
  if (value is List) {
    return value.map((e) => '$e').toList(growable: false);
  }
  return const [];
}

Map<String, dynamic> asMap(Object? value) {
  if (value is Map) {
    return value.map((key, val) => MapEntry('$key', val));
  }
  return const {};
}

List<Map<String, dynamic>> asMapList(Object? value) {
  if (value is List) {
    return value.whereType<Map>().map((e) => asMap(e)).toList(growable: false);
  }
  return const [];
}

/// 安全地按 `a.b.0.c` 这样的路径读取 JSON 字段。
Object? readJsonPath(Object? root, String path) {
  Object? current = root;
  for (final segment in path.split('.')) {
    if (current == null) return null;
    if (current is Map) {
      current = current[segment];
    } else if (current is List) {
      final index = int.tryParse(segment);
      if (index == null || index < 0 || index >= current.length) return null;
      current = current[index];
    } else {
      return null;
    }
  }
  return current;
}
