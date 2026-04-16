import 'dart:io';
import 'dart:convert';

void main() {
  final file = File('tags.json');
  final json = jsonDecode(file.readAsStringSync());
  final List data = json['data'];
  final buf = StringBuffer();
  
  buf.writeln('class MangaDexTags {');
  buf.writeln('  static const List<Map<String, String>> allTags = [');
  for (var t in data) {
    String name = t['attributes']['name']['en'];
    name = name.replaceAll("'", ""); // just strip quotes to avoid dart literal collision completely
    buf.writeln("    { 'id': '${t['id']}', 'name': '$name', 'group': '${t['attributes']['group']}' },");
  }
  buf.writeln('  ];');
  buf.writeln('}');
  
  File('lib/models/mangadex_tags.dart').writeAsStringSync(buf.toString().replaceAll('\\\\', '\\'));
}
