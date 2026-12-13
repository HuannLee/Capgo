import 'dart:convert';

typedef Data = Map<String, dynamic>;
Data bodyOf(Map<String, Object?> row) => row['body_json'] == null
    ? {'text': row['content_text'] ?? ''}
    : jsonDecode(row['body_json'] as String) as Data;

List<Data> objects(Object? value) => ((value as List?) ?? []).cast<Data>();

bool published(Map<String, Object?> row) =>
    row['remote_owner'] != null ||
    const ['class', 'friends'].contains(row['published_access']);

String uniqueTitle(String name, Iterable<String> existing) {
  final names = existing.map((s) => s.toLowerCase()).toSet();
  final dot = name.lastIndexOf('.');
  final stem = dot > 0 ? name.substring(0, dot) : name;
  final ext = dot > 0 ? name.substring(dot) : '';
  var candidate = name;
  for (int i = 2; names.contains(candidate.toLowerCase()); i++) {
    candidate = '$stem ($i)$ext';
  }
  return candidate;
}

class Branches {
  Branches(this.nodes);
  final List<Data> nodes;
  Set<String> subtree(String id) {
    final ids = {id};
    for (int i = 0; i < nodes.length; i++) {
      final n = ids.length;
      ids.addAll(
        nodes
            .where((e) => ids.contains(e['parent']))
            .map((e) => e['id'] as String)
            .toList(),
      );
      if (ids.length == n) break;
    }
    return ids;
  }

  bool connect(Data node, Data parent) {
    if (node['parent'] == null || subtree(node['id']).contains(parent['id'])) {
      return false;
    }
    node['parent'] = parent['id'];
    return true;
  }

  void remove(Data node) {
    if (node['parent'] == null) return;
    final ids = subtree(node['id']);
    nodes.removeWhere((n) => ids.contains(n['id']));
  }
}

class ReadingState {
  ReadingState(this.page, this.count, this.marks);
  final int page, count;
  final Set<int> marks;
  ReadingState go(int value) =>
      ReadingState(value.clamp(1, count), count, marks);
  void toggle() {
    if (!marks.add(page)) marks.remove(page);
  }

  Data fields() => {
    'current_page': page,
    'page_count': count,
    'bookmarks': jsonEncode(marks.toList()..sort()),
    'read_at': DateTime.now().toUtc().toIso8601String(),
  };
}
