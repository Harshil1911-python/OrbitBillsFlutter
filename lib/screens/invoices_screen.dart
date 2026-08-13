import 'package:flutter/material.dart';

import '../models/invoice.dart';
import '../services/database_service.dart';
import '../utils/constants.dart';
import 'invoice_layout_screen.dart';

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  List<Invoice> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await DatabaseService.instance.getInvoices();
    if (mounted) {
      setState(() {
        _items = list;
        _loading = false;
      });
    }
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'paid':
        return Colors.green;
      case 'partial':
        return Colors.orange;
      default:
        return Colors.redAccent;
    }
  }

  Future<void> _markPaid(Invoice inv) async {
    if (inv.id == null || inv.status == 'paid') return;
    await DatabaseService.instance.markInvoicePaid(inv.id!);
    _load();
  }

  Future<void> _showDetail(Invoice inv) async {
    final layout = await loadInvoiceLayout();
    final paper = layout['paper'] as String? ?? 'A4';
    final brand = layout['brand'] as String? ?? 'OrbitBills';
    final footer = layout['footer'] as String? ?? '';
    final blocks = (layout['blocks'] as List?) ?? [];
    final visibleIds = <String>{};
    if (blocks.isEmpty) {
      visibleIds.addAll([
        'header',
        'invoice_meta',
        'client',
        'items_table',
        'totals',
        'payment',
        'notes',
        'footer'
      ]);
    } else {
      for (final b in blocks) {
        if (b is Map && (b['visible'] as bool? ?? true)) {
          visibleIds.add(b['id'] as String? ?? '');
        }
      }
    }

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (_, controller) {
          final maxW = paper == 'thermal_58'
              ? 240.0
              : paper == 'thermal_80'
                  ? 300.0
                  : double.infinity;
          return ListView(
            controller: controller,
            padding: const EdgeInsets.all(16),
            children: [
              Align(
                alignment: Alignment.center,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxW),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (visibleIds.contains('header'))
                        Text(brand,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                      if (visibleIds.contains('invoice_meta')) ...[
                        const SizedBox(height: 6),
                        Text(inv.invoiceNumber,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(
                          inv.createdAt?.substring(0, 10) ?? '',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.black54),
                        ),
                      ],
                      if (visibleIds.contains('client')) ...[
                        const SizedBox(height: 8),
                        Text(
                          inv.clientName.isEmpty
                              ? 'Walk-in customer'
                              : inv.clientName,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                      if (visibleIds.contains('items_table')) ...[
                        const Divider(),
                        const Row(
                          children: [
                            Expanded(
                                flex: 4,
                                child: Text('Item',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12))),
                            Expanded(
                                child: Text('Qty',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12))),
                            Expanded(
                                flex: 2,
                                child: Text('Amt',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12))),
                          ],
                        ),
                        ...inv.items.map((it) => Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                children: [
                                  Expanded(
                                      flex: 4,
                                      child: Text(it.name,
                                          style:
                                              const TextStyle(fontSize: 12))),
                                  Expanded(
                                      child: Text(
                                          it.qty.toStringAsFixed(
                                              it.qty == it.qty.roundToDouble()
                                                  ? 0
                                                  : 2),
                                          textAlign: TextAlign.right,
                                          style:
                                              const TextStyle(fontSize: 12))),
                                  Expanded(
                                      flex: 2,
                                      child: Text(
                                          (it.lineTotal + it.lineTax)
                                              .toStringAsFixed(2),
                                          textAlign: TextAlign.right,
                                          style:
                                              const TextStyle(fontSize: 12))),
                                ],
                              ),
                            )),
                        const Divider(),
                      ],
                      if (visibleIds.contains('totals')) ...[
                        _line('Subtotal', inv.subtotal),
                        if (inv.discount > 0) _line('Discount', -inv.discount),
                        _line('Tax', inv.taxAmount),
                        _line('Total', inv.total, bold: true),
                      ],
                      if (visibleIds.contains('payment')) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Status: ${inv.status.toUpperCase()} · Paid ${AppConstants.currency}${inv.amountPaid.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: _statusColor(inv.status),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      if (visibleIds.contains('notes') &&
                          inv.notes.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text('Notes: ${inv.notes}',
                            style: const TextStyle(fontSize: 12)),
                      ],
                      if (visibleIds.contains('footer')) ...[
                        const SizedBox(height: 12),
                        Text(
                          footer.isEmpty
                              ? 'Thank you for your business!'
                              : footer,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 11, color: Colors.black45),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (inv.status != 'paid') ...[
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _markPaid(inv);
                  },
                  child: const Text('Mark as paid'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _line(String label, double value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(
            '${AppConstants.currency}${value.toStringAsFixed(2)}',
            style: TextStyle(
                fontWeight: bold ? FontWeight.bold : FontWeight.normal),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Invoices'),
        actions: [
          IconButton(
            tooltip: 'Layout',
            icon: const Icon(Icons.design_services),
            onPressed: () =>
                Navigator.pushNamed(context, '/invoice_layout'),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(child: Text('No invoices yet'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    itemCount: _items.length,
                    itemBuilder: (_, i) {
                      final inv = _items[i];
                      return ListTile(
                        title: Text(inv.invoiceNumber),
                        subtitle: Text(
                            '${inv.clientName.isEmpty ? "Walk-in" : inv.clientName} · ${inv.createdAt?.substring(0, 10) ?? ""}'),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${AppConstants.currency}${inv.total.toStringAsFixed(2)}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(inv.status.toUpperCase(),
                                style: TextStyle(
                                    fontSize: 11,
                                    color: _statusColor(inv.status),
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                        onTap: () => _showDetail(inv),
                      );
                    },
                  ),
                ),
    );
  }
}
