import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

class SettingsService extends ChangeNotifier {
  SettingsService({Box<dynamic>? box}) : _box = box;
  final Box<dynamic>? _box;
  int _weekStartDay = DateTime.monday;
  bool _monthView = false;
  static const notificationsEnabledKey = 'notificationsEnabled';
  bool _notificationsEnabled = true;

  bool get notificationsEnabled {
    final value = _box?.get(
      notificationsEnabledKey,
      defaultValue: _notificationsEnabled,
    );
    return value is bool ? value : _notificationsEnabled;
  }

  Future<void> setNotificationsEnabled(bool value) async {
    await _box?.put(notificationsEnabledKey, value);
    _notificationsEnabled = value;
    notifyListeners();
  }

  int get weekStartDay {
    final value = _box?.get('weekStartDay', defaultValue: _weekStartDay);
    return value is int &&
            [
              DateTime.saturday,
              DateTime.sunday,
              DateTime.monday,
            ].contains(value)
        ? value
        : _weekStartDay;
  }

  bool get calendarMonthView {
    final value = _box?.get('calendarMonthView', defaultValue: _monthView);
    return value is bool ? value : _monthView;
  }

  Future<void> setWeekStartDay(int value) async {
    if (![
      DateTime.saturday,
      DateTime.sunday,
      DateTime.monday,
    ].contains(value)) {
      throw ArgumentError.value(value);
    }
    await _box?.put('weekStartDay', value);
    _weekStartDay = value;
    notifyListeners();
  }

  Future<void> setCalendarMonthView(bool value) async {
    await _box?.put('calendarMonthView', value);
    _monthView = value;
    notifyListeners();
  }
}

class SettingsHolder {
  SettingsHolder(this.settings);
  final SettingsService settings;
  void dispose() => settings.dispose();
}
