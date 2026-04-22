import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../storage/hive_storage.dart';

class ThemeController extends GetxController {
  static const _key = 'themeMode';

  // 0 = system, 1 = light, 2 = dark
  final _mode = 0.obs;

  ThemeMode get themeMode {
    switch (_mode.value) {
      case 1:
        return ThemeMode.light;
      case 2:
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  int get modeIndex => _mode.value;

  @override
  void onInit() {
    super.onInit();
    final saved = HiveStorage.authBox.get(_key, defaultValue: 0) as int;
    _mode.value = saved;
  }

  void setMode(int index) {
    _mode.value = index;
    HiveStorage.authBox.put(_key, index);
    Get.changeThemeMode(themeMode);
  }
}
