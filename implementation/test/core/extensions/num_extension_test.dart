import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/extensions/num.dart';

void main() {
  group('DoubleToSpaceExtension.validate', () {
    test('returns the value itself when not null', () {
      expect(5.validate(), 5);
      expect(0.validate(value: 10), 0);
    });

    test('returns the fallback when null', () {
      const num? value = null;
      expect(value.validate(), 0);
      expect(value.validate(value: 42), 42);
    });
  });

  group('DoubleToSpaceExtension sized boxes', () {
    test('rectSizedBox uses the value for both dimensions', () {
      final box = 12.rectSizedBox as SizedBox;

      expect(box.height, 12.0);
      expect(box.width, 12.0);
    });

    test('sizedBoxHeight and sizedBoxWidth set a single dimension', () {
      final height = 8.5.sizedBoxHeight as SizedBox;
      final width = 8.5.sizedBoxWidth as SizedBox;

      expect(height.height, 8.5);
      expect(height.width, isNull);
      expect(width.width, 8.5);
      expect(width.height, isNull);
    });

    test('sliver variants wrap the box in a SliverToBoxAdapter', () {
      final sliverHeight = 4.sliverSizedBoxHeight as SliverToBoxAdapter;
      final sliverWidth = 4.sliverSizedBoxWidth as SliverToBoxAdapter;

      expect((sliverHeight.child! as SizedBox).height, 4.0);
      expect((sliverWidth.child! as SizedBox).width, 4.0);
    });
  });

  test('asColorAlpha scales an opacity fraction to a 0-255 alpha', () {
    expect(0.asColorAlpha, 0);
    expect(0.5.asColorAlpha, 127);
    expect(1.asColorAlpha, 255);
  });
}
