import 'package:shared_preferences/shared_preferences.dart';

/// Persists player high score, Cat Book unlocks, settings, and No-Ads entitlement.
class StorageService {
  StorageService(this._prefs);

  static const _keyBestScore = 'mochi_best_score';
  static const _keyUnlockedTiers = 'mochi_unlocked_tiers';
  static const _keyNoAds = 'mochi_no_ads';
  static const _keySfxEnabled = 'mochi_sfx_enabled';
  static const _keyBgmEnabled = 'mochi_bgm_enabled';
  static const _keyGamesPlayed = 'mochi_games_played';

  final SharedPreferences _prefs;

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  int get bestScore => _prefs.getInt(_keyBestScore) ?? 0;
  Future<void> setBestScore(int value) => _prefs.setInt(_keyBestScore, value);

  Set<int> get unlockedTiers {
    final raw = _prefs.getStringList(_keyUnlockedTiers);
    if (raw == null || raw.isEmpty) return {1};
    return raw.map((e) => int.tryParse(e)).whereType<int>().toSet();
  }

  Future<void> setUnlockedTiers(Set<int> tiers) {
    final sorted = tiers.toList()..sort();
    return _prefs.setStringList(
      _keyUnlockedTiers,
      sorted.map((e) => e.toString()).toList(),
    );
  }

  bool get noAds => _prefs.getBool(_keyNoAds) ?? false;
  Future<void> setNoAds(bool value) => _prefs.setBool(_keyNoAds, value);

  bool get sfxEnabled => _prefs.getBool(_keySfxEnabled) ?? true;
  Future<void> setSfxEnabled(bool value) => _prefs.setBool(_keySfxEnabled, value);

  bool get bgmEnabled => _prefs.getBool(_keyBgmEnabled) ?? true;
  Future<void> setBgmEnabled(bool value) => _prefs.setBool(_keyBgmEnabled, value);

  int get gamesPlayed => _prefs.getInt(_keyGamesPlayed) ?? 0;
  Future<void> setGamesPlayed(int value) => _prefs.setInt(_keyGamesPlayed, value);

  Future<void> resetProgress() async {
    await _prefs.remove(_keyBestScore);
    await _prefs.setStringList(_keyUnlockedTiers, const ['1']);
  }
}
