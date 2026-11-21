import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService extends GetxService {
  late SharedPreferences _sharedPreferences;

  /// Told about every change (CloudSettingsService keeps some settings with the account).
  static void Function(String key)? onChanged;

  Future<bool> _done(String key, Future<bool> f) async {
    final ok = await f;
    onChanged?.call(key);
    return ok;
  }

  Future<StorageService> init() async {
    _sharedPreferences = await SharedPreferences.getInstance();
    return this;
  }

  // String methods
  Future<bool> setString(String key, String value) async {
    return _done(key, _sharedPreferences.setString(key, value));
  }

  String? getString(String key) {
    return _sharedPreferences.getString(key);
  }

  // int methods
  Future<bool> setInt(String key, int value) async {
    return _done(key, _sharedPreferences.setInt(key, value));
  }

  int? getInt(String key) {
    return _sharedPreferences.getInt(key);
  }

  // bool methods
  Future<bool> setBool(String key, bool value) async {
    return _done(key, _sharedPreferences.setBool(key, value));
  }

  bool? getBool(String key) {
    return _sharedPreferences.getBool(key);
  }

  // double methods
  Future<bool> setDouble(String key, double value) async {
    return _done(key, _sharedPreferences.setDouble(key, value));
  }

  double? getDouble(String key) {
    return _sharedPreferences.getDouble(key);
  }

  // List methods
  Future<bool> setStringList(String key, List<String> value) async {
    return _done(key, _sharedPreferences.setStringList(key, value));
  }

  List<String>? getStringList(String key) {
    return _sharedPreferences.getStringList(key);
  }

  // Remove and clear
  Future<bool> remove(String key) async {
    return _done(key, _sharedPreferences.remove(key));
  }

  Future<bool> clear() async {
    return await _sharedPreferences.clear();
  }
}
