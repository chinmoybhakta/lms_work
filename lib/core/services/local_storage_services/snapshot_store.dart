import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:learn_relay/core/utils/json.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

abstract class SnapshotStore {
  Future<J?> read(String key);
  Future<void> write(String key, J snapshot);
  Future<void> remove(String key);
}

/// Android/iOS: one SQLite row; records, pending operations and cursor are
/// committed together. Web is a preview fallback, not the native durability path.
class DeviceStore implements SnapshotStore {
  Database? _db;
  Future<Database> db() async => _db ??= await openDatabase(
        p.join(await getDatabasesPath(), 'learnrelay.db'),
        version: 1,
        onCreate: (db, v) => db.execute(
          'CREATE TABLE snapshots (account TEXT PRIMARY KEY, payload TEXT NOT NULL)',
        ),
      );
  @override
  Future<J?> read(String key) async {
    String? raw;
    if (kIsWeb) {
      raw = (await SharedPreferences.getInstance()).getString('relay:$key');
    } else {
      final result = await (await db()).query(
        'snapshots',
        where: 'account = ?',
        whereArgs: [key],
      );
      if (result.isNotEmpty) raw = result.first['payload'] as String;
    }
    return raw == null ? null : obj(jsonDecode(raw));
  }

  @override
  Future<void> write(String key, J snapshot) async {
    final raw = jsonEncode(snapshot);
    if (kIsWeb) {
      if (!await (await SharedPreferences.getInstance()).setString(
        'relay:$key',
        raw,
      )) {
        throw StateError('Could not save learning data');
      }
    } else {
      await (await db()).transaction(
        (t) => t.insert(
            'snapshots',
            {
              'account': key,
              'payload': raw,
            },
            conflictAlgorithm: ConflictAlgorithm.replace),
      );
    }
  }

  @override
  Future<void> remove(String key) async {
    if (kIsWeb) {
      await (await SharedPreferences.getInstance()).remove('relay:$key');
    } else {
      await (await db()).delete(
        'snapshots',
        where: 'account = ?',
        whereArgs: [key],
      );
    }
  }
}

class MemoryStore implements SnapshotStore {
  final Map<String, String> data = {};
  @override
  Future<J?> read(String key) async =>
      data[key] == null ? null : obj(jsonDecode(data[key]!));
  @override
  Future<void> write(String key, J snapshot) async {
    data[key] = jsonEncode(snapshot);
  }

  @override
  Future<void> remove(String key) async {
    data.remove(key);
  }
}
