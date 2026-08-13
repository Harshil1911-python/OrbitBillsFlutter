import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/extra_models.dart';
import '../models/invoice.dart';
import '../models/product.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../utils/constants.dart';
import 'backup_screen.dart';
import 'charts_screen.dart';
import 'invoice_layout_screen.dart';

/// Hub for: Cash shifts, Drawings, UPI, Coupons, Quotes, Returns, Price lists, Backup
class MoreModulesScreen extends StatelessWidget {
  const MoreModulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _Tile('Cash box / Shift', Icons.point_of_sale, () => _open(context, const CashBoxScreen())),
      _Tile('Coupons', Icons.local_offer, () => _open(context, const CouponsScreen())),
      _Tile('Quotations', Icons.request_quote, () => _open(context, const QuotationsScreen())),
      _Tile('Returns', Icons.assignment_return, () => _open(context, const ReturnsScreen())),
      _Tile('Price lists', Icons.price_change, () => _open(context, const PriceListsScreen())),
      _Tile('UPI accounts', Icons.account_balance_wallet, () => _open(context, const UpiScreen())),
      _Tile('Backup / Restore', Icons.backup, () => _open(context, const BackupScreen())),
      _Tile('Analytics / Charts', Icons.bar_chart, () => _open(context, const ChartsScreen())),
      _Tile('Invoice layout', Icons.design_services, () => _open(context, const InvoiceLayoutScreen())),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('More modules')),
      body: ListView.separated(
        itemCount: tiles.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (_, i) {
          final t = tiles[i];
          return ListTile(
            leading: Icon(t.icon, color: const Color(AppConstants.brandColorValue)),
            title: Text(t.label),
            trailing: const Icon(Icons.chevron_right),
            onTap: t.onTap,
          );
        },
      ),
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }
}

class _Tile {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  _Tile(this.label, this.icon, this.onTap);
}

// ---------- Cash box ----------
class CashBoxScreen extends StatefulWidget {
  const CashBoxScreen({super.key});
  @override
  State<CashBoxScreen> createState() => _CashBoxScreenState();
}

class _CashBoxScreenState extends State<CashBoxScreen> {
  Map<String, dynamic>? _box;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final b = await DatabaseService.instance.getCashbox();
    if (mounted) setState(() { _box = b; _loading = false; });
  }

  Future<void> _openShift() async {
    final auth = context.read<AuthService>();
    await DatabaseService.instance.openShift(
      email: auth.user?.email ?? '',
      name: auth.user?.name ?? '',
    );
    _load();
  }

  Future<void> _closeShift() async {
    final open = _box?['openShift'] as CashShift?;
    if (open?.id == null) return;
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Close shift'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Counted cash'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Close')),
        ],
      ),
    );
    if (ok != true) return;
    final res = await DatabaseService.instance
        .closeShift(open!.id!, double.tryParse(ctrl.text) ?? 0);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Variance: ${AppConstants.currency}${res['variance']}')));
      _load();
    }
  }

  Future<void> _addDrawing() async {
    final amt = TextEditingController();
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Owner drawing'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: amt, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount')),
            TextField(controller: reason, decoration: const InputDecoration(labelText: 'Reason')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok != true) return;
    final auth = context.read<AuthService>();
    await DatabaseService.instance.addDrawing(Drawing(
      amount: double.tryParse(amt.text) ?? 0,
      reason: reason.text,
      userEmail: auth.user?.email ?? '',
      userName: auth.user?.name ?? '',
    ));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final open = _box?['openShift'] as CashShift?;
    return Scaffold(
      appBar: AppBar(title: const Text('Cash box')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(open == null ? 'No open shift' : 'Shift open · ${open.userName}',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                const SizedBox(height: 12),
                _kv('Expected cash', '${AppConstants.currency}${_box?['expectedCash']}'),
                _kv('Cash sales', '${AppConstants.currency}${_box?['cashSales']}'),
                _kv('UPI sales', '${AppConstants.currency}${_box?['upiSales']}'),
                _kv('Card sales', '${AppConstants.currency}${_box?['cardSales']}'),
                _kv('Drawings', '${AppConstants.currency}${_box?['drawingsTotal']}'),
                const SizedBox(height: 16),
                if (open == null)
                  FilledButton(onPressed: _openShift, child: const Text('Open shift'))
                else ...[
                  FilledButton(onPressed: _closeShift, child: const Text('Close shift')),
                  const SizedBox(height: 8),
                  OutlinedButton(onPressed: _addDrawing, child: const Text('Add drawing')),
                ],
              ],
            ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(k, style: const TextStyle(color: Colors.black54)),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      );
}

