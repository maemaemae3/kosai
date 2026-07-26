/// Color effect applied to the displayed image.
///
/// Effects are applied on demand at display time through a color matrix
/// (the widget layer feeds [colorMatrix] to `ColorFilter.matrix`), so the
/// original image files are never modified.
///
/// A matrix is the 4x5 row-major form used by `ColorFilter.matrix`: each row
/// produces one output channel as
/// `out = m0*R + m1*G + m2*B + m3*A + m4`, with channel values in 0-255.
enum ImageEffect {
  /// Displays the image as-is.
  none('なし', null),

  /// Grayscale using the Rec.709 luminance weights.
  monochrome('モノクロ', _monochromeMatrix),

  /// Warm brown tint reminiscent of an aged photograph.
  sepia('セピア', _sepiaMatrix),

  /// Inverts every color channel.
  invert('ネガ', _invertMatrix),

  /// Boosts saturation while keeping neutral grays untouched.
  vivid('鮮やか', _vividMatrix),

  /// Shifts the color balance toward blue.
  cool('寒色', _coolMatrix),

  /// Shifts the color balance toward red.
  warm('暖色', _warmMatrix);

  const ImageEffect(this.label, this._matrix);

  /// Display name on the settings screen.
  final String label;

  final List<double>? _matrix;

  /// The 4x5 color matrix for this effect, or null for [ImageEffect.none].
  List<double>? get colorMatrix => _matrix;

  /// Whether this effect changes the image at all.
  bool get hasFilter => _matrix != null;
}

/// Rec.709 luminance weights, used by the grayscale and saturation matrices.
const double _lumR = 0.2126;
const double _lumG = 0.7152;
const double _lumB = 0.0722;

const List<double> _monochromeMatrix = [
  _lumR, _lumG, _lumB, 0, 0, //
  _lumR, _lumG, _lumB, 0, 0, //
  _lumR, _lumG, _lumB, 0, 0, //
  0, 0, 0, 1, 0, //
];

const List<double> _sepiaMatrix = [
  0.393, 0.769, 0.189, 0, 0, //
  0.349, 0.686, 0.168, 0, 0, //
  0.272, 0.534, 0.131, 0, 0, //
  0, 0, 0, 1, 0, //
];

const List<double> _invertMatrix = [
  -1, 0, 0, 0, 255, //
  0, -1, 0, 0, 255, //
  0, 0, -1, 0, 255, //
  0, 0, 0, 1, 0, //
];

/// Saturation strength of [ImageEffect.vivid]. 1.0 leaves the image unchanged.
const double _vividSaturation = 1.5;

/// Off-diagonal terms of the saturation matrix. Each row keeps the pixel's
/// luminance while pushing its own channel away from that luminance, so grays
/// (where every channel equals the luminance) come out unchanged.
const double _vividR = (1 - _vividSaturation) * _lumR;
const double _vividG = (1 - _vividSaturation) * _lumG;
const double _vividB = (1 - _vividSaturation) * _lumB;

const List<double> _vividMatrix = [
  _vividR + _vividSaturation, _vividG, _vividB, 0, 0, //
  _vividR, _vividG + _vividSaturation, _vividB, 0, 0, //
  _vividR, _vividG, _vividB + _vividSaturation, 0, 0, //
  0, 0, 0, 1, 0, //
];

const List<double> _coolMatrix = [
  0.9, 0, 0, 0, -10, //
  0, 1, 0, 0, 0, //
  0, 0, 1.1, 0, 10, //
  0, 0, 0, 1, 0, //
];

const List<double> _warmMatrix = [
  1.1, 0, 0, 0, 10, //
  0, 1, 0, 0, 0, //
  0, 0, 0.9, 0, -10, //
  0, 0, 0, 1, 0, //
];
