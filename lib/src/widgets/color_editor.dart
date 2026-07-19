import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

import '../models/color_input.dart';

/// Color editor styled like a typical color picker.
///
/// From top to bottom: a saturation/value gradient area, the current color with a hue bar,
/// and R/G/B numeric input boxes. Changes made anywhere sync to the others,
/// and [onColorChanged] fires only when the color is valid.
class ColorEditor extends StatefulWidget {
  const ColorEditor({
    super.key,
    required this.initialColor,
    required this.onColorChanged,
  });

  static const Key redFieldKey = Key('color_editor_red');
  static const Key greenFieldKey = Key('color_editor_green');
  static const Key blueFieldKey = Key('color_editor_blue');

  final Color initialColor;
  final ValueChanged<Color> onColorChanged;

  @override
  State<ColorEditor> createState() => _ColorEditorState();
}

class _ColorEditorState extends State<ColorEditor> {
  // Kept as HSV to preserve the hue (going through RGB loses it near gray)
  late HSVColor _hsv = HSVColor.fromColor(widget.initialColor);

  late final TextEditingController _red;
  late final TextEditingController _green;
  late final TextEditingController _blue;

  @override
  void initState() {
    super.initState();
    final rgb = rgbTextsOf(_hsv.toColor());
    _red = TextEditingController(text: rgb.r);
    _green = TextEditingController(text: rgb.g);
    _blue = TextEditingController(text: rgb.b);
  }

  @override
  void dispose() {
    _red.dispose();
    _green.dispose();
    _blue.dispose();
    super.dispose();
  }

  void _onPickerChanged(HSVColor hsv) {
    setState(() {
      _hsv = hsv;
    });
    final rgb = rgbTextsOf(hsv.toColor());
    _red.text = rgb.r;
    _green.text = rgb.g;
    _blue.text = rgb.b;
    widget.onColorChanged(hsv.toColor());
  }

  void _onFieldEdited() {
    final color = colorFromRgbTexts(_red.text, _green.text, _blue.text);
    if (color == null) {
      return;
    }
    setState(() {
      _hsv = HSVColor.fromColor(color);
    });
    widget.onColorChanged(color);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      child: Column(
        mainAxisSize: .min,
        children: [
          // Gradient area: saturation (horizontal) x value (vertical)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 200,
              width: double.infinity,
              child: ColorPickerArea(
                _hsv,
                _onPickerChanged,
                PaletteType.hsvWithHue,
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Current color swatch and hue bar
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: .circle,
                  color: _hsv.toColor(),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 32,
                  child: ColorPickerSlider(
                    TrackType.hue,
                    _hsv,
                    _onPickerChanged,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // RGB numeric input
          Row(
            children: [
              _channelField(ColorEditor.redFieldKey, 'R', _red),
              const SizedBox(width: 8),
              _channelField(ColorEditor.greenFieldKey, 'G', _green),
              const SizedBox(width: 8),
              _channelField(ColorEditor.blueFieldKey, 'B', _blue),
            ],
          ),
        ],
      ),
    );
  }

  Widget _channelField(
    Key key,
    String label,
    TextEditingController controller,
  ) {
    return Expanded(
      child: Column(
        children: [
          TextField(
            key: key,
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 3,
            textAlign: .center,
            decoration: InputDecoration(
              counterText: '',
              isDense: true,
              filled: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (_) => _onFieldEdited(),
          ),
          const SizedBox(height: 4),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}