// ---------- Coupons ----------
class CouponsScreen extends StatefulWidget {
  const CouponsScreen({super.key});
  @override
  State<CouponsScreen> createState() => _CouponsScreenState();
}

class _CouponsScreenState extends State<CouponsScreen> {
  List<Coupon> _items = [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await DatabaseService.instance.getCoupons();
    if (mounted) setState(() => _items = list);
  }

  Future<void> _add() async {
    final code = TextEditingController();
    final value = TextEditingController(text: '10');
    String type = 'pct';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setL) => AlertDialog(
          title: const Text('New coupon'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: code, decoration: const InputDecoration(labelText: 'Code')),
              TextField(controller: value, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Value')),
              DropdownButtonFormField<String>(
                value: type,
                items: const [
                  DropdownMenuItem(value: 'pct', child: Text('% off')),
                  DropdownMenuItem(value: 'flat', child: Text('Flat ₹')),
                ],
                onChanged: (v) => setL(() => type = v ?? 'pct'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (ok != true || code.text.trim().isEmpty) return;
    await DatabaseService.instance.insertCoupon(Coupon(
      code: code.text.trim(),
      value: double.tryParse(value.text) ?? 0,
      discountType: type,
    ));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Coupons')),
      floatingActionButton: FloatingActionButton(onPressed: _add, child: const Icon(Icons.add)),
      body: ListView.builder(
        itemCount: _items.length,
        itemBuilder: (_, i) {
          final c = _items[i];
          return ListTile(
            title: Text(c.code),
            subtitle: Text(c.discountType == 'pct' ? '${c.value}% off' : '₹${c.value} off · used ${c.usedCount}'),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (c.id != null) {
                  await DatabaseService.instance.deleteCoupon(c.id!);
                  _load();
                }
              },
            ),
          );
        },
      ),
    );
  }
}

// ---------- Quotations ----------
class QuotationsScreen extends StatefulWidget {
  const QuotationsScreen({super.key});
  @override
  State<QuotationsScreen> createState() => _QuotationsScreenState();
}

class _QuotationsScreenState extends State<QuotationsScreen> {
  List<Quotation> _items = [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await DatabaseService.instance.getQuotations();
    if (mounted) setState(() => _items = list);
  }

  Future<void> _convert(Quotation q) async {
    if (q.id == null) return;
    final res = await DatabaseService.instance.convertQuotation(q.id!);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(res['ok'] == true
            ? 'Converted → ${res['invoiceNumber']}'
            : '${res['error']}')));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quotations')),
      body: _items.isEmpty
          ? const Center(child: Text('No quotations. Create from Billing → Quote'))
          : ListView.builder(
              itemCount: _items.length,
              itemBuilder: (_, i) {
                final q = _items[i];
                return ListTile(
                  title: Text(q.quoteNumber),
                  subtitle: Text('${q.clientName.isEmpty ? "Walk-in" : q.clientName} · ${q.status}'),
                  trailing: Text('${AppConstants.currency}${q.total.toStringAsFixed(2)}'),
                  onTap: q.status == 'draft' ? () => _convert(q) : null,
                  onLongPress: () async {
                    if (q.id != null) {
                      await DatabaseService.instance.deleteQuotation(q.id!);
                      _load();
                    }
                  },
                );
              },
            ),
    );
  }
}

// ---------- Returns ----------
class ReturnsScreen extends StatefulWidget {
  const ReturnsScreen({super.key});
  @override
  State<ReturnsScreen> createState() => _ReturnsScreenState();
}

