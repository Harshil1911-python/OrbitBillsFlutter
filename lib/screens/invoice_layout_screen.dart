import 'dart:convert';
import 'package:flutter/material.dart';

import '../services/database_service.dart';
import '../utils/constants.dart';

/// Mobile-friendly invoice layout designer.
/// Blocks can be reordered, shown/hidden, and paper size chosen.
/// Layout is saved in SQLite settings and used when viewing invoices.
class InvoiceLayoutScreen extends StatefulWidget {
  const InvoiceLayoutScreen({super.key});

  @override
  State<InvoiceLayoutScreen> createState() => _InvoiceLayoutScreenState();
}

class _LayoutBlock {
  final String id;
  final String label;
  bool visible;

  _LayoutBlock({required this.id, required this.label, this.visible = true});

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'visible': visible,
      };

  factory _LayoutBlock.fromJson(Map<String, dynamic> m) => _LayoutBlock(
        id: m['id'] as String? ?? '',
        label: m['label'] as String? ?? '',
        visible: m['visible'] as bool? ?? true,
      );
}

class _InvoiceLayoutScreenState extends State<InvoiceLayoutScreen> {
  List<_LayoutBlock> _blocks = [];
  String _paper = 'A4'; // A4 | thermal_80 | thermal_58
  String _footer = '';
  String _brand = '';
  bool _loading = true;
  bool _saving = false;

