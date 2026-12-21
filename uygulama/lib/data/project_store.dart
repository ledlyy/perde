import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../model/project.dart';

/// Projeleri cihazda tek bir JSON dosyasında saklar.
class ProjectStore {
  ProjectStore({Future<Directory> Function()? directory}) : _directory = directory ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _directory;

  Future<File> _file() async => File('${(await _directory()).path}/projeler.json');

  Future<List<SazProject>> load() async {
    final f = await _file();
    if (!await f.exists()) {
      final demo = [demoProject()];
      await saveAll(demo);
      return demo;
    }
    try {
      final data = jsonDecode(await f.readAsString());
      final list = (data['projects'] as List).cast<Map<String, dynamic>>().map(SazProject.fromJson).toList();
      list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    } catch (_) {
      // Bozuk dosyayı kenara al, boş başla.
      await f.rename('${f.path}.bozuk');
      return [];
    }
  }

  Future<void> saveAll(List<SazProject> projects) async {
    final f = await _file();
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode({'version': 1, 'projects': projects.map((p) => p.toJson()).toList()}));
    await tmp.rename(f.path);
  }

  Future<List<SazProject>> upsert(SazProject p) async {
    final list = await load();
    final i = list.indexWhere((x) => x.id == p.id);
    if (i >= 0) {
      list[i] = p;
    } else {
      list.insert(0, p);
    }
    await saveAll(list);
    return list;
  }

  Future<List<SazProject>> delete(String id) async {
    final list = (await load())..removeWhere((x) => x.id == id);
    await saveAll(list);
    return list;
  }

  /// Spotify bağlantısı kesilince projelerdeki Spotify parça bağlantılarını siler.
  Future<void> forgetSpotifyLinks() async {
    final list = await load();
    if (!list.any((p) => p.spotify != null)) return;
    await saveAll(list.map((p) => p.spotify == null ? p : p.copyWith(clearSpotify: true)).toList());
  }
}
