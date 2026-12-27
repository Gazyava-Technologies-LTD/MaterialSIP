import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/sip_models.dart';
import 'windows_dpapi.dart';

class AppDatabase {
  AppDatabase._(this._db);

  final Database _db;
  static bool _ffiInitialized = false;

  static void _ensureFfi() {
    if (_ffiInitialized) {
      return;
    }
    sqfliteFfiInit();
    _ffiInitialized = true;
  }

  /// Opens the persistent local SQLite database inside the user's AppData folder,
  /// or an isolated database at [customPath] (use `inMemoryDatabasePath` in tests).
  static Future<AppDatabase> open({String? customPath}) async {
    _ensureFfi();
    String dbPath;
    if (customPath != null) {
      dbPath = customPath;
    } else {
      final appDir = await getApplicationSupportDirectory();
      await Directory(appDir.path).create(recursive: true);
      if (Platform.isLinux || Platform.isMacOS) {
        try {
          Process.runSync('chmod', ['700', appDir.path]);
        } catch (_) {
          // Best-effort permission tightening on Unix hosts.
        }
      }
      dbPath = p.join(appDir.path, 'materialsip.db');
    }

    final db = await databaseFactoryFfi.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: _onCreate,
      ),
    );
    if ((Platform.isLinux || Platform.isMacOS) &&
        dbPath != inMemoryDatabasePath &&
        File(dbPath).existsSync()) {
      try {
        Process.runSync('chmod', ['600', dbPath]);
      } catch (_) {
        // Best-effort permission tightening on Unix hosts.
      }
    }
    return AppDatabase._(db);
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE accounts (
        id TEXT PRIMARY KEY,
        label TEXT NOT NULL,
        server TEXT NOT NULL,
        proxy TEXT NOT NULL,
        domain TEXT NOT NULL,
        username TEXT NOT NULL,
        auth_id TEXT NOT NULL,
        password_enc TEXT NOT NULL,
        display_name TEXT NOT NULL,
        transport TEXT NOT NULL,
        srtp TEXT NOT NULL,
        ice INTEGER NOT NULL,
        publish_presence INTEGER NOT NULL,
        allow_rewrite INTEGER NOT NULL,
        disable_session_timer INTEGER NOT NULL,
        dialing_prefix TEXT NOT NULL,
        dial_plan TEXT NOT NULL,
        voicemail_number TEXT NOT NULL,
        register_refresh_sec INTEGER NOT NULL,
        keep_alive_sec INTEGER NOT NULL,
        is_active INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE call_log (
        id TEXT PRIMARY KEY,
        call_id TEXT NOT NULL,
        number TEXT NOT NULL,
        name TEXT NOT NULL,
        direction TEXT NOT NULL,
        timestamp_ms INTEGER NOT NULL,
        duration_sec INTEGER NOT NULL,
        sip_info TEXT NOT NULL,
        account_label TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_call_log_timestamp ON call_log(timestamp_ms DESC)',
    );

    await db.execute('''
      CREATE TABLE contacts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        number TEXT NOT NULL,
        notes TEXT NOT NULL,
        is_favorite INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<void> close() => _db.close();

  // --- Accounts ---

  Future<List<SipAccount>> loadAccounts() async {
    final rows = await _db.query('accounts', orderBy: 'is_active DESC, label ASC');
    return rows.map(_accountFromRow).toList();
  }

  Future<void> upsertAccount(SipAccount account) async {
    await _db.transaction((txn) async {
      if (account.isActive) {
        await txn.update('accounts', {'is_active': 0});
      }
      await txn.insert(
        'accounts',
        _accountToRow(account),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<void> setActiveAccount(String? accountId) async {
    await _db.transaction((txn) async {
      await txn.update('accounts', {'is_active': 0});
      if (accountId != null) {
        await txn.update(
          'accounts',
          {'is_active': 1},
          where: 'id = ?',
          whereArgs: [accountId],
        );
      }
    });
  }

  Future<void> deleteAccount(String id) async {
    await _db.delete('accounts', where: 'id = ?', whereArgs: [id]);
  }

  Map<String, Object?> _accountToRow(SipAccount a) => {
    'id': a.id,
    'label': a.label,
    'server': a.server,
    'proxy': a.proxy,
    'domain': a.domain,
    'username': a.username,
    'auth_id': a.authId,
    'password_enc': WindowsDpapiCipher.protect(a.password),
    'display_name': a.displayName,
    'transport': a.transport.name,
    'srtp': a.srtp.name,
    'ice': a.ice ? 1 : 0,
    'publish_presence': a.publishPresence ? 1 : 0,
    'allow_rewrite': a.allowRewrite ? 1 : 0,
    'disable_session_timer': a.disableSessionTimer ? 1 : 0,
    'dialing_prefix': a.dialingPrefix,
    'dial_plan': a.dialPlan,
    'voicemail_number': a.voicemailNumber,
    'register_refresh_sec': a.registerRefreshSec,
    'keep_alive_sec': a.keepAliveSec,
    'is_active': a.isActive ? 1 : 0,
  };

  SipAccount _accountFromRow(Map<String, Object?> row) => SipAccount(
    id: row['id'] as String,
    label: row['label'] as String,
    server: row['server'] as String,
    proxy: row['proxy'] as String,
    domain: row['domain'] as String,
    username: row['username'] as String,
    authId: row['auth_id'] as String,
    password: WindowsDpapiCipher.unprotect(row['password_enc'] as String),
    displayName: row['display_name'] as String,
    transport: SipTransport.values.firstWhere(
      (e) => e.name == row['transport'],
      orElse: () => SipTransport.udp,
    ),
    srtp: SrtpMode.values.firstWhere(
      (e) => e.name == row['srtp'],
      orElse: () => SrtpMode.disabled,
    ),
    ice: (row['ice'] as int) != 0,
    publishPresence: (row['publish_presence'] as int) != 0,
    allowRewrite: (row['allow_rewrite'] as int) != 0,
    disableSessionTimer: (row['disable_session_timer'] as int) != 0,
    dialingPrefix: row['dialing_prefix'] as String,
    dialPlan: row['dial_plan'] as String,
    voicemailNumber: row['voicemail_number'] as String,
    registerRefreshSec: row['register_refresh_sec'] as int,
    keepAliveSec: row['keep_alive_sec'] as int,
    isActive: (row['is_active'] as int) != 0,
  );

  // --- Call log ---

  Future<List<CallLogEntry>> loadCallLogs({int limit = 250}) async {
    final rows = await _db.query(
      'call_log',
      orderBy: 'timestamp_ms DESC',
      limit: limit,
    );
    return rows.map(_callLogFromRow).toList();
  }

  Future<void> insertCallLog(CallLogEntry entry) async {
    await _db.insert(
      'call_log',
      {
        'id': entry.id,
        'call_id': entry.callId,
        'number': entry.number,
        'name': entry.name,
        'direction': entry.direction.name,
        'timestamp_ms': entry.timestamp.millisecondsSinceEpoch,
        'duration_sec': entry.durationSeconds,
        'sip_info': entry.sipInfo,
        'account_label': entry.accountLabel,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteCallLog(String id) async {
    await _db.delete('call_log', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearCallLogs() async {
    await _db.delete('call_log');
  }

  CallLogEntry _callLogFromRow(Map<String, Object?> row) => CallLogEntry(
    id: row['id'] as String,
    callId: row['call_id'] as String,
    number: row['number'] as String,
    name: row['name'] as String,
    direction: CallDirection.values.firstWhere(
      (e) => e.name == row['direction'],
      orElse: () => CallDirection.outgoing,
    ),
    timestamp: DateTime.fromMillisecondsSinceEpoch(row['timestamp_ms'] as int),
    durationSeconds: row['duration_sec'] as int,
    sipInfo: row['sip_info'] as String,
    accountLabel: row['account_label'] as String,
  );

  // --- Contacts ---

  Future<List<Contact>> loadContacts() async {
    final rows = await _db.query(
      'contacts',
      orderBy: 'is_favorite DESC, name COLLATE NOCASE ASC',
    );
    return rows.map(_contactFromRow).toList();
  }

  Future<void> upsertContact(Contact contact) async {
    await _db.insert(
      'contacts',
      {
        'id': contact.id,
        'name': contact.name,
        'number': contact.number,
        'notes': contact.notes,
        'is_favorite': contact.isFavorite ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteContact(String id) async {
    await _db.delete('contacts', where: 'id = ?', whereArgs: [id]);
  }

  Contact _contactFromRow(Map<String, Object?> row) => Contact(
    id: row['id'] as String,
    name: row['name'] as String,
    number: row['number'] as String,
    notes: row['notes'] as String,
    isFavorite: (row['is_favorite'] as int) != 0,
  );

  // --- Settings ---

  Future<AppSettings> loadSettings() async {
    final rows = await _db.query(
      'settings',
      where: 'key = ?',
      whereArgs: ['app_settings'],
    );
    if (rows.isEmpty) {
      return const AppSettings();
    }
    try {
      final decoded =
          jsonDecode(rows.first['value'] as String) as Map<String, Object?>;
      return AppSettings.fromJson(decoded);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _db.insert(
      'settings',
      {
        'key': 'app_settings',
        'value': jsonEncode(settings.toJson()),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
