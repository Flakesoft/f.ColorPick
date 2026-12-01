import 'package:material_ui/material_ui.dart';

enum ColorFormat {
  hex,
  rgb,
  hsv,
  hsl;

  String get label {
    switch (this) {
      case ColorFormat.hex:
        return 'HEX';
      case ColorFormat.rgb:
        return 'RGB';
      case ColorFormat.hsv:
        return 'HSV';
      case ColorFormat.hsl:
        return 'HSL';
    }
  }

  String format(Color color) {
    switch (this) {
      case ColorFormat.hex:
        return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
      case ColorFormat.rgb:
        final red = (color.r * 255).round();
        final green = (color.g * 255).round();
        final blue = (color.b * 255).round();

        return 'RGB($red, $green, $blue)';
      case ColorFormat.hsv:
        final hsv = HSVColor.fromColor(color);

        return 'HSV(${hsv.hue.round()}°, ${(hsv.saturation * 100).round()}%, ${(hsv.value * 100).round()}%)';
      case ColorFormat.hsl:
        final hsl = HSLColor.fromColor(color);

        return 'HSL(${hsl.hue.round()}°, ${(hsl.saturation * 100).round()}%, ${(hsl.lightness * 100).round()}%)';
    }
  }
}

ColorFormat colorFormatFromName(String? name) {
  for (final format in ColorFormat.values) {
    if (format.name == name) {
      return format;
    }
  }

  return ColorFormat.hex;
}
