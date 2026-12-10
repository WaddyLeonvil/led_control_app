/// Local-network control for Magic Home / Zengge Wi-Fi lights (the lamps the
/// Surplife app manages).
///
/// The lamp listens on TCP port 5577 for short binary commands; every command
/// ends with a checksum byte (sum of the other bytes, mod 256). Lamps on the
/// network answer a UDP broadcast on port 48899 with "ip,mac,model".
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

const int lampPort = 5577;
const int discoveryPort = 48899;
const String discoveryMessage = 'HF-A11ASSISTHREAD';

/// A lamp found on the local network.
class LampInfo {
  const LampInfo({required this.ip, this.mac = '', this.model = ''});

  final String ip;
  final String mac;
  final String model;

  /// Last 4 hex digits of the MAC, which is how Magic Home apps label lamps.
  String get displayName =>
      mac.length >= 4 ? 'Lamp ${mac.substring(mac.length - 4)}' : 'Lamp $ip';
}

/// A snapshot of the lamp's state, decoded from its 14-byte status reply.
class LampState {
  const LampState({
    required this.isOn,
    required this.mode,
    required this.speed,
    required this.red,
    required this.green,
    required this.blue,
    required this.warmWhite,
    required this.coolWhite,
    required this.model,
    required this.version,
    this.colorMode = MagicHomeProtocol.rgbColorMode,
  });

  final bool isOn;

  /// 0x61 for a static color; 0x25-0x38 for a built-in effect.
  final int mode;
  final int speed;
  final int red;
  final int green;
  final int blue;
  final int warmWhite;
  final int coolWhite;
  final int model;
  final int version;

  /// Which LEDs are lit: 0xF0 for the RGB LEDs, 0x0F for the white LEDs.
  final int colorMode;

  bool get isWhiteMode => colorMode == MagicHomeProtocol.whiteColorMode;

  /// White LED output as a fraction of the lamp's maximum (0-1).
  double get whiteBrightness => ((warmWhite + coolWhite) / 255).clamp(0, 1);

  /// 0 = fully warm, 1 = fully cool.
  double get whiteTemperature {
    final total = warmWhite + coolWhite;
    return total == 0 ? 0.5 : coolWhite / total;
  }

  bool get isStaticColor => mode == MagicHomeProtocol.staticColorMode;

  LampEffect? get effect => LampEffect.byCode(mode);
}

/// The lamp's built-in effects (pattern code and name).
enum LampEffect {
  sevenColorFade(0x25, 'Rainbow fade'),
  redPulse(0x26, 'Red pulse'),
  greenPulse(0x27, 'Green pulse'),
  bluePulse(0x28, 'Blue pulse'),
  yellowPulse(0x29, 'Yellow pulse'),
  cyanPulse(0x2A, 'Cyan pulse'),
  purplePulse(0x2B, 'Purple pulse'),
  whitePulse(0x2C, 'White pulse'),
  redGreenFade(0x2D, 'Red / green fade'),
  redBlueFade(0x2E, 'Red / blue fade'),
  greenBlueFade(0x2F, 'Green / blue fade'),
  sevenColorStrobe(0x30, 'Rainbow strobe'),
  redStrobe(0x31, 'Red strobe'),
  greenStrobe(0x32, 'Green strobe'),
  blueStrobe(0x33, 'Blue strobe'),
  yellowStrobe(0x34, 'Yellow strobe'),
  cyanStrobe(0x35, 'Cyan strobe'),
  purpleStrobe(0x36, 'Purple strobe'),
  whiteStrobe(0x37, 'White strobe'),
  sevenColorJump(0x38, 'Rainbow jump');

  const LampEffect(this.code, this.label);

  final int code;
  final String label;

  static LampEffect? byCode(int code) {
    for (final effect in values) {
      if (effect.code == code) return effect;
    }
    return null;
  }
}

/// Builds and parses the lamp's binary messages. Pure functions, no I/O.
class MagicHomeProtocol {
  MagicHomeProtocol._();

  static const int staticColorMode = 0x61;
  static const int rgbColorMode = 0xF0;
  static const int whiteColorMode = 0x0F;
  static const int _stateHeader = 0x81;
  static const int _stateLength = 14;
  static const int _powerOn = 0x23;
  static const int _powerOff = 0x24;

  static List<int> withChecksum(List<int> bytes) {
    final sum = bytes.fold<int>(0, (total, b) => total + b);
    return [...bytes, sum & 0xFF];
  }

  static List<int> queryState() => withChecksum([0x81, 0x8A, 0x8B]);

  static List<int> power(bool on) =>
      withChecksum([0x71, on ? _powerOn : _powerOff, 0x0F]);

  /// Static RGB color. 0xF0 tells the lamp to update only the RGB channels.
  static List<int> color(int red, int green, int blue) => withChecksum([
        0x31,
        _byte(red),
        _byte(green),
        _byte(blue),
        0x00,
        0x00,
        rgbColorMode,
        0x0F,
      ]);

  /// Lights only the white LEDs. [temperature] runs from 0 (warm) to 1
  /// (cool) and [brightness] from 0 to 1. The lamp caps warm + cool at 255,
  /// so the two channels share that budget.
  static List<int> white({
    required double temperature,
    required double brightness,
  }) {
    final total = 255 * brightness.clamp(0.0, 1.0);
    final warm = (total * (1 - temperature.clamp(0.0, 1.0))).round();
    final cool = total.round() - warm;
    return withChecksum([
      0x31,
      0x00,
      0x00,
      0x00,
      _byte(warm),
      _byte(cool),
      whiteColorMode,
      0x0F,
    ]);
  }

