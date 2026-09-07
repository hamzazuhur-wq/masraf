import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// تخزين محلي خفيف بدون codegen — JSON per workspace
/// يغطي P6.1: قراءة بدون نت + queue كتابة + مزامنة last-write-wins
class LocalCache {
  LocalCache._();
  static final LocalCache I = LocalCache._();

  Future<Directory> _dir() => getApplicationSupportDirectory();

  Future<File> _file(String name) async {
    final d = await _dir();
    return File(p.join(d.path, name));
  }

  Future<List<Map<String, dynamic>>> read(String key) async {
    try {
      final f = await _file('$key.json');
      if (!await f.exists()) return [];
      final s = await f.readAsString();
      final j = jsonDecode(s) as List;
      return j.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  Future<void> write(String key, List<Map<String, dynamic>> data) async {
    final f = await _file('$key.json');
    await f.writeAsString(jsonEncode(data));
  }

  // queue للكتابة الأوفلاين
  Future<List<Map<String, dynamic>>> readQueue() => read('_queue');
  Future<void> pushQueue(Map<String, dynamic> entry) async {
    final q = await readQueue();
    q.add(entry);
    await write('_queue', q);
  }

  Future<void> clearQueue() => write('_queue', []);

  // helpers per workspace
  String txnsKey(String ws) => 'txns_$ws';
  String catsKey(String ws) => 'cats_$ws';
  String notifsKey(String ws) => 'notifs_$ws';
}