class _ReturnsScreenState extends State<ReturnsScreen> {
  List<ReturnRecord> _items = [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await DatabaseService.instance.getReturns();
    if (mounted) setState(() => _items = list);
  }

  Future<void> _newReturn() async {
    final products = await DatabaseService.instance.getProducts();
    if (products.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('No products')));
      }
      return;
    }
    Product? selected = products.first;
    final qty = TextEditingController(text: '1');
    bool restock = true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setL) => AlertDialog(
          title: const Text('New return'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<Product>(
                value: selected,
                items: products
                    .map((p) => DropdownMenuItem(value: p, child: Text(p.name)))
                    .toList(),
                onChanged: (v) => setL(() => selected = v),
              ),
              TextField(controller: qty, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Qty')),
              SwitchListTile(
                title: const Text('Restock'),
                value: restock,
                onChanged: (v) => setL(() => restock = v),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (ok != true || selected == null) return;
    await DatabaseService.instance.createReturn(
      items: [
        InvoiceItem(
          productId: selected!.id,
          name: selected!.name,
          qty: double.tryParse(qty.text) ?? 1,
          price: selected!.price,
          unit: selected!.unit,
        )
      ],
      restock: restock,
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Returns')),
      floatingActionButton: FloatingActionButton(onPressed: _newReturn, child: const Icon(Icons.add)),
      body: ListView.builder(
        itemCount: _items.length,
        itemBuilder: (_, i) {
          final r = _items[i];
          return ListTile(
            title: Text(r.returnNumber),
            subtitle: Text(r.clientName.isEmpty ? 'Walk-in' : r.clientName),
            trailing: Text('${AppConstants.currency}${r.total.toStringAsFixed(2)}'),
          );
        },
      ),
    );
  }
}

// ---------- Price lists ----------
class PriceListsScreen extends StatefulWidget {
  const PriceListsScreen({super.key});
  @override
  State<PriceListsScreen> createState() => _PriceListsScreenState();
}

class _PriceListsScreenState extends State<PriceListsScreen> {
  List<PriceList> _items = [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await DatabaseService.instance.getPriceLists();
    if (mounted) setState(() => _items = list);
  }

  Future<void> _add() async {
    final name = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New price list'),
        content: TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    await DatabaseService.instance.insertPriceList(PriceList(name: name.text.trim()));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Price lists')),
      floatingActionButton: FloatingActionButton(onPressed: _add, child: const Icon(Icons.add)),
      body: ListView.builder(
        itemCount: _items.length,
        itemBuilder: (_, i) {
          final p = _items[i];
          return ListTile(
            title: Text(p.name),
            subtitle: Text(p.notes.isEmpty ? 'Tap & hold to delete' : p.notes),
            onLongPress: () async {
              if (p.id != null) {
                await DatabaseService.instance.deletePriceList(p.id!);
                _load();
              }
            },
          );
        },
      ),
    );
  }
}

// ---------- UPI ----------
class UpiScreen extends StatefulWidget {
  const UpiScreen({super.key});
  @override
  State<UpiScreen> createState() => _UpiScreenState();
}

class _UpiScreenState extends State<UpiScreen> {
  List<UpiAccount> _items = [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await DatabaseService.instance.getUpiAccounts();
    if (mounted) setState(() => _items = list);
  }

  Future<void> _add() async {
    final name = TextEditingController();
    final upi = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('UPI account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
            TextField(controller: upi, decoration: const InputDecoration(labelText: 'UPI ID')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    await DatabaseService.instance.insertUpi(UpiAccount(name: name.text.trim(), upiId: upi.text.trim()));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('UPI accounts')),
      floatingActionButton: FloatingActionButton(onPressed: _add, child: const Icon(Icons.add)),
      body: ListView.builder(
        itemCount: _items.length,
        itemBuilder: (_, i) {
          final a = _items[i];
          return ListTile(
            title: Text(a.name),
            subtitle: Text(a.upiId),
            onLongPress: () async {
              if (a.id != null) {
                await DatabaseService.instance.deleteUpi(a.id!);
                _load();
              }
            },
          );
        },
      ),
    );
  }
}
