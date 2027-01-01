import 'dart:ui' as ui show Gradient;

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// رسم الحروف بأشكالها كما هي في الخط على macOS.
///
/// يُسمّن macOS الحروف بدفع حوافها إلى الخارج، ويعرف الخارج من اتجاه رسم
/// الحافة. وفي خط أسماء السور وخطوط ورش أشكال حوافها بالاتجاه المعاكس فتنحف
/// بدل أن تسمُن، وتبدو أجزاء من الكلمة شفافة. ولا تُعدَّل ملفات هذه الخطوط.
extension GlyphShapes on TextStyle {
  /// النمط نفسه بلونه وخطه ومقاسه، ويُرسم على macOS بلا تسمين.
  TextStyle get withFontShapes {
    final color = this.color;
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.macOS ||
        color == null ||
        foreground != null) {
      return this;
    }
    return copyWith(foreground: _paintOf(color));
  }

  /// النص الملوّن بتدرّج يرسمه Impeller من حواف الحروف مباشرة، لا من صورها
  /// التي يُعدّها النظام. والتدرّج هنا من اللون إلى نفسه فلا يُرى.
  ///
  /// تُحفظ الفرشاة لأن [Paint] يُقارن بالهوية، فلو تجددت لعُدّ كل بناء تغييرًا
  /// في شكل النص.
  static Paint _paintOf(Color color) {
    if (_paints.length > 32) _paints.clear();
    return _paints[color] ??= Paint()
      ..shader =
          ui.Gradient.linear(Offset.zero, const Offset(1, 0), [color, color]);
  }

  static final Map<Color, Paint> _paints = {};
}
