import 'dart:async';

import 'package:flutter/material.dart';

import '../components/hue_saturation_wheel.dart';
import '../components/info_message.dart';
import '../components/section_card.dart';
import '../components/status_chip.dart';
import '../magic_home.dart';

/// Controls one lamp over the local network.
class LampPage extends StatefulWidget {
  const LampPage({super.key, required this.lamp});

  final LampInfo lamp;

  @override
  State<LampPage> createState() => _LampPageState();
}

class _LampPageState extends State<LampPage> {
  /// Slider and wheel drags fire many times a second; send at most one
  /// command per interval and always send the last value.
  static const _sendInterval = Duration(milliseconds: 120);

  late final LampConnection _connection = LampConnection(widget.lamp.ip);

  LampState? _state;
  bool _loading = true;
  String? _error;

  bool _isOn = false;
  double _hue = 0;
  double _saturation = 0;
  double _brightness = 100;
  bool _whiteMode = false;

  /// 0 = warm, 1 = cool.
  double _temperature = 0.5;
  double _whiteBrightness = 100;
  LampEffect? _effect;
  double _effectSpeed = 50;

  Timer? _throttle;
  List<int>? _pendingCommand;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _throttle?.cancel();
    _connection.close();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final state = await _connection.queryState();
      if (!mounted) return;
      setState(() => _applyState(state));
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _describe(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyState(LampState state) {
    _state = state;
    _isOn = state.isOn;
    _effect = state.effect;
    if (state.isStaticColor && state.isWhiteMode) {
      _whiteMode = true;
      _temperature = state.whiteTemperature;
      _whiteBrightness =
          (state.whiteBrightness * 100).clamp(1, 100).roundToDouble();
    } else if (state.isStaticColor) {
      _whiteMode = false;
      final hsv = HSVColor.fromColor(
        Color.fromARGB(255, state.red, state.green, state.blue),
      );
      // The wheel holds hue and saturation; the slider holds brightness.
      _hue = hsv.hue;
      _saturation = hsv.saturation;
      _brightness = (hsv.value * 100).clamp(1, 100).roundToDouble();
    }
  }

  Future<void> _send(List<int> command) async {
    try {
      await _connection.send(command);
      if (_error != null && mounted) setState(() => _error = null);
    } catch (error) {
      if (mounted) setState(() => _error = _describe(error));
    }
  }

  void _sendLatest(List<int> command) {
    if (_throttle != null) {
      _pendingCommand = command;
      return;
    }
    _send(command);
    _throttle = Timer(_sendInterval, () {
      _throttle = null;
      final pending = _pendingCommand;
      _pendingCommand = null;
      if (pending != null) _sendLatest(pending);
    });
  }

  void _setPower(bool on) {
    setState(() => _isOn = on);
    _send(MagicHomeProtocol.power(on));
  }

  Color get _outputColor =>
      HSVColor.fromAHSV(1, _hue, _saturation, _brightness / 100).toColor();

  void _sendColor() {
    final color = _outputColor;
    _sendLatest(MagicHomeProtocol.color(
      _channel(color.r),
      _channel(color.g),
      _channel(color.b),
    ));
  }

  /// Approximate on-screen look of the white LEDs, from about 2700K to 6500K.
  Color get _whitePreview => Color.lerp(
        const Color(0xFFFFB46B),
        const Color(0xFFE6EEFF),
        _temperature,
      )!;

  void _sendWhite() {
    _sendLatest(MagicHomeProtocol.white(
      temperature: _temperature,
      brightness: _whiteBrightness / 100,
    ));
  }

  void _setWhiteMode(bool white) {
    setState(() {
      _whiteMode = white;
      _effect = null;
      _isOn = true;
    });
    white ? _sendWhite() : _sendColor();
  }

  void _onTemperatureChanged(double value) {
    setState(() {
      _temperature = value;
      _effect = null;
      _isOn = true;
    });
    _sendWhite();
  }

  void _onWhiteBrightnessChanged(double value) {
    setState(() {
      _whiteBrightness = value;
      _effect = null;
      _isOn = true;
    });
    _sendWhite();
  }

  void _onWheelChanged(double hue, double saturation) {
    setState(() {
      _hue = hue;
      _saturation = saturation;
      _effect = null;
      _isOn = true;
    });
    _sendColor();
  }

  void _onBrightnessChanged(double value) {
    setState(() {
      _brightness = value;
      _effect = null;
      _isOn = true;
    });
    _sendColor();
  }

  void _playEffect(LampEffect effect) {
    setState(() {
      _effect = effect;
      _isOn = true;
    });
    _sendLatest(MagicHomeProtocol.effect(effect, _effectSpeed.round()));
  }

  void _onSpeedChanged(double value) {
    setState(() => _effectSpeed = value);
    final effect = _effect;
    if (effect != null) {
      _sendLatest(MagicHomeProtocol.effect(effect, value.round()));
    }
  }

  static int _channel(double component) => (component * 255).round();

  String _describe(Object error) {
    if (error is TimeoutException) {
      return 'The lamp did not answer. Check that it is powered and on the '
          'same Wi-Fi as this phone.';
    }
    return 'Could not reach the lamp at ${widget.lamp.ip}: $error';
  }

  @override
  Widget build(BuildContext context) {
    final connected = _state != null && _error == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.lamp.displayName),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_error != null) ...[
                InfoMessage(message: _error!, error: true),
                const SizedBox(height: 16),
              ],
              SectionCard(
                title: 'Power',
                subtitle: widget.lamp.ip,
                trailing: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : StatusChip(
                        label: connected ? 'Connected' : 'Offline',
                        tone: connected ? StatusTone.good : StatusTone.bad,
                      ),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_isOn ? 'On' : 'Off'),
                  secondary: Icon(
                    _isOn ? Icons.lightbulb : Icons.lightbulb_outline,
                  ),
                  value: _isOn,
                  onChanged: _state == null ? null : _setPower,
                ),
              ),
              const SizedBox(height: 16),
              SectionCard(
                title: 'Light',
                subtitle: _whiteMode
                    ? 'The white LEDs are much brighter than colors.'
                    : null,
                trailing: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _effect != null
                        ? Colors.transparent
                        : _whiteMode
                            ? _whitePreview
                            : _outputColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(
                            value: false,
                            label: Text('Color'),
                            icon: Icon(Icons.palette_outlined),
                          ),
                          ButtonSegment(
                            value: true,
                            label: Text('White'),
                            icon: Icon(Icons.wb_sunny_outlined),
                          ),
                        ],
                        selected: {_whiteMode},
                        onSelectionChanged: _state == null
                            ? null
                            : (selection) => _setWhiteMode(selection.first),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_whiteMode)
                      _buildWhiteControls(context)
                    else
                      HueSaturationWheel(
                        hue: _hue,
                        saturation: _saturation,
                        onChanged: _state == null ? null : _onWheelChanged,
                      ),
                    const SizedBox(height: 16),
                    Text(
                      'Brightness '
                      '${(_whiteMode ? _whiteBrightness : _brightness).round()}%',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    Slider(
                      min: 1,
                      max: 100,
                      value: _whiteMode ? _whiteBrightness : _brightness,
                      onChanged: _state == null
                          ? null
                          : _whiteMode
                              ? _onWhiteBrightnessChanged
                              : _onBrightnessChanged,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SectionCard(
                title: 'Effects',
                subtitle: 'Built-in light shows.',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<LampEffect>(
                      value: _effect,
                      hint: const Text('Choose an effect'),
                      isExpanded: true,
                      items: [
                        for (final effect in LampEffect.values)
                          DropdownMenuItem(
                            value: effect,
                            child: Text(effect.label),
                          ),
                      ],
                      onChanged: _state == null
                          ? null
                          : (effect) {
                              if (effect != null) _playEffect(effect);
                            },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Speed ${_effectSpeed.round()}%',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    Slider(
                      min: 0,
                      max: 100,
                      value: _effectSpeed,
                      onChanged: _state == null ? null : _onSpeedChanged,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWhiteControls(BuildContext context) {
    final enabled = _state != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Temperature',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            height: 10,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFFFB46B),
                  Color(0xFFFFF4E5),
                  Color(0xFFE6EEFF)
                ],
              ),
              border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant),
            ),
          ),
        ),
        Slider(
          min: 0,
          max: 1,
          value: _temperature,
          onChanged: enabled ? _onTemperatureChanged : null,
        ),
        Row(
          children: [
            for (final (label, value) in const [
              ('Warm', 0.0),
              ('Neutral', 0.5),
              ('Cool', 1.0),
            ]) ...[
              if (value > 0) const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed:
                      enabled ? () => _onTemperatureChanged(value) : null,
                  child: Text(label),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
