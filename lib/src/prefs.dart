import 'package:shared_preferences/shared_preferences.dart';

/// A typed preference write. Every device-only setting used to repeat the same
/// try/instance/catch block; a missing store still leaves the in-memory choice.
class BoolPref {
  const BoolPref(this.key);
  final String key;

  Future<void> write(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, value);
    } on Object {
      // keep the in-memory choice for this run
    }
  }
}

class StringPref {
  const StringPref(this.key);
  final String key;

  Future<void> write(String value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, value);
    } on Object {
      // keep the in-memory choice for this run
    }
  }
}

class DoublePref {
  const DoublePref(this.key);
  final String key;

  Future<void> write(double value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(key, value);
    } on Object {
      // keep the in-memory choice for this run
    }
  }
}

class IntPref {
  const IntPref(this.key);
  final String key;

  Future<void> write(int value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(key, value);
    } on Object {
      // keep the in-memory choice for this run
    }
  }
}
