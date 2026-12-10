import 'package:flutter/material.dart';

import '../components/info_message.dart';
import '../components/section_card.dart';
import '../magic_home.dart';
import '../settings.dart';
import 'lamp_page.dart';
import 'settings_page.dart';

/// Finds lamps on the current Wi-Fi network and opens one for control.
class LampsPage extends StatefulWidget {
  const LampsPage({super.key, required this.settings});

  final AppSettings settings;

  @override
  State<LampsPage> createState() => _LampsPageState();
}

class _LampsPageState extends State<LampsPage> {
  List<LampInfo> _lamps = const [];
  bool _searching = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _search();
  }

  Future<void> _search() async {
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final lamps = await discoverLamps();
      if (!mounted) return;
      setState(() => _lamps = lamps);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Search failed: $error');
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _open(LampInfo lamp) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => LampPage(lamp: lamp)),
    );
  }

  Future<void> _addByIp() async {
    final controller = TextEditingController();
    final ip = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Connect by IP address'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'IP address',
            hintText: '192.168.1.50',
          ),
          onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Connect'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (ip == null || ip.isEmpty || !mounted) return;
    _open(LampInfo(ip: ip));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('LED Control'),
        actions: [
          IconButton(
            tooltip: 'Search again',
            onPressed: _searching ? null : _search,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SettingsPage(settings: widget.settings),
              ),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _search,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SectionCard(
                title: 'Lamps',
                subtitle: 'Lamps on the same Wi-Fi network as this phone.',
                trailing: _searching
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : null,
                child: _buildLampList(),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _addByIp,
                icon: const Icon(Icons.lan_outlined),
                label: const Text('Connect by IP address'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLampList() {
    if (_error != null) {
      return InfoMessage(message: _error!, error: true);
    }
    if (_lamps.isEmpty) {
      return InfoMessage(
        message: _searching
            ? 'Searching your network...'
            : 'No lamps found. Make sure this phone is on the same Wi-Fi as '
                'the lamp, then pull down to search again.',
      );
    }
    return Column(
      children: [
        for (final lamp in _lamps)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.lightbulb_outline),
            title: Text(lamp.displayName),
            subtitle: Text(lamp.ip),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(lamp),
          ),
      ],
    );
  }
}
