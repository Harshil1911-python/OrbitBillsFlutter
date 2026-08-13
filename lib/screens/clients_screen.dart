import 'package:flutter/material.dart';

import '../models/client.dart';
import '../services/database_service.dart';

class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key});

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  List<Client> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await DatabaseService.instance.getClients();
    if (mounted) {
      setState(() {
        _items = list;
        _loading = false;
      });
    }
  }

  Future<void> _edit([Client? existing]) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final phone = TextEditingController(text: existing?.phone ?? '');
    final email = TextEditingController(text: existing?.email ?? '');
    final gstin = TextEditingController(text: existing?.gstin ?? '');
    final address = TextEditingController(text: existing?.address ?? '');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add client' : 'Edit client'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Name *')),
              TextField(
                  controller: phone,
                  decoration: const InputDecoration(labelText: 'Phone')),
              TextField(
                  controller: email,
                  decoration: const InputDecoration(labelText: 'Email')),
              TextField(
                  controller: gstin,
                  decoration: const InputDecoration(labelText: 'GSTIN')),
              TextField(
                  controller: address,
                  decoration: const InputDecoration(labelText: 'Address'),
                  maxLines: 2),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save')),
        ],
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;

    final c = Client(
      id: existing?.id,
      name: name.text.trim(),
      phone: phone.text.trim(),
      email: email.text.trim(),
      gstin: gstin.text.trim(),
      address: address.text.trim(),
      creditBalance: existing?.creditBalance ?? 0,
    );
    if (existing == null) {
      await DatabaseService.instance.insertClient(c);
    } else {
      await DatabaseService.instance.updateClient(c);
    }
    _load();
  }

  Future<void> _delete(Client c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete client?'),
        content: Text(c.name),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true && c.id != null) {
      await DatabaseService.instance.deleteClient(c.id!);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Clients')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _edit(),
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(child: Text('No clients yet'))
              : ListView.builder(
                  itemCount: _items.length,
                  itemBuilder: (_, i) {
                    final c = _items[i];
                    return ListTile(
                      leading: CircleAvatar(
                          child: Text(c.name.isNotEmpty
                              ? c.name[0].toUpperCase()
                              : '?')),
                      title: Text(c.name),
                      subtitle: Text([
                        if (c.phone.isNotEmpty) c.phone,
                        if (c.gstin.isNotEmpty) 'GSTIN: ${c.gstin}',
                      ].join(' · ')),
                      onTap: () => _edit(c),
                      onLongPress: () => _delete(c),
                    );
                  },
                ),
    );
  }
}