  static List<_LayoutBlock> _defaults() => [
        _LayoutBlock(id: 'header', label: 'Shop header / logo area'),
        _LayoutBlock(id: 'invoice_meta', label: 'Invoice no. & date'),
        _LayoutBlock(id: 'client', label: 'Client details'),
        _LayoutBlock(id: 'items_table', label: 'Items table'),
        _LayoutBlock(id: 'totals', label: 'Subtotal / tax / total'),
        _LayoutBlock(id: 'payment', label: 'Payment status'),
        _LayoutBlock(id: 'notes', label: 'Notes'),
        _LayoutBlock(id: 'footer', label: 'Footer / regulations'),
      ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final raw = await DatabaseService.instance.getSetting('invoice_layout_json');
    final paper =
        await DatabaseService.instance.getSetting('invoice_paper') ?? 'A4';
    final footer =
        await DatabaseService.instance.getSetting('footer_note') ?? '';
    final brand =
        await DatabaseService.instance.getSetting('brand_name') ?? 'OrbitBills';
    List<_LayoutBlock> blocks = _defaults();
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List;
        blocks = list
            .map((e) => _LayoutBlock.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        // Ensure any new default blocks are present
        final ids = blocks.map((b) => b.id).toSet();
        for (final d in _defaults()) {
          if (!ids.contains(d.id)) blocks.add(d);
        }
      } catch (_) {
        blocks = _defaults();
      }
    }
    if (mounted) {
      setState(() {
        _blocks = blocks;
        _paper = paper;
        _footer = footer;
        _brand = brand;
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final json = jsonEncode(_blocks.map((b) => b.toJson()).toList());
    await DatabaseService.instance.setSetting('invoice_layout_json', json);
    await DatabaseService.instance.setSetting('invoice_paper', _paper);
    await DatabaseService.instance.setSetting('footer_note', _footer);
    await DatabaseService.instance.setSetting('brand_name', _brand);
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invoice layout saved')));
    }
  }

  void _reset() {
    setState(() {
      _blocks = _defaults();
      _paper = 'A4';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Invoice layout'),
        actions: [
          TextButton(onPressed: _reset, child: const Text('Reset')),
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save'),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('Paper size',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'A4', label: Text('A4')),
                    ButtonSegment(value: 'thermal_80', label: Text('80mm')),
                    ButtonSegment(value: 'thermal_58', label: Text('58mm')),
                  ],
                  selected: {_paper},
                  onSelectionChanged: (s) => setState(() => _paper = s.first),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: ValueKey('brand_$_brand'),
                  initialValue: _brand,
                  decoration: const InputDecoration(
                    labelText: 'Brand / shop name',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) => _brand = v,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: ValueKey('footer_$_footer'),
                  initialValue: _footer,
                  decoration: const InputDecoration(
                    labelText: 'Footer note',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                  onChanged: (v) => _footer = v,
                ),
                const SizedBox(height: 20),
                const Text('Blocks (drag to reorder · toggle visibility)',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _blocks.length,
                  onReorder: (oldIndex, newIndex) {
                    setState(() {
                      if (newIndex > oldIndex) newIndex -= 1;
                      final item = _blocks.removeAt(oldIndex);
                      _blocks.insert(newIndex, item);
                    });
                  },
                  itemBuilder: (ctx, i) {
                    final b = _blocks[i];
                    return Card(
                      key: ValueKey(b.id),
                      child: ListTile(
                        leading: const Icon(Icons.drag_handle),
                        title: Text(b.label),
                        subtitle: Text(b.id,
                            style: const TextStyle(
                                fontSize: 11, color: Colors.black45)),
                        trailing: Switch(
                          value: b.visible,
                          onChanged: (v) => setState(() => b.visible = v),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                const Text('Preview',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                _PreviewCard(
                  paper: _paper,
                  brand: _brand,
                  footer: _footer,
                  blocks: _blocks.where((b) => b.visible).toList(),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(AppConstants.brandColorValue),
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('Save layout'),
                ),
              ],
            ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  final String paper;
  final String brand;
  final String footer;
  final List<_LayoutBlock> blocks;

  const _PreviewCard({
    required this.paper,
    required this.brand,
    required this.footer,
    required this.blocks,
  });

  @override
  Widget build(BuildContext context) {
    final width = paper == 'A4'
        ? double.infinity
        : paper == 'thermal_80'
            ? 280.0
            : 220.0;
    return Align(
      alignment: Alignment.center,
      child: Container(
        width: width,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.black26),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final b in blocks) ...[
              if (b.id == 'header')
                Text(brand.isEmpty ? 'Shop name' : brand,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
              if (b.id == 'invoice_meta')
                const Text('INV-DEMO · 13/08/2026',
                    style: TextStyle(fontSize: 12, color: Colors.black54)),
              if (b.id == 'client')
                const Text('Client: Walk-in customer',
                    style: TextStyle(fontSize: 12)),
              if (b.id == 'items_table') ...[
                const Divider(),
                const Text('Item          Qty    Amt',
                    style:
                        TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                const Text('Sample product   2   200.00',
                    style: TextStyle(fontSize: 11)),
                const Divider(),
              ],
              if (b.id == 'totals')
                const Align(
                  alignment: Alignment.centerRight,
                  child: Text('Total  ₹236.00',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              if (b.id == 'payment')
                const Text('Status: PAID (Cash)',
                    style: TextStyle(fontSize: 12, color: Colors.green)),
              if (b.id == 'notes')
                const Text('Notes: —', style: TextStyle(fontSize: 11)),
              if (b.id == 'footer')
                Text(
                  footer.isEmpty ? 'Thank you for your business!' : footer,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 10, color: Colors.black45),
                ),
              const SizedBox(height: 6),
            ],
          ],
        ),
      ),
    );
  }
}

/// Loads saved layout for invoice detail rendering.
Future<Map<String, dynamic>> loadInvoiceLayout() async {
  final raw = await DatabaseService.instance.getSetting('invoice_layout_json');
  final paper =
      await DatabaseService.instance.getSetting('invoice_paper') ?? 'A4';
  final brand =
      await DatabaseService.instance.getSetting('brand_name') ?? 'OrbitBills';
  final footer =
      await DatabaseService.instance.getSetting('footer_note') ?? '';
  List blocks = [];
  if (raw != null && raw.isNotEmpty) {
    try {
      blocks = jsonDecode(raw) as List;
    } catch (_) {}
  }
  return {
    'paper': paper,
    'brand': brand,
    'footer': footer,
    'blocks': blocks,
  };
}
