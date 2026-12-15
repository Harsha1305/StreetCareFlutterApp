import 'package:firebase_remote_config/firebase_remote_config.dart';

/// Same Remote Config keys as FeatureFlag.kt in the Kotlin app.
abstract interface class FeatureFlagRepository {
  bool get clearFormOnWorkflowExit;
  bool get showILDraftResumeDialog;
  Future<void> refresh();
}

/// Thin wrapper over the Remote Config SDK.
class RemoteConfigDS {
  RemoteConfigDS(this._rc);
  final FirebaseRemoteConfig _rc;

  Future<void> init(Map<String, Object> defaults) async {
    await _rc.setDefaults(defaults);
    await _rc.setConfigSettings(RemoteConfigSettings(
      fetchTimeout: const Duration(seconds: 10),
      minimumFetchInterval: const Duration(hours: 1),
    ));
    await _rc.fetchAndActivate();
  }

  bool? getBool(String key) {
    final v = _rc.getValue(key);
    return v.source == ValueSource.valueStatic ? null : v.asBool();
  }
}

class FeatureFlagRepositoryImpl implements FeatureFlagRepository {
  FeatureFlagRepositoryImpl(this._ds);
  final RemoteConfigDS _ds;

  static const _clearForm = 'clearFormOnWorkflowExit';
  static const _resumeDialog = 'showILDraftResumeDialog';

  bool _read(String key, bool fallback) {
    try {
      return _ds.getBool(key) ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  @override
  bool get clearFormOnWorkflowExit => _read(_clearForm, false);

  @override
  bool get showILDraftResumeDialog => _read(_resumeDialog, true);

  @override
  Future<void> refresh() async {
    try {
      await _ds.init(const {_clearForm: false, _resumeDialog: true});
    } catch (_) {
      // Offline: defaults apply.
    }
  }
}
