import 'package:flutter_test/flutter_test.dart';
import 'package:led_control_app/magic_home.dart';

void main() {
  group('MagicHomeProtocol', () {
    test('commands end with a checksum byte', () {
      expect(MagicHomeProtocol.queryState(), [0x81, 0x8A, 0x8B, 0x96]);
      expect(MagicHomeProtocol.power(true), [0x71, 0x23, 0x0F, 0xA3]);
      expect(MagicHomeProtocol.power(false), [0x71, 0x24, 0x0F, 0xA4]);
    });

    test('color command clamps channels', () {
      final command = MagicHomeProtocol.color(300, -5, 0x6F);
      expect(command.sublist(0, 8), [0x31, 0xFF, 0x00, 0x6F, 0, 0, 0xF0, 0x0F]);
    });

    test('effect speed maps 0-100% to the lamp delay', () {
      expect(MagicHomeProtocol.effect(LampEffect.sevenColorFade, 0)[2], 0x1F);
      expect(MagicHomeProtocol.effect(LampEffect.sevenColorFade, 100)[2], 0x01);
    });

    test('parses a real status reply', () {
      // Captured from a YHW floor lamp: on, static color, RGB 5E FF 00.
      final state = MagicHomeProtocol.parseState([
        0x81, 0x0E, 0x23, 0x61, 0x00, 0x40, 0x5E, //
        0xFF, 0x00, 0x00, 0x0A, 0x00, 0xF0, 0xAA,
      ])!;
      expect(state.isOn, isTrue);
      expect(state.isStaticColor, isTrue);
      expect([state.red, state.green, state.blue], [0x5E, 0xFF, 0x00]);
      expect(state.model, 0x0E);
    });

    test('finds the status frame after other messages', () {
      final buffer = [
        0xB0, 0xB1, 0xB2, 0xB3, 0x00, 0x81, 0x01, 0x00, // unrelated data
        0x81, 0x0E, 0x24, 0x25, 0x00, 0x34, 0xFF, //
        0x20, 0x00, 0x00, 0x0A, 0x00, 0xF0, 0x25,
      ];
      final state = MagicHomeProtocol.parseState(buffer)!;
      expect(state.isOn, isFalse);
      expect(state.effect, LampEffect.sevenColorFade);
    });

    test('rejects a frame with a bad checksum', () {
      expect(
        MagicHomeProtocol.parseState([
          0x81, 0x0E, 0x23, 0x61, 0x00, 0x40, 0x5E, //
          0xFF, 0x00, 0x00, 0x0A, 0x00, 0xF0, 0x00,
        ]),
        isNull,
      );
    });

    test('white command splits brightness between warm and cool', () {
      expect(
        MagicHomeProtocol.white(temperature: 0, brightness: 1).sublist(0, 8),
        [0x31, 0, 0, 0, 0xFF, 0x00, 0x0F, 0x0F],
      );
      expect(
        MagicHomeProtocol.white(temperature: 1, brightness: 1).sublist(4, 6),
        [0x00, 0xFF],
      );
      // Same split the lamp itself makes when asked for both at full.
      expect(
        MagicHomeProtocol.white(temperature: 0.5, brightness: 1).sublist(4, 6),
        [0x80, 0x7F],
      );
    });

    test('parses white mode replies from the lamp', () {
      // Lamp reply after full warm white, then after warm + cool.
      final warm = MagicHomeProtocol.parseState([
        0x81, 0x0E, 0x23, 0x61, 0x00, 0x4C, 0x00, //
        0x00, 0x00, 0xFF, 0x0A, 0x00, 0x0F, 0x77,
      ])!;
      expect(warm.isWhiteMode, isTrue);
      expect(warm.whiteTemperature, 0);
      expect(warm.whiteBrightness, 1);

      final both = MagicHomeProtocol.parseState([
        0x81, 0x0E, 0x23, 0x61, 0x00, 0x4C, 0x00, //
        0x00, 0x00, 0x80, 0x0A, 0x7F, 0x0F, 0x77,
      ])!;
      expect(both.whiteTemperature, closeTo(0.5, 0.01));
      expect(both.whiteBrightness, 1);
    });

    test('parses discovery replies', () {
      final lamp = MagicHomeProtocol.parseDiscoveryReply(
        '192.168.4.42,A1B2C3D4FA57,AK001-ZJ21411',
      )!;
      expect(lamp.ip, '192.168.4.42');
      expect(lamp.displayName, 'Lamp FA57');
      expect(MagicHomeProtocol.parseDiscoveryReply('+ok'), isNull);
    });
  });
}
