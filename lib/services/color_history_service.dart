import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ColorHistoryService {
  static const String _storageKey = 'saved_colors';

  static Future<List<Color>> getSavedColors() async {
    final preferences = await SharedPreferences.getInstance();

    final values =
        preferences.getStringList(_storageKey) ?? [];

    final colors = <Color>[];
    final seen = <int>{};

    for (final value in values) {
      final color = _colorFromHex(value);

      if (color != null &&
          seen.add(color.toARGB32())) {
        colors.add(color);
      }
    }

    return colors;
  }

  static Future<void> saveColor(Color color) async {
    await saveColors([color]);
  }

  static Future<int> saveColors(
    Iterable<Color> colors,
  ) async {
    final preferences =
        await SharedPreferences.getInstance();

    final stored =
        preferences.getStringList(_storageKey) ?? [];

    final known = stored
        .map((value) => value.toUpperCase())
        .toSet();
    var added = 0;

    for (final color in colors) {
      final normalizedHex = _colorToHex(color);

      if (known.add(normalizedHex)) {
        stored.add(normalizedHex);
        added++;
      }
    }

    if (added > 0) {
      await preferences.setStringList(
        _storageKey,
        stored,
      );
    }

    return added;
  }

  static Future<void> removeColor(Color color) async {
    final preferences =
        await SharedPreferences.getInstance();

    final colors =
        preferences.getStringList(_storageKey) ?? [];

    final normalizedHex = _colorToHex(color);

    colors.removeWhere(
      (value) =>
          value.toUpperCase() == normalizedHex,
    );

    await preferences.setStringList(
      _storageKey,
      colors,
    );
  }

  static Future<void> clearColors() async {
    final preferences =
        await SharedPreferences.getInstance();

    await preferences.remove(_storageKey);
  }

  static bool containsColor(
    List<Color> colors,
    Color color,
  ) {
    final targetRgb =
        color.toARGB32() & 0x00FFFFFF;

    return colors.any(
      (savedColor) =>
          (savedColor.toARGB32() &
              0x00FFFFFF) ==
          targetRgb,
    );
  }

  static String _colorToHex(Color color) {
    final hex = color
        .toARGB32()
        .toRadixString(16)
        .padLeft(8, '0')
        .substring(2)
        .toUpperCase();

    return '#$hex';
  }

  static Color? _colorFromHex(String hex) {
    try {
      final normalized =
          hex.replaceFirst('#', '');

      if (normalized.length != 6) {
        return null;
      }

      final value =
          int.parse('FF$normalized', radix: 16);

      return Color(value);
    } catch (_) {
      return null;
    }
  }
}
