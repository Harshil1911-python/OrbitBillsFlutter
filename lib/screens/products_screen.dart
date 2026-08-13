import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/database_service.dart';
import '../utils/constants.dart';
import '../models/variant.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  List<Product> _items = [];
  bool _loading = true;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list =
        await DatabaseService.instance.getProducts(search: _search.text);
    if (mounted) {
      setState(() {
        _items = list;
        _loading = false;
      });
    }
  }

  Future<void> _edit([Product? existing]) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final price = TextEditingController(
        text: existing != null ? existing.price.toString() : '');
    final stock = TextEditingController(
        text: existing != null ? existing.stock.toString() : '0');
    final sku = TextEditingController(text: existing?.sku ?? '');
    final unit = TextEditingController(text: existing?.unit ?? 'pcs');
    final hsn = TextEditingController(text: existing?.hsnCode ?? '');
    final taxSlabs = await DatabaseService.instance.getTaxSlabs();
    int? taxSlabId = existing?.taxSlabId ??
        (taxSlabs.isNotEmpty
            ? taxSlabs.firstWhere((t) => t['is_default'] == 1,
                orElse: () => taxSlabs[2])['id'] as int?
            : null);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(existing == null ? 'Add product' : 'Edit product'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Name *')),
                TextField(
                    controller: price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Price')),
                TextField(
                    controller: stock,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Stock')),
                TextField(
                    controller: unit,
                    decoration: const InputDecoration(labelText: 'Unit')),
                TextField(
                    controller: sku,
                    decoration: const InputDecoration(labelText: 'SKU')),
                TextField(
                    controller: hsn,
                    decoration: const InputDecoration(labelText: 'HSN code')),
                const SizedBox(height: 8),
                DropdownButtonFormField<int?>(
                  value: taxSlabId,
                  decoration: const InputDecoration(labelText: 'Tax slab'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('None')),
                    ...taxSlabs.map((t) => DropdownMenuItem(
                          value: t['id'] as int,
                          child: Text(
                              '${t['name']} (${t['percentage']}%)'),
                        )),
                  ],
                  onChanged: (v) => setLocal(() => taxSlabId = v),
                ),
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
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;

    final p = Product(
      id: existing?.id,
      name: name.text.trim(),
      price: double.tryParse(price.text) ?? 0,
      stock: double.tryParse(stock.text) ?? 0,
      unit: unit.text.trim().isEmpty ? 'pcs' : unit.text.trim(),
      sku: sku.text.trim(),
      hsnCode: hsn.text.trim(),
      taxSlabId: taxSlabId,
      costPrice: existing?.costPrice ?? 0,
      brand: existing?.brand ?? '',
      category: existing?.category ?? '',
    );
    if (existing == null) {
      await DatabaseService.instance.insertProduct(p);
    } else {
      await DatabaseService.instance.updateProduct(p);
    }
    _load();
  }

  Future<void> _delete(Product p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text(p.name),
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
    if (ok == true && p.id != null) {
      await DatabaseService.instance.deleteProduct(p.id!);
      _load();
    }
  }


  Future<void> _manageVariants(Product p) async {
    if (p.id == null) return;
    final list = await DatabaseService.instance.getVariants(p.id!);
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setL) {
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Text('Variants · ${p.name}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: () async {
                      final name = TextEditingController();
                      final stock = TextEditingController(text: '0');
                      final price = TextEditingController(text: p.price.toString());
                      final ok = await showDialog<bool>(
                        context: ctx,
                        builder: (d) => AlertDialog(
                          title: const Text('Add variant'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
                              TextField(controller: stock, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stock')),
                              TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Price')),
                            ],
                          ),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
                            FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Save')),
                          ],
                        ),
                      );
                      if (ok == true && name.text.trim().isNotEmpty) {
                        await DatabaseService.instance.insertVariant(ProductVariant(
                          productId: p.id!,
                          name: name.text.trim(),
                          stock: double.tryParse(stock.text) ?? 0,
                          price: double.tryParse(price.text),
                        ));
                        Navigator.pop(ctx);
                        _manageVariants(p);
                      }
                    },
                  ),
                ),
                if (list.isEmpty)
                  const Padding(padding: EdgeInsets.all(16), child: Text('No variants'))
                else
                  ...list.map((v) => ListTile(
                        title: Text(v.name),
                        subtitle: Text('Stock ${v.stock} · ₹${(v.price ?? p.price).toStringAsFixed(2)}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            if (v.id != null) {
                              await DatabaseService.instance.deleteVariant(v.id!);
                              Navigator.pop(ctx);
                              _manageVariants(p);
                            }
                          },
                        ),
                      )),
                const SizedBox(height: 12),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Products')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _edit(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _search,
              decoration: InputDecoration(
                hintText: 'Search products…',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _search.clear();
                    _load();
                  },
                ),
              ),
              onSubmitted: (_) => _load(),
              onChanged: (_) => _load(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _items.isEmpty
                    ? const Center(child: Text('No products yet'))
                    : ListView.builder(
                        itemCount: _items.length,
                        itemBuilder: (_, i) {
                          final p = _items[i];
                          return ListTile(
                            title: Text(p.name),
                            subtitle: Text(
                                'Stock: ${p.stock} ${p.unit} · SKU: ${p.sku.isEmpty ? "—" : p.sku}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${AppConstants.currency}${p.price.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600, fontSize: 15),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.tune, size: 20),
                                  tooltip: 'Variants',
                                  onPressed: () => _manageVariants(p),
                                ),
                              ],
                            ),
                            onTap: () => _edit(p),
                            onLongPress: () => _delete(p),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
