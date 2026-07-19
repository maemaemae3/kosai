import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

import '../models/color_input.dart';

/// Color editor combining a color picker with RGB numeric input.
///
/// Moving the picker updates the R/G/B text box values,
/// Entering numbers in the text boxes changes the picker's color.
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
  late Color _color = widget.initialColor;

  late final TextEditingController _red;
  late final TextEditingController _green;
  late final TextEditingController _blue;

  @override
  void initState() {
    super.initState();
    final rgb = rgbTextsOf(_color);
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

  void _onPickerChanged(Color color) {
    setState(() {
      _color = color;
    });
    final rgb = rgbTextsOf(color);
    _red.text = rgb.r;
    _green.text = rgb.g;
    _blue.text = rgb.b;
    widget.onColorChanged(color);
  }

  void _onFieldEdited() {
    final color = colorFromRgbTexts(_red.text, _green.text, _blue.text);
    if (color == null) {
      return;
    }
    setState(() {
      _color = color;
    });
    widget.onColorChanged(color);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      children: [
        ColorPicker(
          pickerColor: _color,
          onColorChanged: _onPickerChanged,
          enableAlpha: false,
          // The built-in numeric display (with the RGB/HSV/HSL dropdown) is hidden.
          // the values are shown in the editable R/G/B text boxes below.
          labelTypes: const [],
        ),
        const SizedBox(height: 8),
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
    );
  }

  Widget _channelField(
    Key key,
    String label,
    TextEditingController controller,
  ) {
    return Expanded(
      child: TextField(
        key: key,
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        maxLength: 3,
        decoration: InputDecoration(
          labelText: label,
          counterText: '',
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        onChanged: (_) => _onFieldEdited(),
      ),
    );
  }
}
