import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/theme_controller.dart';
import '../models/app_theme_mode.dart';
import '../models/app_version.dart';
import '../models/custom_color_palette.dart';
import '../models/interval_input.dart';
import '../models/slideshow_settings.dart';
import '../services/settings_repository.dart';
import '../widgets/color_editor.dart';
import '../widgets/curve_preview.dart';

/// Background color candidates selectable on the settings screen.
const List<({String label, int value})> backgroundColorChoices = [
  (
    label: 'システムカラー',
    value: SlideshowSettings.systemBackgroundColorValue,
  ),
  (label: '黒', value: 0xFF000000),
  (label: '白', value: 0xFFFFFFFF),
];

/// Screen for editing the slideshow behavior settings.
///
/// Changes are saved to the [SettingsRepository] immediately.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.repository,
    required this.themeController,
  });

  static const Key randomSwitchKey = Key('settings_random_switch');
  static const Key customIntervalChipKey = Key('settings_custom_interval_chip');
  static const Key customIntervalFieldKey =
      Key('settings_custom_interval_field');
  static const Key customIntervalApplyKey =
      Key('settings_custom_interval_apply');
  static const Key randomRangeTileKey = Key('settings_random_range_tile');
  static const Key randomMinFieldKey = Key('settings_random_min_field');
  static const Key randomMaxFieldKey = Key('settings_random_max_field');
  static const Key randomRangeApplyKey = Key('settings_random_range_apply');
  static const Key intervalDisabledMessageKey =
      Key('settings_interval_disabled_message');
  static const Key fullscreenSwitchKey = Key('settings_fullscreen_switch');
  static const Key transitionDropdownKey = Key('settings_transition_dropdown');
  static const Key shuffleSwitchKey = Key('settings_shuffle_switch');
  static const Key loopSwitchKey = Key('settings_loop_switch');
  static const Key addColorButtonKey = Key('settings_add_color_button');
  static const Key colorPickerApplyKey = Key('settings_color_picker_apply');
  static const Key themeModeSelectorKey = Key('settings_theme_mode_selector');
  static const Key cacheSizeSliderKey = Key('settings_cache_size_slider');
  static const Key transitionMillisSliderKey =
      Key('settings_transition_millis_slider');
  static const Key easingDropdownKey = Key('settings_easing_dropdown');
  static const Key versionTextKey = Key('settings_version_text');

  final SettingsRepository repository;
  final ThemeController themeController;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  SlideshowSettings? _settings;
  CustomColorPalette _customColors = CustomColorPalette();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final settings = await widget.repository.load();
    final customColors = await widget.repository.loadCustomColors();
    if (!mounted) {
      return;
    }
    setState(() {
      _settings = settings;
      _customColors = customColors;
    });
  }

  Future<void> _update(SlideshowSettings settings) async {
    setState(() {
      _settings = settings;
    });
    await widget.repository.save(settings);
  }

  @override
  Widget build(BuildContext context) {
    final settings = _settings;
    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: settings == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                _buildIntervalSection(settings),
                const Divider(),
                _buildShuffleSection(settings),
                const Divider(),
                _buildTransitionSection(settings),
                const Divider(),
                _buildAdvancedSection(settings),
                const Divider(),
                _buildVersionSection(),
              ],
            ),
    );
  }

  /// App version, shown quietly at the very bottom of the list.
  Widget _buildVersionSection() {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Text(
          appVersionLabel,
          key: SettingsScreen.versionTextKey,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _buildThemeSection() {
    return ListenableBuilder(
      listenable: widget.themeController,
      builder: (context, _) => Column(
        crossAxisAlignment: .start,
        children: [
          const ListTile(title: Text('テーマ')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<AppThemeMode>(
              key: SettingsScreen.themeModeSelectorKey,
              segments: [
                for (final mode in AppThemeMode.values)
                  ButtonSegment(value: mode, label: Text(mode.label)),
              ],
              selected: {widget.themeController.mode},
              onSelectionChanged: (selection) =>
                  widget.themeController.setMode(selection.single),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntervalSection(SlideshowSettings settings) {
    // Disable the fixed interval controls while random interval is on
    final enabled = !settings.useRandomInterval;
    return Column(
      crossAxisAlignment: .start,
      children: [
        const ListTile(title: Text('スライドショーの間隔')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final preset in intervalPresets)
                ChoiceChip(
                  key: Key('interval_preset_${preset.seconds}'),
                  label: Text(preset.label),
                  selected: settings.intervalSeconds == preset.seconds,
                  onSelected: enabled
                      ? (_) => _update(
                            settings.copyWith(intervalSeconds: preset.seconds),
                          )
                      : null,
                ),
              _buildCustomIntervalChip(settings, enabled: enabled),
            ],
          ),
        ),
        if (!enabled)
          const ListTile(
            key: SettingsScreen.intervalDisabledMessageKey,
            enabled: false,
            leading: Icon(Icons.info_outline),
            title: Text(
              'ランダム間隔が有効なため、固定間隔は設定できません。'
              '固定間隔を使うには、高度な設定でランダムな間隔をオフにしてください。',
            ),
          ),
      ],
    );
  }

  /// Custom interval chip. Selected when the seconds value is not a preset, showing that value.
  Widget _buildCustomIntervalChip(
    SlideshowSettings settings, {
    required bool enabled,
  }) {
    final selected = !intervalPresets
        .any((preset) => preset.seconds == settings.intervalSeconds);
    return ChoiceChip(
      key: SettingsScreen.customIntervalChipKey,
      label: Text(
        selected ? 'カスタム（${settings.intervalSeconds}秒）' : 'カスタム',
      ),
      selected: selected,
      onSelected: enabled ? (_) => _editCustomInterval(settings) : null,
    );
  }

  /// Dialog for entering custom seconds directly. Saves only when confirmed with a valid value.
  Future<void> _editCustomInterval(SlideshowSettings settings) async {
    final result = await showDialog<int>(
      context: context,
      builder: (_) =>
          _CustomIntervalDialog(initialSeconds: settings.intervalSeconds),
    );
    if (result != null) {
      await _update(settings.copyWith(intervalSeconds: result));
    }
  }

  /// Random interval settings group in the advanced section (switch + range row).
  List<Widget> _buildRandomIntervalGroup(SlideshowSettings settings) {
    return [
      const ListTile(title: Text('ランダムな間隔')),
      SwitchListTile(
        key: SettingsScreen.randomSwitchKey,
        title: const Text('ランダムな間隔にする'),
        subtitle: const Text('切り替えごとに範囲内の秒数をランダムに選びます'),
        value: settings.useRandomInterval,
        onChanged: (value) =>
            _update(settings.copyWith(useRandomInterval: value)),
      ),
      ListTile(
        key: SettingsScreen.randomRangeTileKey,
        enabled: settings.useRandomInterval,
        title: const Text('間隔の範囲'),
        trailing: Text(
          '${settings.randomMinSeconds}〜${settings.randomMaxSeconds}秒',
        ),
        onTap: () => _editRandomRange(settings),
      ),
    ];
  }

  /// Dialog for entering the random interval min/max directly.
  /// Saves only when confirmed with a valid combination.
  Future<void> _editRandomRange(SlideshowSettings settings) async {
    final result = await showDialog<({int min, int max})>(
      context: context,
      builder: (_) => _RandomRangeDialog(
        initialMin: settings.randomMinSeconds,
        initialMax: settings.randomMaxSeconds,
      ),
    );
    if (result != null) {
      await _update(settings.copyWith(
        randomMinSeconds: result.min,
        randomMaxSeconds: result.max,
      ));
    }
  }

  Widget _buildShuffleSection(SlideshowSettings settings) {
    return SwitchListTile(
      key: SettingsScreen.shuffleSwitchKey,
      title: const Text('ランダムな順で再生する'),
      subtitle: const Text('オフのときはファイル名順に再生します'),
      value: settings.shuffleOrder,
      onChanged: (value) => _update(settings.copyWith(shuffleOrder: value)),
    );
  }

  Widget _buildLoopSection(SlideshowSettings settings) {
    return SwitchListTile(
      key: SettingsScreen.loopSwitchKey,
      title: const Text('繰り返し再生する'),
      subtitle: const Text('オフのときは最後の画像で停止します'),
      value: settings.loopPlayback,
      onChanged: (value) => _update(settings.copyWith(loopPlayback: value)),
    );
  }

  Widget _buildTransitionSection(SlideshowSettings settings) {
    return ListTile(
      title: const Text('遷移エフェクト'),
      trailing: DropdownButton<TransitionEffect>(
        key: SettingsScreen.transitionDropdownKey,
        value: settings.transitionEffect,
        items: [
          for (final effect in TransitionEffect.values)
            DropdownMenuItem(value: effect, child: Text(effect.label)),
        ],
        onChanged: (effect) {
          if (effect != null) {
            _update(settings.copyWith(transitionEffect: effect));
          }
        },
      ),
    );
  }

  Widget _buildBackgroundColorSection(SlideshowSettings settings) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: .start,
      children: [
        const ListTile(title: Text('背景色')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final choice in backgroundColorChoices)
                    ChoiceChip(
                      avatar: CircleAvatar(
                        backgroundColor: choice.value ==
                                SlideshowSettings.systemBackgroundColorValue
                            ? colorScheme.surface
                            : Color(choice.value),
                      ),
                      label: Text(choice.label),
                      selected: settings.backgroundColorValue == choice.value,
                      onSelected: (_) => _update(
                        settings.copyWith(backgroundColorValue: choice.value),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              _buildCustomColorFrame(settings),
            ],
          ),
        ),
      ],
    );
  }

  /// Frame that groups the "create color" button with the created colors.
  /// The border matches the chips' color and corner radius.
  Widget _buildCustomColorFrame(SlideshowSettings settings) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          InkWell(
            key: SettingsScreen.addColorButtonKey,
            borderRadius: BorderRadius.circular(8),
            onTap: () => _createColor(settings),
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: Row(
                mainAxisSize: .min,
                children: [
                  Icon(Icons.add, size: 18),
                  SizedBox(width: 8),
                  Text('色を作成'),
                ],
              ),
            ),
          ),
          if (_customColors.colors.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final value in _customColors.colors)
                    _buildCustomColorChip(settings, value),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Custom color chip. Shows the color code label only while selected.
  Widget _buildCustomColorChip(SlideshowSettings settings, int value) {
    final selected = settings.backgroundColorValue == value;
    return ChoiceChip(
      key: Key('custom_color_${formatColorCode(value)}'),
      avatar: CircleAvatar(backgroundColor: Color(value)),
      // An empty label keeps the label row's height when unselected so all chips stay the same height
      label: Text(
        selected ? formatColorCode(value) : '',
        style: const TextStyle(fontFamily: 'monospace'),
      ),
      selected: selected,
      onSelected: (_) =>
          _update(settings.copyWith(backgroundColorValue: value)),
    );
  }

  /// Creates a color with the color picker, adds it to the history, and sets it as the background color.
  Future<void> _createColor(SlideshowSettings settings) async {
    var picked = settings.backgroundColorValue ==
            SlideshowSettings.systemBackgroundColorValue
        ? Theme.of(context).colorScheme.surface
        : Color(settings.backgroundColorValue);
    final result = await showDialog<Color>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('色を作成'),
        content: SingleChildScrollView(
          child: ColorEditor(
            initialColor: picked,
            onColorChanged: (color) => picked = color,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            key: SettingsScreen.colorPickerApplyKey,
            onPressed: () => Navigator.of(dialogContext).pop(picked),
            child: const Text('決定'),
          ),
        ],
      ),
    );
    if (result == null || !mounted) {
      return;
    }
    final value = result.toARGB32();
    final palette = await widget.repository.addCustomColor(value);
    if (!mounted) {
      return;
    }
    setState(() {
      _customColors = palette;
    });
    final current = _settings;
    if (current != null) {
      await _update(current.copyWith(backgroundColorValue: value));
    }
  }

  /// Advanced settings (fullscreen display, theme, effect duration,
  /// image cache size). Collapsed by default since they rarely need changing.
  Widget _buildAdvancedSection(SlideshowSettings settings) {
    return ExpansionTile(
      title: const Text('高度な設定'),
      // Remove the top/bottom borders the tile draws when expanded, which
      // would double up with the surrounding Dividers
      shape: const Border(),
      collapsedShape: const Border(),
      children: [
        ..._buildRandomIntervalGroup(settings),
        _buildLoopSection(settings),
        _buildFitSection(settings),
        _buildThemeSection(),
        _buildBackgroundColorSection(settings),
        _buildEasingSection(settings),
        const ListTile(title: Text('エフェクト時間')),
        ListTile(
          title: Slider(
            key: SettingsScreen.transitionMillisSliderKey,
            min: SlideshowSettings.minTransitionMillis.toDouble(),
            max: SlideshowSettings.maxTransitionMillis.toDouble(),
            divisions: (SlideshowSettings.maxTransitionMillis -
                    SlideshowSettings.minTransitionMillis) ~/
                100,
            value: settings.transitionMillis.toDouble(),
            onChanged: (value) =>
                _update(settings.copyWith(transitionMillis: value.round())),
          ),
          trailing: Text('${settings.transitionMillis}ms'),
        ),
        const ListTile(
          title: Text('画像キャッシュサイズ'),
          subtitle: Text('前後の画像の先読みに使うメモリの上限です'),
        ),
        ListTile(
          title: Slider(
            key: SettingsScreen.cacheSizeSliderKey,
            min: SlideshowSettings.minCacheMegabytes.toDouble(),
            max: SlideshowSettings.maxCacheMegabytes.toDouble(),
            divisions: (SlideshowSettings.maxCacheMegabytes -
                    SlideshowSettings.minCacheMegabytes) ~/
                50,
            value: settings.imageCacheMegabytes.toDouble(),
            onChanged: (value) =>
                _update(settings.copyWith(imageCacheMegabytes: value.round())),
          ),
          trailing: Text('${settings.imageCacheMegabytes}MB'),
        ),
      ],
    );
  }

  /// Easing of the transition effect. Shows the selected curve's shape
  /// (a start-to-end graph) next to the dropdown.
  Widget _buildEasingSection(SlideshowSettings settings) {
    return ListTile(
      title: const Text('イージング'),
      subtitle: const Text('遷移エフェクトの速度変化です'),
      trailing: Row(
        mainAxisSize: .min,
        spacing: 12,
        children: [
          CurvePreview(curve: settings.transitionCurve),
          DropdownButton<TransitionCurve>(
            key: SettingsScreen.easingDropdownKey,
            value: settings.transitionCurve,
            items: [
              for (final curve in TransitionCurve.values)
                DropdownMenuItem(value: curve, child: Text(curve.label)),
            ],
            onChanged: (curve) {
              if (curve != null) {
                _update(settings.copyWith(transitionCurve: curve));
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFitSection(SlideshowSettings settings) {
    return SwitchListTile(
      key: SettingsScreen.fullscreenSwitchKey,
      title: const Text('フルスクリーン表示'),
      subtitle: const Text('オフのときは画像の長辺が画面に収まるように表示します'),
      value: settings.imageFit == ImageFit.cover,
      onChanged: (value) => _update(
        settings.copyWith(imageFit: value ? ImageFit.cover : ImageFit.contain),
      ),
    );
  }
}

/// Dialog for entering custom seconds directly.
/// Can only be confirmed with a valid value (1-600 seconds).
class _CustomIntervalDialog extends StatefulWidget {
  const _CustomIntervalDialog({required this.initialSeconds});

  final int initialSeconds;

  @override
  State<_CustomIntervalDialog> createState() => _CustomIntervalDialogState();
}

/// Dialog for entering the random interval min/max directly.
/// Can only be confirmed when both are valid (1-600 seconds) and min <= max.
class _RandomRangeDialog extends StatefulWidget {
  const _RandomRangeDialog({
    required this.initialMin,
    required this.initialMax,
  });

  final int initialMin;
  final int initialMax;

  @override
  State<_RandomRangeDialog> createState() => _RandomRangeDialogState();
}

class _RandomRangeDialogState extends State<_RandomRangeDialog> {
  late final TextEditingController _minController =
      TextEditingController(text: '${widget.initialMin}');
  late final TextEditingController _maxController =
      TextEditingController(text: '${widget.initialMax}');

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  Widget _secondsField({
    required Key key,
    required TextEditingController controller,
    required String label,
  }) {
    return Expanded(
      child: TextField(
        key: key,
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          labelText: label,
          suffixText: '秒',
          border: const OutlineInputBorder(),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final range = parseRandomRange(_minController.text, _maxController.text);
    return AlertDialog(
      title: const Text('間隔の範囲'),
      content: Row(
        children: [
          _secondsField(
            key: SettingsScreen.randomMinFieldKey,
            controller: _minController,
            label: '最小',
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Text('〜'),
          ),
          _secondsField(
            key: SettingsScreen.randomMaxFieldKey,
            controller: _maxController,
            label: '最大',
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('キャンセル'),
        ),
        FilledButton(
          key: SettingsScreen.randomRangeApplyKey,
          onPressed:
              range == null ? null : () => Navigator.of(context).pop(range),
          child: const Text('決定'),
        ),
      ],
    );
  }
}

class _CustomIntervalDialogState extends State<_CustomIntervalDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: '${widget.initialSeconds}');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = parseIntervalSeconds(_controller.text);
    return AlertDialog(
      title: const Text('切り替え間隔'),
      content: TextField(
        key: SettingsScreen.customIntervalFieldKey,
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: const InputDecoration(
          suffixText: '秒',
          helperText: '${SlideshowSettings.minSeconds}〜'
              '${SlideshowSettings.maxSeconds}秒',
          border: OutlineInputBorder(),
        ),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('キャンセル'),
        ),
        FilledButton(
          key: SettingsScreen.customIntervalApplyKey,
          onPressed: seconds == null
              ? null
              : () => Navigator.of(context).pop(seconds),
          child: const Text('決定'),
        ),
      ],
    );
  }
}
