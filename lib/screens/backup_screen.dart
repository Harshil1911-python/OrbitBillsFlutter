import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/database_service.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  String? _json;
  final _restoreCtrl = TextEditingController();
  bool _busy = false;

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final j = await DatabaseService.instance.exportBackupJson();
      setState(() => _json = j);
      await Clipboard.setData(ClipboardData(text: j));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                'Backup copied (${j.length} chars). Paste into a file to save.')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    final text = _restoreCtrl.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Paste backup JSON first')));
      return;
    }
    setState(() => _busy = true);
    try {
      final payload = jsonDecode(text) as Map<String, dynamic>;
      await DatabaseService.instance.restoreBackup(payload);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Restore complete')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Restore failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup / Restore')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton.icon(
            onPressed: _busy ? null : _export,
            icon: const Icon(Icons.download),
            label: const Text('Export backup (copy JSON)'),
          ),
          if (_json != null) ...[
            const SizedBox(height: 8),
            Text('Exported ${_json!.length} characters',
                style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ],
          const SizedBox(height: 24),
          const Text('Restore — paste full backup JSON',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: _restoreCtrl,
            maxLines: 10,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: '{ "format": "orbitbills-flutter-backup", ... }',
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _restore,
            icon: const Icon(Icons.upload),
            label: const Text('Restore (replace data)'),
          ),
          const SizedBox(height: 16),
          const Text(
            'Export copies JSON to the clipboard. Save it in Notes or a file. '
            'Restore replaces products, clients, invoices and related tables on this device.',
            style: TextStyle(fontSize: 12, color: Colors.black45),
          ),
        ],
      ),
    );
  }
}
