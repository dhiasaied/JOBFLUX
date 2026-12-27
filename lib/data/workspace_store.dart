import 'package:shared_preferences/shared_preferences.dart';

/// Where the workspace is kept. Swap this to sync with a server.
abstract interface class WorkspaceStore {
  String? read();
  Future<void> write(String json);
  Future<void> keepBroken(String json);
}

class PrefsStore implements WorkspaceStore {
  PrefsStore(this._prefs);
  final SharedPreferences _prefs;
  static const key = 'jobflux.workspace';

  @override
  String? read() => _prefs.getString(key);
  @override
  Future<void> write(String json) => _prefs.setString(key, json);
  @override
  Future<void> keepBroken(String json) => _prefs.setString('$key.broken', json);
}
