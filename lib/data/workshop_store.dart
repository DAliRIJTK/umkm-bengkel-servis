import 'dart:convert';
import 'dart:io';

import 'package:umkm_app/domain/workshop_models.dart';

abstract interface class WorkshopStore {
  Future<WorkshopSnapshot?> load();
  Future<void> save(WorkshopSnapshot snapshot);
}

class InMemoryWorkshopStore implements WorkshopStore {
  WorkshopSnapshot? _snapshot;

  @override
  Future<WorkshopSnapshot?> load() async {
    if (_snapshot == null) return null;
    return WorkshopSnapshot.fromJson(
      jsonDecode(jsonEncode(_snapshot!.toJson())) as Map<String, dynamic>,
    );
  }

  @override
  Future<void> save(WorkshopSnapshot snapshot) async {
    _snapshot = WorkshopSnapshot.fromJson(
      jsonDecode(jsonEncode(snapshot.toJson())) as Map<String, dynamic>,
    );
  }
}

class JsonFileWorkshopStore implements WorkshopStore {
  JsonFileWorkshopStore(this.file);

  final File file;

  @override
  Future<WorkshopSnapshot?> load() async {
    if (!await file.exists()) {
      return null;
    }
    final content = await file.readAsString();
    if (content.trim().isEmpty) {
      return null;
    }
    final decoded = jsonDecode(content) as Map<String, dynamic>;
    return WorkshopSnapshot.fromJson(decoded);
  }

  @override
  Future<void> save(WorkshopSnapshot snapshot) async {
    await file.parent.create(recursive: true);
    final tmpFile = File('${file.path}.tmp');
    final encoded = const JsonEncoder.withIndent(
      '  ',
    ).convert(snapshot.toJson());
    await tmpFile.writeAsString(encoded, flush: true);
    await tmpFile.rename(file.path);
  }
}
