import 'dart:async';

import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:flutter/material.dart';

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
  Color _pickedColor = Colors.white;
  double _brightness = 100;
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
    if (state.isStaticColor) {
      final hsv = HSVColor.fromColor(
        Color.fromARGB(255, state.red, state.green, state.blue),
      );
      // Show the hue at full strength and move its strength to the slider.
      _pickedColor = hsv.withValue(1).toColor();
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

  void _sendColor() {
    final hsv = HSVColor.fromColor(_pickedColor);
    final color = hsv.withValue(hsv.value * _brightness / 100).toColor();
    _sendLatest(MagicHomeProtocol.color(
      _channel(color.r),
      _channel(color.g),
      _channel(color.b),
    ));
  }

  void _onColorChanged(Color color) {
    setState(() {
      _pickedColor = color;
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
      body: RefreshIndicator(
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
              title: 'Color',
              trailing: ColorIndicator(
                width: 36,
                height: 36,
                borderRadius: 18,
                color: _effect == null ? _pickedColor : Colors.transparent,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ColorPicker(
                    pickersEnabled: const <ColorPickerType, bool>{
                      ColorPickerType.primary: false,
                      ColorPickerType.accent: false,
                      ColorPickerType.wheel: true,
                    },
                    enableShadesSelection: false,
                    color: _pickedColor,
                    onColorChanged:
                        _state == null ? (_) {} : _onColorChanged,
                    padding: EdgeInsets.zero,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Brightness ${_brightness.round()}%',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Slider(
                    min: 1,
                    max: 100,
                    value: _brightness,
                    onChanged: _state == null ? null : _onBrightnessChanged,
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
    );
  }
}
