import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../models/client.dart';
import '../models/invoice.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../utils/constants.dart';
import '../models/extra_models.dart';
import '../models/variant.dart';

class _CartLine {
  final Product product;
  double qty;
  double price;
  double taxPercent;
  final int? variantId;
  final String? displayName;

  _CartLine({
    required this.product,
    this.qty = 1,
    required this.price,
    this.taxPercent = 0,
    this.variantId,
    this.displayName,
  });

  InvoiceItem toItem() => InvoiceItem(
        productId: product.id,
        variantId: variantId,
        name: displayName ?? product.name,
        qty: qty,
        price: price,
        taxPercent: taxPercent,
        unit: product.unit,
      );
}

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  List<Product> _products = [];
  List<Client> _clients = [];
  final List<_CartLine> _cart = [];
  Client? _client;
  double _discount = 0;
  bool _loading = true;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final products =
        await DatabaseService.instance.getProducts(search: _search.text);
    final clients = await DatabaseService.instance.getClients();
    if (mounted) {
      setState(() {
        _products = products;
        _clients = clients;
        _loading = false;
      });
    }
  }

  Future<void> _addProduct(Product p) async {
    final tax = await DatabaseService.instance.taxPercentForSlab(p.taxSlabId);
    final variants = p.id != null
        ? await DatabaseService.instance.getVariants(p.id!)
        : <ProductVariant>[];

    ProductVariant? chosenVariant;
    if (variants.isNotEmpty) {
      chosenVariant = await showDialog<ProductVariant>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: Text('Variant · ${p.name}'),
          children: [
            for (final v in variants)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, v),
                child: Text('${v.name} · stock ${v.stock} · ₹${(v.price ?? p.price).toStringAsFixed(2)}'),
              ),
          ],
        ),
      );
      if (chosenVariant == null) return;
    }

    double qty = 1;
    if (DatabaseService.instance.isWeightUnit(p.unit)) {
      final ctrl = TextEditingController(text: '1');
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Qty (${p.unit})'),
          content: TextField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: 'Amount in ${p.unit}'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
          ],
        ),
      );
      if (ok != true) return;
      qty = double.tryParse(ctrl.text) ?? 1;
    }

    final price = chosenVariant?.price ?? p.price;
    final name = chosenVariant != null ? '${p.name} (${chosenVariant.name})' : p.name;
    setState(() {
      _cart.add(_CartLine(
        product: p,
        qty: qty,
        price: price,
        taxPercent: tax,
        variantId: chosenVariant?.id,
        displayName: name,
      ));
    });
  }

  Future<void> _holdBill() async {
    if (_cart.isEmpty) return;
    final cartJson = Invoice(invoiceNumber: 'HOLD', items: _cart.map((c) => c.toItem()).toList()).encodeItems();
    await DatabaseService.instance.holdBill(HeldBill(
      label: 'Held ${DateTime.now().toString().substring(11, 16)}',
      clientId: _client?.id,
      clientName: _client?.name ?? '',
      cartJson: cartJson,
      discount: _discount,
    ));
    setState(() { _cart.clear(); _discount = 0; });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bill held')));
    }
  }

  Future<void> _saveQuote() async {
    if (_cart.isEmpty) return;
    final items = _cart.map((c) => c.toItem()).toList();
    final totals = Invoice.calcTotals(items, _discount, 0);
    final qn = 'QT-${DateTime.now().millisecondsSinceEpoch}';
    await DatabaseService.instance.insertQuotation(Quotation(
      quoteNumber: qn,
      clientId: _client?.id,
      clientName: _client?.name ?? '',
      subtotal: totals['subtotal']!,
      discount: totals['discount']!,
      taxAmount: totals['tax_amount']!,
      total: totals['total']!,
      itemsJson: Invoice(invoiceNumber: qn, items: items).encodeItems(),
    ));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Quote $qn saved')));
    }
  }

  Map<String, double> get _totals {
    final items = _cart.map((c) => c.toItem()).toList();
    return Invoice.calcTotals(items, _discount, 0);
  }

  Future<void> _checkout({required String payMethod}) async {
    if (_cart.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Cart is empty')));
      return;
    }
    final totals = _totals;
    final payments = [
      {'amount': totals['total'], 'method': payMethod},
    ];
    final res = await DatabaseService.instance.checkout(
      items: _cart.map((c) => c.toItem()).toList(),
      clientId: _client?.id,
      clientName: _client?.name ?? 'Walk-in',
      discount: _discount,
      payments: payments,
    );
    if (!mounted) return;
    if (res['ok'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['error']?.toString() ?? 'Failed')));
      return;
    }
    setState(() {
      _cart.clear();
      _discount = 0;
      _client = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
          'Invoice ${res['invoiceNumber']} · ${AppConstants.currency}${res['total']} · ${res['status']}'),
    ));
    _load();
  }

  Future<void> _pickClient() async {
    final selected = await showModalBottomSheet<Client>(
      context: context,
      builder: (ctx) => ListView(
        children: [
          const ListTile(title: Text('Select client', style: TextStyle(fontWeight: FontWeight.bold))),
          ListTile(
            title: const Text('Walk-in'),
            onTap: () => Navigator.pop(ctx, null),
          ),
          ..._clients.map((c) => ListTile(
                title: Text(c.name),
                subtitle: Text(c.phone),
                onTap: () => Navigator.pop(ctx, c),
              )),
        ],
      ),
    );
    setState(() => _client = selected);
  }

  Future<void> _logout() async {
    await context.read<AuthService>().logout();
    if (mounted) Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    final totals = _totals;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Billing POS'),
        actions: [
          IconButton(
            icon: const Icon(Icons.dashboard),
            tooltip: 'Admin',
            onPressed: () => Navigator.pushNamed(context, '/admin'),
          ),
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
        ],
      ),
      body: Column(
        children: [
          // Cart summary bar
          Material(
            color: const Color(AppConstants.brandColorValue),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickClient,
                      child: Text(
                        _client?.name ?? 'Walk-in customer',
                        style: const TextStyle(color: Colors.white, fontSize: 15),
                      ),
                    ),
                  ),
                  Text(
                    '${AppConstants.currency}${totals['total']!.toStringAsFixed(2)}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18),
                  ),
                ],
              ),
            ),
          ),
          // Search
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              controller: _search,
              decoration: const InputDecoration(
                hintText: 'Search products…',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => _load(),
            ),
          ),
          // Product grid + cart
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : GridView.builder(
                          padding: const EdgeInsets.all(8),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 1.3,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                          itemCount: _products.length,
                          itemBuilder: (_, i) {
                            final p = _products[i];
                            return InkWell(
                              onTap: () => _addProduct(p),
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(p.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600)),
                                      const SizedBox(height: 4),
                                      Text(
                                          '${AppConstants.currency}${p.price.toStringAsFixed(2)}',
                                          style: const TextStyle(
                                              color: Color(AppConstants
                                                  .brandColorValue))),
                                      Text('Stock: ${p.stock} ${p.unit}',
                                          style: const TextStyle(
                                              fontSize: 11,
                                              color: Colors.black54)),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                // Cart panel
                Container(
                  width: 160,
                  decoration: BoxDecoration(
                    border: Border(left: BorderSide(color: Colors.grey.shade300)),
                  ),
                  child: Column(
                    children: [
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: Text('Cart',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      Expanded(
                        child: _cart.isEmpty
                            ? const Center(
                                child: Text('Empty',
                                    style: TextStyle(color: Colors.black38)))
                            : ListView.builder(
                                itemCount: _cart.length,
                                itemBuilder: (_, i) {
                                  final c = _cart[i];
                                  return ListTile(
                                    dense: true,
                                    title: Text(c.displayName ?? c.product.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 13)),
                                    subtitle: Text(
                                        '${c.qty} × ${c.price.toStringAsFixed(0)}'),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.remove_circle_outline,
                                          size: 18),
                                      onPressed: () {
                                        setState(() {
                                          if (c.qty > 1) {
                                            c.qty -= 1;
                                          } else {
                                            _cart.removeAt(i);
                                          }
                                        });
                                      },
                                    ),
                                  );
                                },
                              ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          children: [
                            Text(
                                'Tax: ${AppConstants.currency}${totals['tax_amount']!.toStringAsFixed(2)}',
                                style: const TextStyle(fontSize: 12)),
                            const SizedBox(height: 6),
                            FilledButton(
                              onPressed: _cart.isEmpty
                                  ? null
                                  : () => _checkout(payMethod: 'cash'),
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    const Color(AppConstants.brandColorValue),
                                minimumSize: const Size.fromHeight(36),
                              ),
                              child: const Text('Cash'),
                            ),
                            const SizedBox(height: 4),
                            OutlinedButton(
                              onPressed: _cart.isEmpty
                                  ? null
                                  : () => _checkout(payMethod: 'upi'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(36),
                              ),
                              child: const Text('UPI'),
                            ),
                            const SizedBox(height: 4),
                            OutlinedButton(
                              onPressed: _cart.isEmpty ? null : _holdBill,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(32),
                              ),
                              child: const Text('Hold'),
                            ),
                            const SizedBox(height: 4),
                            OutlinedButton(
                              onPressed: _cart.isEmpty ? null : _saveQuote,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(32),
                              ),
                              child: const Text('Quote'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
