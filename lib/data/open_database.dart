import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:kibuo/data/backup_file.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/data/first_steps_store.dart';
import 'package:kibuo/data/key_vault.dart';
import 'package:kibuo/data/recovery_store.dart';
import 'package:kibuo/domain/lock/recovery_code.dart';
import 'package:kibuo/domain/sync/hybrid_clock.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:uuid/uuid.dart';

/// How opening the database went.
sealed class OpenResult {}

final class Opened extends OpenResult {
  Opened(this.database);

  final KibuoDatabase database;
}

/// The file exists but cannot be read: its key is gone from the phone, does
/// not match, or the data came from another phone. The file stays where it
/// is until the user decides.
final class Unreadable extends OpenResult {
  Unreadable._(
    this._folder,
    this._vault,
    this._inBackground,
    this._rounds, {
    required this.canRecover,
  });

  final Directory _folder;
  final KeyVault _vault;
  final bool _inBackground;
  final int? _rounds;

  /// A recovery code was created for this data, so it can be reopened.
  final bool canRecover;

  /// Reopens the data with the recovery code; null when the code is wrong.
  Future<OpenResult?> recover(String code) async {
    final key = await RecoveryStore(
      _folder,
      iterations: _rounds ?? 300000,
    ).unlock(code);
    if (key == null) return null;
    await _vault.write(KeyVault.databaseKey, key);
    return openKibuoDatabase(
      folder: _folder,
      vault: _vault,
      inBackground: _inBackground,
      recoveryRounds: _rounds,
    );
  }

  /// Sets the unreadable file (and its locked key) aside, without deleting
  /// it, and starts with an empty database and a new key.
  Future<OpenResult> startOver() async {
    await _setAside();
    return openKibuoDatabase(
      folder: _folder,
      vault: _vault,
      inBackground: _inBackground,
      recoveryRounds: _rounds,
    );
  }

  /// « J'ai une sauvegarde » on unreadable data (PRODUCT: Restauration):
  /// the unreadable file is set aside, never erased, and the backup takes
  /// its place under a new key. A backup too new is refused first.
  Future<OpenResult> restore(BackupContents contents) async {
    if (backupTooNew(contents)) throw BackupTooNew();
    await _setAside();
    return replaceWithBackup(
      folder: _folder,
      contents: contents,
      vault: _vault,
      inBackground: _inBackground,
    );
  }

  /// The unreadable file and its locked key, renamed aside; a new key.
  Future<void> _setAside() async {
    final stamp = DateTime.now().toUtc().toIso8601String().replaceAll(':', '-');
    await File(p.join(_folder.path, _fileName))
        .rename(p.join(_folder.path, 'kibuo-unreadable-$stamp.db'));
    final keyFile = File(p.join(_folder.path, RecoveryStore.fileName));
    if (keyFile.existsSync()) {
      await keyFile.rename(
        p.join(_folder.path, 'kibuo-unreadable-$stamp-key.json'),
      );
    }
    await _vault.write(KeyVault.databaseKey, _newKey());
  }
}

const _fileName = 'kibuo.db';

/// The backup comes from a newer kibuo: its tables cannot be read here.
class BackupTooNew implements Exception {}

/// Whether an opened backup comes from a newer kibuo, before anything is
/// closed or replaced.
bool backupTooNew(BackupContents contents) {
  final raw = sqlite.sqlite3.open(
    contents.database.path,
    mode: sqlite.OpenMode.readOnly,
  );
  try {
    final version = raw.select('PRAGMA user_version').single['user_version'];
    return version is! int || version > KibuoDatabase.currentSchema;
  } finally {
    raw.close();
  }
}

/// Replaces the data in [folder] by an opened backup (ADR 0006): its
/// database, encrypted here with this phone's key, and its attachments;
/// then opens it, an older one updated by the usual migrations. The
/// current database must be closed first. Nothing is touched when the
/// backup comes from a newer kibuo.
Future<OpenResult> replaceWithBackup({
  required Directory folder,
  required BackupContents contents,
  KeyVault vault = const SecureKeyVault(),
  bool inBackground = true,
}) async {
  final incoming = File(p.join(folder.path, 'kibuo-restoring.db'));
  if (incoming.existsSync()) incoming.deleteSync();
  await contents.database.copy(incoming.path);
  var key = await vault.read(KeyVault.databaseKey);
  if (key == null) {
    key = _newKey();
    await vault.write(KeyVault.databaseKey, key);
  }
  final raw = sqlite.sqlite3.open(incoming.path);
  try {
    final version = raw.select('PRAGMA user_version').single['user_version'];
    if (version is! int || version > KibuoDatabase.currentSchema) {
      throw BackupTooNew();
    }
    // Encrypted in place with the phone's key, like its own file.
    raw.execute("PRAGMA hexrekey = '$key'");
  } on Object {
    raw.close();
    incoming.deleteSync();
    rethrow;
  }
  raw.close();
  for (final suffix in ['', '-wal', '-shm', '-journal']) {
    final old = File(p.join(folder.path, '$_fileName$suffix'));
    if (old.existsSync()) old.deleteSync();
  }
  await incoming.rename(p.join(folder.path, _fileName));
  final attachments = Directory(p.join(folder.path, 'attachments'));
  if (attachments.existsSync()) attachments.deleteSync(recursive: true);
  attachments.createSync();
  for (final file in contents.attachments.listSync().whereType<File>()) {
    await file.copy(p.join(attachments.path, p.basename(file.path)));
  }
  final opened = await openKibuoDatabase(
    folder: folder,
    vault: vault,
    inBackground: inBackground,
  );
  // An app restored is one already in use: no « Pour bien démarrer »
  // (PRODUCT, 2 December 2026), even if the backup had it.
  if (opened is Opened) await FirstStepsStore(opened.database).end();
  return opened;
}

