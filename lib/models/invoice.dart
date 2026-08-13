class InvoiceItem {
  final int? productId;
  final int? variantId;
  final String name;
  final double qty;
  final double price;
  final double taxPercent;
  final String unit;

  InvoiceItem({
    this.productId,
    this.variantId,
    required this.name,
    this.qty = 1,
    this.price = 0,
    this.taxPercent = 0,
    this.unit = 'pcs',
  });

  double get lineTotal => qty * price;
  double get lineTax => lineTotal * (taxPercent / 100);

  Map<String, dynamic> toMap() => {
        'product_id': productId,
        'variant_id': variantId,
        'name': name,
        'qty': qty,
        'price': price,
        'tax_percent': taxPercent,
        'unit': unit,
      };

  factory InvoiceItem.fromMap(Map<String, dynamic> m) => InvoiceItem(
        productId: m['product_id'] as int?,
        variantId: m['variant_id'] as int?,
        name: m['name'] as String? ?? '',
        qty: (m['qty'] as num?)?.toDouble() ?? 1,
        price: (m['price'] as num?)?.toDouble() ?? 0,
        taxPercent: (m['tax_percent'] as num?)?.toDouble() ?? 0,
        unit: m['unit'] as String? ?? 'pcs',
      );
}

class Invoice {
  final int? id;
  final String invoiceNumber;
  final int? clientId;
  final String clientName;
  final double subtotal;
  final double discount;
  final double taxAmount;
  final double total;
  final double creditApplied;
  final String status; // unpaid | partial | paid
  final String notes;
  final double amountPaid;
  final String? dueDate;
  final List<InvoiceItem> items;
  final String? createdAt;

  Invoice({
    this.id,
    required this.invoiceNumber,
    this.clientId,
    this.clientName = '',
    this.subtotal = 0,
    this.discount = 0,
    this.taxAmount = 0,
    this.total = 0,
    this.creditApplied = 0,
    this.status = 'unpaid',
    this.notes = '',
    this.amountPaid = 0,
    this.dueDate,
    this.items = const [],
    this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'invoice_number': invoiceNumber,
        'client_id': clientId,
        'client_name': clientName,
        'subtotal': subtotal,
        'discount': discount,
        'tax_amount': taxAmount,
        'total': total,
        'credit_applied': creditApplied,
        'status': status,
        'notes': notes,
        'amount_paid': amountPaid,
        'due_date': dueDate,
        'items_json': encodeItems(),
        'created_at': createdAt ?? DateTime.now().toIso8601String(),
      };

  /// Store items as a simple JSON-like string for SQLite (no extra package required)
  String encodeItems() {
    final buf = StringBuffer('[');
    for (var i = 0; i < items.length; i++) {
      final it = items[i];
      if (i > 0) buf.write(',');
      buf.write(
          '{"product_id":${it.productId},"variant_id":${it.variantId},"name":"${_esc(it.name)}","qty":${it.qty},"price":${it.price},"tax_percent":${it.taxPercent},"unit":"${_esc(it.unit)}"}');
    }
    buf.write(']');
    return buf.toString();
  }

  static String _esc(String s) =>
      s.replaceAll('\\', '\\\\').replaceAll('"', '\\"');

  static List<InvoiceItem> decodeItems(String? raw) {
    if (raw == null || raw.isEmpty || raw == '[]') return [];
    final result = <InvoiceItem>[];
    final re = RegExp(
        r'\{"product_id":(null|\d+),"variant_id":(null|\d+),"name":"((?:\\.|[^"\\])*)","qty":([\d.]+),"price":([\d.]+),"tax_percent":([\d.]+),"unit":"((?:\\.|[^"\\])*)"\}');
    for (final m in re.allMatches(raw)) {
      result.add(InvoiceItem(
        productId: m.group(1) == 'null' ? null : int.tryParse(m.group(1)!),
        variantId: m.group(2) == 'null' ? null : int.tryParse(m.group(2)!),
        name: m.group(3)!.replaceAll(r'\"', '"').replaceAll(r'\\', '\\'),
        qty: double.tryParse(m.group(4)!) ?? 1,
        price: double.tryParse(m.group(5)!) ?? 0,
        taxPercent: double.tryParse(m.group(6)!) ?? 0,
        unit: m.group(7)!.replaceAll(r'\"', '"').replaceAll(r'\\', '\\'),
      ));
    }
    // Fallback for old format without variant_id
    if (result.isEmpty) {
      final reOld = RegExp(
          r'\{"product_id":(null|\d+),"name":"((?:\\.|[^"\\])*)","qty":([\d.]+),"price":([\d.]+),"tax_percent":([\d.]+),"unit":"((?:\\.|[^"\\])*)"\}');
      for (final m in reOld.allMatches(raw)) {
        result.add(InvoiceItem(
          productId: m.group(1) == 'null' ? null : int.tryParse(m.group(1)!),
          name: m.group(2)!.replaceAll(r'\"', '"').replaceAll(r'\\', '\\'),
          qty: double.tryParse(m.group(3)!) ?? 1,
          price: double.tryParse(m.group(4)!) ?? 0,
          taxPercent: double.tryParse(m.group(5)!) ?? 0,
          unit: m.group(6)!.replaceAll(r'\"', '"').replaceAll(r'\\', '\\'),
        ));
      }
    }
    return result;
  }

  factory Invoice.fromMap(Map<String, dynamic> m) => Invoice(
        id: m['id'] as int?,
        invoiceNumber: m['invoice_number'] as String? ?? '',
        clientId: m['client_id'] as int?,
        clientName: m['client_name'] as String? ?? '',
        subtotal: (m['subtotal'] as num?)?.toDouble() ?? 0,
        discount: (m['discount'] as num?)?.toDouble() ?? 0,
        taxAmount: (m['tax_amount'] as num?)?.toDouble() ?? 0,
        total: (m['total'] as num?)?.toDouble() ?? 0,
        creditApplied: (m['credit_applied'] as num?)?.toDouble() ?? 0,
        status: m['status'] as String? ?? 'unpaid',
        notes: m['notes'] as String? ?? '',
        amountPaid: (m['amount_paid'] as num?)?.toDouble() ?? 0,
        dueDate: m['due_date'] as String?,
        items: decodeItems(m['items_json'] as String?),
        createdAt: m['created_at'] as String?,
      );

  static Map<String, double> calcTotals(
      List<InvoiceItem> items, double discount, double creditApplied) {
    double subtotal = 0, tax = 0;
    for (final it in items) {
      subtotal += it.lineTotal;
      tax += it.lineTax;
    }
    final total = (subtotal + tax - discount - creditApplied).clamp(0.0, double.infinity);
    return {
      'subtotal': double.parse(subtotal.toStringAsFixed(2)),
      'tax_amount': double.parse(tax.toStringAsFixed(2)),
      'total': double.parse(total.toStringAsFixed(2)),
      'discount': discount,
      'credit_applied': creditApplied,
    };
  }
}
