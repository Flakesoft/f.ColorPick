import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image/image.dart' as img;

class PaletteService {
  static Future<List<Color>> extractPalette(
    Uint8List imageBytes, {
    int colorCount = 8,
  }) async {
    if (colorCount < 1) {
      return const [];
    }

    final values = await Isolate.run(
      () => _extractArgbValues(
        imageBytes,
        colorCount,
      ),
    );

    return values
        .map((value) => Color(value))
        .toList(growable: false);
  }

  static List<int> _extractArgbValues(
    Uint8List bytes,
    int colorCount,
  ) {
    final image = img.decodeImage(bytes);

    if (image == null ||
        image.width == 0 ||
        image.height == 0) {
      return const [];
    }

    final totalPixels =
        image.width * image.height;
    const maximumSamples = 12000;
    var sampleStep = math
        .sqrt(totalPixels / maximumSamples)
        .ceil();

    if (sampleStep < 1) {
      sampleStep = 1;
    } else if (sampleStep > totalPixels) {
      sampleStep = totalPixels;
    }

    final points = <_ColorPoint>[];

    for (var y = 0; y < image.height; y += sampleStep) {
      for (var x = 0; x < image.width; x += sampleStep) {
        final pixel = image.getPixel(x, y);
        final alpha = pixel.a.toInt();

        if (alpha < 16) {
          continue;
        }

        points.add(
          _ColorPoint(
            pixel.r.toInt(),
            pixel.g.toInt(),
            pixel.b.toInt(),
          ),
        );
      }
    }

    if (points.isEmpty) {
      return const [];
    }

    final boxes = <_ColorBox>[
      _ColorBox(points),
    ];

    while (boxes.length < colorCount) {
      boxes.sort(
        (a, b) => b.priority.compareTo(a.priority),
      );

      final box = boxes.first;
      final split = box.split();

      if (split == null) {
        break;
      }

      boxes
        ..removeAt(0)
        ..addAll(split);
    }

    boxes.sort(
      (a, b) =>
          b.points.length.compareTo(a.points.length),
    );

    final result = <int>[];
    final seen = <int>{};

    for (final box in boxes) {
      final argb = box.averageArgb();

      if (seen.add(argb)) {
        result.add(argb);
      }
    }

    return result;
  }
}

class _ColorPoint {
  final int red;
  final int green;
  final int blue;

  const _ColorPoint(
    this.red,
    this.green,
    this.blue,
  );
}

class _ColorBox {
  final List<_ColorPoint> points;

  _ColorBox(this.points);

  int get _rangeRed => _maximum((point) => point.red) -
      _minimum((point) => point.red);

  int get _rangeGreen => _maximum((point) => point.green) -
      _minimum((point) => point.green);

  int get _rangeBlue => _maximum((point) => point.blue) -
      _minimum((point) => point.blue);

  int get _maxRange {
    var value = _rangeRed;
    final green = _rangeGreen;
    final blue = _rangeBlue;

    if (green > value) {
      value = green;
    }

    if (blue > value) {
      value = blue;
    }

    return value;
  }

  int get priority => points.length * (1 + _maxRange);

  bool get _canSplit =>
      points.length > 1 && _maxRange > 0;

  int _minimum(
    int Function(_ColorPoint) channel,
  ) {
    var value = channel(points.first);

    for (var index = 1; index < points.length; index++) {
      final current = channel(points[index]);

      if (current < value) {
        value = current;
      }
    }

    return value;
  }

  int _maximum(
    int Function(_ColorPoint) channel,
  ) {
    var value = channel(points.first);

    for (var index = 1; index < points.length; index++) {
      final current = channel(points[index]);

      if (current > value) {
        value = current;
      }
    }

    return value;
  }

  List<_ColorBox>? split() {
    if (!_canSplit) {
      return null;
    }

    final rangeRed = _rangeRed;
    final rangeGreen = _rangeGreen;
    final rangeBlue = _rangeBlue;

    late final int Function(_ColorPoint) channel;

    if (rangeRed >= rangeGreen &&
        rangeRed >= rangeBlue) {
      channel = (point) => point.red;
    } else if (rangeGreen >= rangeBlue) {
      channel = (point) => point.green;
    } else {
      channel = (point) => point.blue;
    }

    final sorted = List<_ColorPoint>.of(points)
      ..sort(
        (a, b) => channel(a).compareTo(channel(b)),
      );

    final middle = sorted.length ~/ 2;

    if (middle == 0) {
      return null;
    }

    return [
      _ColorBox(sorted.sublist(0, middle)),
      _ColorBox(sorted.sublist(middle)),
    ];
  }

  int averageArgb() {
    var red = 0;
    var green = 0;
    var blue = 0;

    for (final point in points) {
      red += point.red;
      green += point.green;
      blue += point.blue;
    }

    final count = points.length;

    return (0xFF << 24) |
        ((red ~/ count) << 16) |
        ((green ~/ count) << 8) |
        (blue ~/ count);
  }
}