  /// Built-in effect. [speedPercent] is 0 (slowest) to 100 (fastest); the
  /// lamp itself takes a delay from 0x1F (slow) down to 0x01 (fast).
  static List<int> effect(LampEffect effect, int speedPercent) {
    final percent = speedPercent.clamp(0, 100);
    final delay = 0x1F - ((percent * (0x1F - 0x01)) / 100).round();
    return withChecksum([0x61, effect.code, delay, 0x0F]);
  }

  /// Finds the first valid status frame in [buffer]. The lamp also sends
  /// other messages on the same connection, so each candidate frame is checked
  /// by header, power byte and checksum.
  static LampState? parseState(List<int> buffer) {
    for (var i = 0; i + _stateLength <= buffer.length; i++) {
      if (buffer[i] != _stateHeader) continue;
      final frame = buffer.sublist(i, i + _stateLength);
      final power = frame[2];
      if (power != _powerOn && power != _powerOff) continue;
      final checksum = withChecksum(frame.sublist(0, _stateLength - 1)).last;
      if (checksum != frame.last) continue;
      return LampState(
        model: frame[1],
        isOn: power == _powerOn,
        mode: frame[3],
        speed: frame[5],
        red: frame[6],
        green: frame[7],
        blue: frame[8],
        warmWhite: frame[9],
        version: frame[10],
        coolWhite: frame[11],
        colorMode: frame[12],
      );
    }
    return null;
  }

  /// Parses a discovery reply such as "192.168.4.42,A1B2C3D4FA57,AK001-ZJ21411".
  static LampInfo? parseDiscoveryReply(String reply) {
    final parts = reply.trim().split(',');
    if (parts.length < 2 || InternetAddress.tryParse(parts[0]) == null) {
      return null;
    }
    return LampInfo(
      ip: parts[0],
      mac: parts[1],
      model: parts.length > 2 ? parts[2] : '',
    );
  }

  static int _byte(int value) => value.clamp(0, 255);
}

/// Broadcasts a discovery request and collects the lamps that answer.
Future<List<LampInfo>> discoverLamps({
  Duration timeout = const Duration(seconds: 3),
}) async {
  final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
  socket.broadcastEnabled = true;
  final found = <String, LampInfo>{};

  final subscription = socket.listen((event) {
    if (event != RawSocketEvent.read) return;
    final datagram = socket.receive();
    if (datagram == null) return;
    final lamp = MagicHomeProtocol.parseDiscoveryReply(
      utf8.decode(datagram.data, allowMalformed: true),
    );
    if (lamp != null) found[lamp.ip] = lamp;
  });

  final message = utf8.encode(discoveryMessage);
  final broadcast = InternetAddress('255.255.255.255');
  // UDP can drop packets, so ask a few times.
  for (var attempt = 0; attempt < 3; attempt++) {
    socket.send(message, broadcast, discoveryPort);
    await Future<void>.delayed(timeout ~/ 3);
  }

  await subscription.cancel();
  socket.close();
  final lamps = found.values.toList()..sort((a, b) => a.ip.compareTo(b.ip));
  return lamps;
}

/// A TCP connection to one lamp. Reconnects on the next command if the lamp
/// drops the connection.
class LampConnection {
  LampConnection(this.ip);

  final String ip;

  Socket? _socket;
  final List<int> _buffer = [];
  Completer<void>? _dataArrived;

  bool get isConnected => _socket != null;

  Future<void> connect() async {
    if (_socket != null) return;
    final socket = await Socket.connect(
      ip,
      lampPort,
      timeout: const Duration(seconds: 4),
    );
    socket.setOption(SocketOption.tcpNoDelay, true);
    socket.listen(
      (data) {
        _buffer.addAll(data);
        _dataArrived?.complete();
        _dataArrived = null;
      },
      onError: (_) => _dropSocket(socket),
      onDone: () => _dropSocket(socket),
      cancelOnError: true,
    );
    _socket = socket;
  }

  Future<void> send(List<int> command) async {
    try {
      await connect();
      _socket!.add(command);
      await _socket!.flush();
    } on SocketException {
      // The lamp closes idle connections; reconnect once and retry.
      _dropSocket(_socket);
      await connect();
      _socket!.add(command);
      await _socket!.flush();
    }
  }

  Future<LampState> queryState({
    Duration timeout = const Duration(seconds: 3),
  }) async {
    _buffer.clear();
    await send(MagicHomeProtocol.queryState());

    final deadline = DateTime.now().add(timeout);
    while (true) {
      final state = MagicHomeProtocol.parseState(_buffer);
      if (state != null) return state;

      final remaining = deadline.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        throw TimeoutException('The lamp at $ip did not report its state.');
      }
      final waiter = _dataArrived ??= Completer<void>();
      await waiter.future.timeout(remaining, onTimeout: () {});
    }
  }

  Future<void> close() async {
    final socket = _socket;
    _dropSocket(socket);
    await socket?.close();
  }

  void _dropSocket(Socket? socket) {
    if (socket != null && identical(socket, _socket)) {
      _socket = null;
      socket.destroy();
    }
  }
}