/// Deletes the database and every file set aside, and forgets all keys, then
/// opens an empty database: « Effacer et repartir de zéro ».
Future<OpenResult> eraseAndStartOver({
  required Directory folder,
  KeyVault vault = const SecureKeyVault(),
  bool inBackground = true,
}) async {
  for (final entry in folder.listSync()) {
    if (entry is File && p.basename(entry.path).startsWith('kibuo')) {
      entry.deleteSync();
    }
  }
  // The attachments' key was in the erased database (ADR 0011).
  final attachments = Directory(p.join(folder.path, 'attachments'));
  if (attachments.existsSync()) attachments.deleteSync(recursive: true);
  await vault.deleteAll();
  return openKibuoDatabase(
    folder: folder,
    vault: vault,
    inBackground: inBackground,
  );
}

/// Opens the encrypted database in [folder], creating it and its key on the
/// first start (ADR 0005, ADR 0010).
Future<OpenResult> openKibuoDatabase({
  required Directory folder,
  KeyVault vault = const SecureKeyVault(),
  bool inBackground = true,
  int? recoveryRounds,
}) async {
  Future<OpenResult> unreadable() async => Unreadable._(
    folder,
    vault,
    inBackground,
    recoveryRounds,
    canRecover: await RecoveryStore(folder).exists(),
  );

  final file = File(p.join(folder.path, _fileName));
  final existed = file.existsSync();

  var key = await vault.read(KeyVault.databaseKey);
  if (key == null) {
    if (existed) return unreadable();
    key = _newKey();
    await vault.write(KeyVault.databaseKey, key);
  }

  var deviceId = await vault.read(KeyVault.deviceId);
  if (deviceId == null) {
    deviceId = const Uuid().v7();
    await vault.write(KeyVault.deviceId, deviceId);
  }

  final database = KibuoDatabase(
    _executor(file, key, inBackground: inBackground),
    deviceId: deviceId,
  );
  try {
    await _registerDevice(database);
  } on Object {
    await database.close();
    if (existed) return unreadable();
    rethrow;
  }
  return Opened(database);
}

QueryExecutor _executor(File file, String key, {required bool inBackground}) {
  void unlock(sqlite.Database raw) {
    // The key is raw random bytes, so no slow password derivation is needed.
    raw.execute("PRAGMA hexkey = '$key'");
    // Fails here, with « not a database », when the key does not match.
    raw.select('SELECT count(*) FROM sqlite_master');
  }

  return inBackground
      ? NativeDatabase.createInBackground(file, setup: unlock)
      : NativeDatabase(file, setup: unlock);
}

/// Records this device on first use. A copy of the data moved to a new
/// phone gets a second device, never a shared one.
Future<void> _registerDevice(KibuoDatabase db) async {
  final known = await (db.select(
    db.devices,
  )..where((d) => d.id.equals(db.deviceId))).getSingleOrNull();
  if (known != null) return;
  final clock = HybridClock(last: await db.lastVersion());
  await db
      .into(db.devices)
      .insert(
        DevicesCompanion.insert(
          id: db.deviceId,
          version: clock.next(),
          deviceId: db.deviceId,
        ),
      );
}

/// Creates a new recovery code for the data in [folder] and returns it, to
/// be shown once: Kibuo keeps only the key it locks. Any older code stops
/// working.
Future<String> createRecoveryCode({
  required Directory folder,
  KeyVault vault = const SecureKeyVault(),
  int? rounds,
}) async {
  final key = await vault.read(KeyVault.databaseKey);
  if (key == null) throw StateError('No database key on this phone.');
  final code = newRecoveryCode(Random.secure());
  await RecoveryStore(folder, iterations: rounds ?? 300000).create(code, key);
  return code;
}

String _newKey() {
  final random = Random.secure();
  return List.generate(
    32,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}
