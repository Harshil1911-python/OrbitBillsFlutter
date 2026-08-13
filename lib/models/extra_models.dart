class HeldBill {
  final int? id;
  final String label;
  final int? clientId;
  final String clientName;
  final String cartJson;
  final double discount;
  final String notes;
  final String? createdAt;

  HeldBill({
    this.id,
    this.label = '',
    this.clientId,
    this.clientName = '',
    this.cartJson = '[]',
    this.discount = 0,
    this.notes = '',
    this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'label': label,
        'client_id': clientId,
        'client_name': clientName,
        'cart_json': cartJson,
        'discount': discount,
        'notes': notes,
        'created_at': createdAt ?? DateTime.now().toIso8601String(),
      };

  factory HeldBill.fromMap(Map<String, dynamic> m) => HeldBill(
        id: m['id'] as int?,
        label: m['label'] as String? ?? '',
        clientId: m['client_id'] as int?,
        clientName: m['client_name'] as String? ?? '',
        cartJson: m['cart_json'] as String? ?? '[]',
        discount: (m['discount'] as num?)?.toDouble() ?? 0,
        notes: m['notes'] as String? ?? '',
        createdAt: m['created_at'] as String?,
      );
}

class CashShift {
  final int? id;
  final String userEmail;
  final String userName;
  final String openedAt;
  final String? closedAt;
  final double openingFloat;
  final double? closingCash;
  final double? expectedCash;
  final double cashSales;
  final double cardSales;
  final double upiSales;
  final double otherSales;
  final double? variance;
  final String notes;
  final String status; // open | closed

  CashShift({
    this.id,
    this.userEmail = '',
    this.userName = '',
    required this.openedAt,
    this.closedAt,
    this.openingFloat = 0,
    this.closingCash,
    this.expectedCash,
    this.cashSales = 0,
    this.cardSales = 0,
    this.upiSales = 0,
    this.otherSales = 0,
    this.variance,
    this.notes = '',
    this.status = 'open',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_email': userEmail,
        'user_name': userName,
        'opened_at': openedAt,
        'closed_at': closedAt,
        'opening_float': openingFloat,
        'closing_cash': closingCash,
        'expected_cash': expectedCash,
        'cash_sales': cashSales,
        'card_sales': cardSales,
        'upi_sales': upiSales,
        'other_sales': otherSales,
        'variance': variance,
        'notes': notes,
        'status': status,
      };

  factory CashShift.fromMap(Map<String, dynamic> m) => CashShift(
        id: m['id'] as int?,
        userEmail: m['user_email'] as String? ?? '',
        userName: m['user_name'] as String? ?? '',
        openedAt: m['opened_at'] as String? ?? '',
        closedAt: m['closed_at'] as String?,
        openingFloat: (m['opening_float'] as num?)?.toDouble() ?? 0,
        closingCash: (m['closing_cash'] as num?)?.toDouble(),
        expectedCash: (m['expected_cash'] as num?)?.toDouble(),
        cashSales: (m['cash_sales'] as num?)?.toDouble() ?? 0,
        cardSales: (m['card_sales'] as num?)?.toDouble() ?? 0,
        upiSales: (m['upi_sales'] as num?)?.toDouble() ?? 0,
        otherSales: (m['other_sales'] as num?)?.toDouble() ?? 0,
        variance: (m['variance'] as num?)?.toDouble(),
        notes: m['notes'] as String? ?? '',
        status: m['status'] as String? ?? 'open',
      );
}

class Coupon {
  final int? id;
  final String code;
  final String name;
  final String discountType; // pct | flat
  final double value;
  final double minOrder;
  final double? maxDiscount;
  final int? maxUses;
  final int usedCount;
  final int active;
  final String? expiresAt;
  final String? createdAt;

  Coupon({
    this.id,
    required this.code,
    this.name = '',
    this.discountType = 'pct',
    this.value = 0,
    this.minOrder = 0,
    this.maxDiscount,
    this.maxUses,
    this.usedCount = 0,
    this.active = 1,
    this.expiresAt,
    this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'code': code.toUpperCase(),
        'name': name,
        'discount_type': discountType,
        'value': value,
        'min_order': minOrder,
        'max_discount': maxDiscount,
        'max_uses': maxUses,
        'used_count': usedCount,
        'active': active,
        'expires_at': expiresAt,
        'created_at': createdAt ?? DateTime.now().toIso8601String(),
      };

  factory Coupon.fromMap(Map<String, dynamic> m) => Coupon(
        id: m['id'] as int?,
        code: m['code'] as String? ?? '',
        name: m['name'] as String? ?? '',
        discountType: m['discount_type'] as String? ?? 'pct',
        value: (m['value'] as num?)?.toDouble() ?? 0,
        minOrder: (m['min_order'] as num?)?.toDouble() ?? 0,
        maxDiscount: (m['max_discount'] as num?)?.toDouble(),
        maxUses: m['max_uses'] as int?,
        usedCount: m['used_count'] as int? ?? 0,
        active: m['active'] as int? ?? 1,
        expiresAt: m['expires_at'] as String?,
        createdAt: m['created_at'] as String?,
      );
}

class Quotation {
  final int? id;
  final String quoteNumber;
  final int? clientId;
  final String clientName;
  final double subtotal;
  final double discount;
  final double taxAmount;
  final double total;
  final String status; // draft | converted
  final String notes;
  final String? validUntil;
  final String itemsJson;
  final int? convertedInvoiceId;
  final String? createdAt;

  Quotation({
    this.id,
    required this.quoteNumber,
    this.clientId,
    this.clientName = '',
    this.subtotal = 0,
    this.discount = 0,
    this.taxAmount = 0,
    this.total = 0,
    this.status = 'draft',
    this.notes = '',
    this.validUntil,
    this.itemsJson = '[]',
    this.convertedInvoiceId,
    this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'quote_number': quoteNumber,
        'client_id': clientId,
        'client_name': clientName,
        'subtotal': subtotal,
        'discount': discount,
        'tax_amount': taxAmount,
        'total': total,
        'status': status,
        'notes': notes,
        'valid_until': validUntil,
        'items_json': itemsJson,
        'converted_invoice_id': convertedInvoiceId,
        'created_at': createdAt ?? DateTime.now().toIso8601String(),
      };

  factory Quotation.fromMap(Map<String, dynamic> m) => Quotation(
        id: m['id'] as int?,
        quoteNumber: m['quote_number'] as String? ?? '',
        clientId: m['client_id'] as int?,
        clientName: m['client_name'] as String? ?? '',
        subtotal: (m['subtotal'] as num?)?.toDouble() ?? 0,
        discount: (m['discount'] as num?)?.toDouble() ?? 0,
        taxAmount: (m['tax_amount'] as num?)?.toDouble() ?? 0,
        total: (m['total'] as num?)?.toDouble() ?? 0,
        status: m['status'] as String? ?? 'draft',
        notes: m['notes'] as String? ?? '',
        validUntil: m['valid_until'] as String?,
        itemsJson: m['items_json'] as String? ?? '[]',
        convertedInvoiceId: m['converted_invoice_id'] as int?,
        createdAt: m['created_at'] as String?,
      );
}

class ReturnRecord {
  final int? id;
  final String returnNumber;
  final int? invoiceId;
  final int? clientId;
  final String clientName;
  final double total;
  final int restock;
  final int creditToClient;
  final String refundMethod;
  final String notes;
  final String itemsJson;
  final String? createdAt;

  ReturnRecord({
    this.id,
    required this.returnNumber,
    this.invoiceId,
    this.clientId,
    this.clientName = '',
    this.total = 0,
    this.restock = 1,
    this.creditToClient = 0,
    this.refundMethod = 'cash',
    this.notes = '',
    this.itemsJson = '[]',
    this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'return_number': returnNumber,
        'invoice_id': invoiceId,
        'client_id': clientId,
        'client_name': clientName,
        'total': total,
        'restock': restock,
        'credit_to_client': creditToClient,
        'refund_method': refundMethod,
        'notes': notes,
        'items_json': itemsJson,
        'created_at': createdAt ?? DateTime.now().toIso8601String(),
      };

  factory ReturnRecord.fromMap(Map<String, dynamic> m) => ReturnRecord(
        id: m['id'] as int?,
        returnNumber: m['return_number'] as String? ?? '',
        invoiceId: m['invoice_id'] as int?,
        clientId: m['client_id'] as int?,
        clientName: m['client_name'] as String? ?? '',
        total: (m['total'] as num?)?.toDouble() ?? 0,
        restock: m['restock'] as int? ?? 1,
        creditToClient: m['credit_to_client'] as int? ?? 0,
        refundMethod: m['refund_method'] as String? ?? 'cash',
        notes: m['notes'] as String? ?? '',
        itemsJson: m['items_json'] as String? ?? '[]',
        createdAt: m['created_at'] as String?,
      );
}

class PriceList {
  final int? id;
  final String name;
  final String notes;
  final String? createdAt;

  PriceList({this.id, required this.name, this.notes = '', this.createdAt});

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'notes': notes,
        'created_at': createdAt ?? DateTime.now().toIso8601String(),
      };

  factory PriceList.fromMap(Map<String, dynamic> m) => PriceList(
        id: m['id'] as int?,
        name: m['name'] as String? ?? '',
        notes: m['notes'] as String? ?? '',
        createdAt: m['created_at'] as String?,
      );
}

class UpiAccount {
  final int? id;
  final String name;
  final String upiId;
  final String bank;
  final String notes;
  final double openingBalance;
  final int active;
  final String? createdAt;

  UpiAccount({
    this.id,
    required this.name,
    this.upiId = '',
    this.bank = '',
    this.notes = '',
    this.openingBalance = 0,
    this.active = 1,
    this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'upi_id': upiId,
        'bank': bank,
        'notes': notes,
        'opening_balance': openingBalance,
        'active': active,
        'created_at': createdAt ?? DateTime.now().toIso8601String(),
      };

  factory UpiAccount.fromMap(Map<String, dynamic> m) => UpiAccount(
        id: m['id'] as int?,
        name: m['name'] as String? ?? '',
        upiId: m['upi_id'] as String? ?? '',
        bank: m['bank'] as String? ?? '',
        notes: m['notes'] as String? ?? '',
        openingBalance: (m['opening_balance'] as num?)?.toDouble() ?? 0,
        active: m['active'] as int? ?? 1,
        createdAt: m['created_at'] as String?,
      );
}

class Drawing {
  final int? id;
  final double amount;
  final String reason;
  final String method;
  final String userEmail;
  final String userName;
  final String? createdAt;

  Drawing({
    this.id,
    required this.amount,
    this.reason = '',
    this.method = 'cash',
    this.userEmail = '',
    this.userName = '',
    this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'amount': amount,
        'reason': reason,
        'method': method,
        'user_email': userEmail,
        'user_name': userName,
        'created_at': createdAt ?? DateTime.now().toIso8601String(),
      };

  factory Drawing.fromMap(Map<String, dynamic> m) => Drawing(
        id: m['id'] as int?,
        amount: (m['amount'] as num?)?.toDouble() ?? 0,
        reason: m['reason'] as String? ?? '',
        method: m['method'] as String? ?? 'cash',
        userEmail: m['user_email'] as String? ?? '',
        userName: m['user_name'] as String? ?? '',
        createdAt: m['created_at'] as String?,
      );
}
