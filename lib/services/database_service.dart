import 'dart:convert';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:crypto/crypto.dart';
import 'dart:math';

import '../models/user.dart';
import '../models/product.dart';
import '../models/client.dart';
import '../models/invoice.dart';
import '../models/variant.dart';
import '../models/extra_models.dart';
import '../utils/constants.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._();
  DatabaseService._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _init();
    return _db!;
  }

  Future<Database> _init() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'orbitbills.db');
    return openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: (db, oldV, newV) async {
        if (oldV < 2) await _createExtraTables(db);
      },
      onOpen: (db) async {
        await _seedDefaults(db);
      },
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        role TEXT NOT NULL,
        password_hash TEXT NOT NULL,
        salt TEXT NOT NULL,
        created_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        brand TEXT DEFAULT '',
        category TEXT DEFAULT '',
        unit TEXT DEFAULT 'pcs',
        price REAL DEFAULT 0,
        cost_price REAL DEFAULT 0,
        stock REAL DEFAULT 0,
        low_stock_limit REAL,
        tax_slab_id INTEGER,
        sku TEXT DEFAULT '',
        barcode TEXT DEFAULT '',
        hsn_code TEXT DEFAULT '',
        notes TEXT DEFAULT '',
        expiry_date TEXT,
        created_at TEXT,
        updated_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE clients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT DEFAULT '',
        phone TEXT DEFAULT '',
        address TEXT DEFAULT '',
        gstin TEXT DEFAULT '',
        notes TEXT DEFAULT '',
        credit_balance REAL DEFAULT 0,
        price_list_id INTEGER,
        created_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE invoices (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_number TEXT NOT NULL UNIQUE,
        client_id INTEGER,
        client_name TEXT DEFAULT '',
        subtotal REAL DEFAULT 0,
        discount REAL DEFAULT 0,
        tax_amount REAL DEFAULT 0,
        total REAL DEFAULT 0,
        credit_applied REAL DEFAULT 0,
        status TEXT DEFAULT 'unpaid',
        notes TEXT DEFAULT '',
        amount_paid REAL DEFAULT 0,
        due_date TEXT,
        items_json TEXT,
        created_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        method TEXT DEFAULT 'cash',
        reference TEXT DEFAULT '',
        notes TEXT DEFAULT '',
        created_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE tax_slabs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        percentage REAL NOT NULL,
        is_default INTEGER DEFAULT 0,
        created_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE inventory_movements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER,
        product_name TEXT,
        delta REAL,
        reason TEXT,
        ref_type TEXT,
        ref_id INTEGER,
        balance_after REAL,
        created_at TEXT
      )
    ''');
    await _createExtraTables(db);
  }

  Future<void> _createExtraTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS product_variants (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        sku TEXT DEFAULT '',
        barcode TEXT DEFAULT '',
        price REAL,
        cost_price REAL,
        stock REAL DEFAULT 0,
        created_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS held_bills (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        label TEXT DEFAULT '',
        client_id INTEGER,
        client_name TEXT DEFAULT '',
        cart_json TEXT,
        discount REAL DEFAULT 0,
        notes TEXT DEFAULT '',
        created_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cash_shifts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_email TEXT,
        user_name TEXT,
        opened_at TEXT,
        closed_at TEXT,
        opening_float REAL DEFAULT 0,
        closing_cash REAL,
        expected_cash REAL,
        cash_sales REAL DEFAULT 0,
        card_sales REAL DEFAULT 0,
        upi_sales REAL DEFAULT 0,
        other_sales REAL DEFAULT 0,
        variance REAL,
        notes TEXT DEFAULT '',
        status TEXT DEFAULT 'open'
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS coupons (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        name TEXT DEFAULT '',
        discount_type TEXT DEFAULT 'pct',
        value REAL DEFAULT 0,
        min_order REAL DEFAULT 0,
        max_discount REAL,
        max_uses INTEGER,
        used_count INTEGER DEFAULT 0,
        active INTEGER DEFAULT 1,
        expires_at TEXT,
        created_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS quotations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        quote_number TEXT NOT NULL UNIQUE,
        client_id INTEGER,
        client_name TEXT DEFAULT '',
        subtotal REAL DEFAULT 0,
        discount REAL DEFAULT 0,
        tax_amount REAL DEFAULT 0,
        total REAL DEFAULT 0,
        status TEXT DEFAULT 'draft',
        notes TEXT DEFAULT '',
        valid_until TEXT,
        items_json TEXT,
        converted_invoice_id INTEGER,
        created_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS returns (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        return_number TEXT NOT NULL,
        invoice_id INTEGER,
        client_id INTEGER,
        client_name TEXT DEFAULT '',
        total REAL DEFAULT 0,
        restock INTEGER DEFAULT 1,
        credit_to_client INTEGER DEFAULT 0,
        refund_method TEXT DEFAULT 'cash',
        notes TEXT DEFAULT '',
        items_json TEXT,
        created_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS price_lists (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        notes TEXT DEFAULT '',
        created_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS price_list_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        price_list_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        price REAL NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS upi_accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        upi_id TEXT DEFAULT '',
        bank TEXT DEFAULT '',
        notes TEXT DEFAULT '',
        opening_balance REAL DEFAULT 0,
        active INTEGER DEFAULT 1,
        created_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS drawings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount REAL NOT NULL,
        reason TEXT DEFAULT '',
        method TEXT DEFAULT 'cash',
        user_email TEXT,
        user_name TEXT,
        created_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cash_ledger (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT,
        amount REAL,
        method TEXT,
        ref_type TEXT,
        ref_id INTEGER,
        notes TEXT,
        created_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS credit_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_id INTEGER,
        amount REAL,
        reason TEXT,
        balance_after REAL,
        created_at TEXT
      )
    ''');
  }

  String _hash(String password, String salt) {
    final bytes = utf8.encode('$salt$password$salt');
    return sha256.convert(bytes).toString();
  }

  String _randomSalt() {
    final r = Random.secure();
    final bytes = List<int>.generate(16, (_) => r.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  Future<void> _seedDefaults(Database db) async {
    final userCount =
        Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM users')) ??
            0;
    if (userCount == 0) {
      for (final u in AppConstants.defaultUsers) {
        final salt = _randomSalt();
        final hash = _hash(u['password']!, salt);
        await db.insert('users', {
          'name': u['name'],
          'email': u['email']!.toLowerCase(),
          'role': u['role'],
          'password_hash': hash,
          'salt': salt,
          'created_at': DateTime.now().toIso8601String(),
        });
      }
    }

    final taxCount = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM tax_slabs')) ??
        0;
    if (taxCount == 0) {
      for (final t in [
        ['GST 0%', 0.0, 0],
        ['GST 5%', 5.0, 0],
        ['GST 12%', 12.0, 1],
        ['GST 18%', 18.0, 0],
        ['GST 28%', 28.0, 0],
      ]) {
        await db.insert('tax_slabs', {
          'name': t[0],
          'percentage': t[1],
          'is_default': t[2],
          'created_at': DateTime.now().toIso8601String(),
        });
      }
    }

    final defaults = {
      'brand_name': 'TechSerenia',
      'brand_tagline': 'OrbitBills',
      'accent_color': '#0b3d91',
      'currency_symbol': '₹',
      'footer_note': 'Thank you for your business!',
      'default_low_stock_limit': '5',
      'cash_opening_balance': '0',
      'invoice_regulations':
          'Goods once sold will not be returned.\nSubject to local jurisdiction.\nE. & O.E.',
    };
    for (final e in defaults.entries) {
      final existing = await db.query('settings',
          where: 'key = ?', whereArgs: [e.key], limit: 1);
      if (existing.isEmpty) {
        await db.insert('settings', {'key': e.key, 'value': e.value});
      }
    }
  }

  // ---- Auth ----
  Future<AppUser?> login(String email, String password) async {
    final db = await database;
    final rows = await db.query('users',
        where: 'email = ?', whereArgs: [email.toLowerCase().trim()], limit: 1);
    if (rows.isEmpty) return null;
    final user = AppUser.fromMap(rows.first);
    if (_hash(password, user.salt) != user.passwordHash) return null;
    return user.copyWithoutSecrets();
  }

  // ---- Settings ----
  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows =
        await db.query('settings', where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert('settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, String>> getAllSettings() async {
    final db = await database;
    final rows = await db.query('settings');
    return {
      for (final r in rows) r['key'] as String: r['value'] as String? ?? ''
    };
  }

  // ---- Products ----
  Future<List<Product>> getProducts({String? search}) async {
    final db = await database;
    List<Map<String, dynamic>> rows;
    if (search != null && search.trim().isNotEmpty) {
      final q = '%${search.trim()}%';
      rows = await db.query('products',
          where:
              'name LIKE ? OR brand LIKE ? OR sku LIKE ? OR barcode LIKE ? OR category LIKE ?',
          whereArgs: [q, q, q, q, q],
          orderBy: 'name ASC');
    } else {
      rows = await db.query('products', orderBy: 'name ASC');
    }
    return rows.map(Product.fromMap).toList();
  }

  Future<Product?> getProduct(int id) async {
    final db = await database;
    final rows =
        await db.query('products', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Product.fromMap(rows.first);
  }

  Future<int> insertProduct(Product p) async {
    final db = await database;
    return db.insert('products', p.toMap()..remove('id'));
  }

  Future<int> updateProduct(Product p) async {
    final db = await database;
    return db.update('products', p.toMap(), where: 'id = ?', whereArgs: [p.id]);
  }

  Future<int> deleteProduct(int id) async {
    final db = await database;
    await db.delete('product_variants', where: 'product_id = ?', whereArgs: [id]);
    return db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  bool isWeightUnit(String? unit) {
    final u = (unit ?? '').toLowerCase().trim();
    return ['kg', 'g', 'gram', 'grams', 'litre', 'liter', 'l', 'ml'].contains(u);
  }

  Future<void> adjustStock(int productId, double delta, String reason,
      {String? refType, int? refId}) async {
    final db = await database;
    final p = await getProduct(productId);
    if (p == null) return;
    var bal = p.stock + delta;
    if (bal < 0) bal = 0;
    await updateProduct(p.copyWith(stock: bal));
    await db.insert('inventory_movements', {
      'product_id': productId,
      'product_name': p.name,
      'delta': delta,
      'reason': reason,
      'ref_type': refType,
      'ref_id': refId,
      'balance_after': bal,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // ---- Variants ----
  Future<List<ProductVariant>> getVariants(int productId) async {
    final db = await database;
    final rows = await db.query('product_variants',
        where: 'product_id = ?', whereArgs: [productId], orderBy: 'name ASC');
    return rows.map(ProductVariant.fromMap).toList();
  }

  Future<List<ProductVariant>> getAllVariants() async {
    final db = await database;
    final rows = await db.query('product_variants');
    return rows.map(ProductVariant.fromMap).toList();
  }

  Future<int> insertVariant(ProductVariant v) async {
    final db = await database;
    final id = await db.insert('product_variants', v.toMap()..remove('id'));
    if (v.stock != 0) {
      await adjustStock(v.productId, v.stock, 'Variant added: ${v.name}',
          refType: 'variant', refId: id);
    }
    return id;
  }

  Future<void> updateVariant(ProductVariant v) async {
    final db = await database;
    final old = await db.query('product_variants',
        where: 'id = ?', whereArgs: [v.id], limit: 1);
    if (old.isEmpty) return;
    final oldStock = (old.first['stock'] as num?)?.toDouble() ?? 0;
    await db.update('product_variants', v.toMap(),
        where: 'id = ?', whereArgs: [v.id]);
    final diff = v.stock - oldStock;
    if (diff != 0) {
      await adjustStock(v.productId, diff, 'Variant stock edit: ${v.name}',
          refType: 'variant', refId: v.id);
    }
  }

  Future<void> deleteVariant(int id) async {
    final db = await database;
    final rows = await db
        .query('product_variants', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return;
    final v = ProductVariant.fromMap(rows.first);
    if (v.stock != 0) {
      await adjustStock(v.productId, -v.stock, 'Variant deleted: ${v.name}',
          refType: 'variant', refId: id);
    }
    await db.delete('product_variants', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> adjustVariantStock(
      int variantId, double delta, String reason,
      {String? refType, int? refId}) async {
    final db = await database;
    final rows = await db.query('product_variants',
        where: 'id = ?', whereArgs: [variantId], limit: 1);
    if (rows.isEmpty) return;
    final v = ProductVariant.fromMap(rows.first);
    var bal = v.stock + delta;
    if (bal < 0) bal = 0;
    await db.update('product_variants', {'stock': bal},
        where: 'id = ?', whereArgs: [variantId]);
    await adjustStock(v.productId, delta, reason,
        refType: refType, refId: refId);
  }

  // ---- Clients ----
  Future<List<Client>> getClients() async {
    final db = await database;
    final rows = await db.query('clients', orderBy: 'name ASC');
    return rows.map(Client.fromMap).toList();
  }

  Future<Client?> getClient(int id) async {
    final db = await database;
    final rows =
        await db.query('clients', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Client.fromMap(rows.first);
  }

  Future<int> insertClient(Client c) async {
    final db = await database;
    return db.insert('clients', c.toMap()..remove('id'));
  }

  Future<int> updateClient(Client c) async {
    final db = await database;
    return db.update('clients', c.toMap(), where: 'id = ?', whereArgs: [c.id]);
  }

  Future<int> deleteClient(int id) async {
    final db = await database;
    return db.delete('clients', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> adjustClientCredit(
      int clientId, double amount, String reason) async {
    final db = await database;
    final c = await getClient(clientId);
    if (c == null) return;
    final bal = c.creditBalance + amount;
    await db.update('clients', {'credit_balance': bal},
        where: 'id = ?', whereArgs: [clientId]);
    await db.insert('credit_transactions', {
      'client_id': clientId,
      'amount': amount,
      'reason': reason,
      'balance_after': bal,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // ---- Tax ----
  Future<List<Map<String, dynamic>>> getTaxSlabs() async {
    final db = await database;
    return db.query('tax_slabs', orderBy: 'percentage ASC');
  }

  Future<double> taxPercentForSlab(int? slabId) async {
    if (slabId == null) return 0;
    final db = await database;
    final rows = await db
        .query('tax_slabs', where: 'id = ?', whereArgs: [slabId], limit: 1);
    if (rows.isEmpty) return 0;
    return (rows.first['percentage'] as num?)?.toDouble() ?? 0;
  }

  // ---- Invoices ----
  Future<List<Invoice>> getInvoices() async {
    final db = await database;
    final rows = await db.query('invoices', orderBy: 'id DESC');
    return rows.map(Invoice.fromMap).toList();
  }

  Future<Invoice?> getInvoice(int id) async {
    final db = await database;
    final rows =
        await db.query('invoices', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Invoice.fromMap(rows.first);
  }

  Future<Map<String, dynamic>> checkout({
    required List<InvoiceItem> items,
    int? clientId,
    String clientName = '',
    double discount = 0,
    double creditApplied = 0,
    String notes = '',
    String? couponCode,
    List<Map<String, dynamic>> payments = const [],
  }) async {
    if (items.isEmpty) return {'ok': false, 'error': 'Add at least one item'};

    for (final it in items) {
      if (it.productId == null) continue;
      if (it.variantId != null) {
        final db = await database;
        final rows = await db.query('product_variants',
            where: 'id = ?', whereArgs: [it.variantId], limit: 1);
        if (rows.isEmpty) {
          return {'ok': false, 'error': 'Variant not found: ${it.name}'};
        }
        final have = (rows.first['stock'] as num?)?.toDouble() ?? 0;
        if (have + 1e-9 < it.qty) {
          return {
            'ok': false,
            'error':
                'Insufficient stock for ${it.name} (need ${it.qty}, have $have)'
          };
        }
      } else {
        final p = await getProduct(it.productId!);
        if (p == null) {
          return {'ok': false, 'error': 'Product not found: ${it.name}'};
        }
        if (p.stock + 1e-9 < it.qty) {
          return {
            'ok': false,
            'error':
                'Insufficient stock for ${it.name} (need ${it.qty}, have ${p.stock})'
          };
        }
      }
    }

    if (couponCode != null && couponCode.trim().isNotEmpty) {
      final v = await validateCoupon(couponCode, items.fold<double>(
          0, (s, it) => s + it.lineTotal));
      if (v['ok'] == true) {
        discount += (v['discount'] as num?)?.toDouble() ?? 0;
        await _bumpCouponUse(couponCode);
        notes = '$notes | Coupon ${couponCode.toUpperCase()}'.trim();
      }
    }

    if (creditApplied > 0 && clientId != null) {
      final c = await getClient(clientId);
      if (c != null) {
        creditApplied = creditApplied.clamp(0, c.creditBalance);
        if (creditApplied > 0) {
          await adjustClientCredit(
              clientId, -creditApplied, 'Applied to invoice');
        }
      } else {
        creditApplied = 0;
      }
    }

    final totals = Invoice.calcTotals(items, discount, creditApplied);
    final invNumber = 'INV-${DateTime.now().millisecondsSinceEpoch}';
    double amountPaid = 0;
    for (final p in payments) {
      amountPaid += (p['amount'] as num?)?.toDouble() ?? 0;
    }
    String status = 'unpaid';
    if (amountPaid + 0.001 >= totals['total']!) {
      status = 'paid';
      amountPaid = totals['total']!;
    } else if (amountPaid > 0) {
      status = 'partial';
    }

    final inv = Invoice(
      invoiceNumber: invNumber,
      clientId: clientId,
      clientName: clientName,
      subtotal: totals['subtotal']!,
      discount: totals['discount']!,
      taxAmount: totals['tax_amount']!,
      total: totals['total']!,
      creditApplied: totals['credit_applied']!,
      status: status,
      notes: notes,
      amountPaid: amountPaid,
      items: items,
    );

    final db = await database;
    final map = inv.toMap()..remove('id');
    map['items_json'] = inv.encodeItems();
    final invoiceId = await db.insert('invoices', map);

    for (final it in items) {
      if (it.variantId != null) {
        await adjustVariantStock(
            it.variantId!, -it.qty, 'Sale $invNumber',
            refType: 'invoice', refId: invoiceId);
      } else if (it.productId != null) {
        await adjustStock(it.productId!, -it.qty, 'Sale $invNumber',
            refType: 'invoice', refId: invoiceId);
      }
    }

    for (final p in payments) {
      final amt = (p['amount'] as num?)?.toDouble() ?? 0;
      if (amt <= 0) continue;
      final method = (p['method'] as String? ?? 'cash').toLowerCase();
      await db.insert('payments', {
        'invoice_id': invoiceId,
        'amount': amt,
        'method': method,
        'reference': p['reference'] ?? '',
        'notes': p['notes'] ?? '',
        'created_at': DateTime.now().toIso8601String(),
      });
      await _addToOpenShift(method, amt);
    }

    // Overpayment → credit
    final paidSum = payments.fold<double>(
        0, (s, p) => s + ((p['amount'] as num?)?.toDouble() ?? 0));
    final surplus = paidSum - totals['total']!;
    if (surplus > 0.009 && clientId != null) {
      await adjustClientCredit(
          clientId, surplus, 'Overpayment surplus on $invNumber');
    }

    return {
      'ok': true,
      'id': invoiceId,
      'invoiceNumber': invNumber,
      'total': totals['total'],
      'status': status,
      'amountPaid': amountPaid,
    };
  }

  Future<void> _addToOpenShift(String method, double amt) async {
    final shift = await getOpenShift();
    if (shift == null || shift.id == null) return;
    final db = await database;
    final map = Map<String, dynamic>.from(shift.toMap());
    if (method == 'cash') {
      map['cash_sales'] = shift.cashSales + amt;
    } else if (method == 'card') {
      map['card_sales'] = shift.cardSales + amt;
    } else if (method == 'upi') {
      map['upi_sales'] = shift.upiSales + amt;
    } else {
      map['other_sales'] = shift.otherSales + amt;
    }
    await db.update('cash_shifts', map, where: 'id = ?', whereArgs: [shift.id]);
  }

  Future<void> markInvoicePaid(int id, {String method = 'cash'}) async {
    final inv = await getInvoice(id);
    if (inv == null) return;
    final db = await database;
    final prevPaid = inv.amountPaid;
    final delta = (inv.total - prevPaid).clamp(0.0, double.infinity);
    await db.update(
      'invoices',
      {'status': 'paid', 'amount_paid': inv.total},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (delta > 0.009) {
      await db.insert('payments', {
        'invoice_id': id,
        'amount': delta,
        'method': method,
        'notes': 'Marked paid',
        'created_at': DateTime.now().toIso8601String(),
      });
      await _addToOpenShift(method, delta);
    }
  }

  // ---- Held bills ----
  Future<List<HeldBill>> getHeldBills() async {
    final db = await database;
    final rows = await db.query('held_bills', orderBy: 'id DESC');
    return rows.map(HeldBill.fromMap).toList();
  }

  Future<int> holdBill(HeldBill h) async {
    final db = await database;
    return db.insert('held_bills', h.toMap()..remove('id'));
  }

  Future<void> deleteHeldBill(int id) async {
    final db = await database;
    await db.delete('held_bills', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Cash shifts ----
  Future<CashShift?> getOpenShift() async {
    final db = await database;
    final rows = await db.query('cash_shifts',
        where: 'status = ?', whereArgs: ['open'], limit: 1);
    if (rows.isEmpty) return null;
    return CashShift.fromMap(rows.first);
  }

  Future<List<CashShift>> getShifts() async {
    final db = await database;
    final rows = await db.query('cash_shifts', orderBy: 'id DESC');
    return rows.map(CashShift.fromMap).toList();
  }

  Future<int> openShift(
      {required String email,
      required String name,
      double? openingFloat}) async {
    final existing = await getOpenShift();
    if (existing != null) return existing.id!;
    final db = await database;
    final openBal = openingFloat ??
        (double.tryParse(await getSetting('cash_opening_balance') ?? '0') ?? 0);
    return db.insert('cash_shifts', {
      'user_email': email,
      'user_name': name,
      'opened_at': DateTime.now().toIso8601String(),
      'opening_float': openBal,
      'cash_sales': 0,
      'card_sales': 0,
      'upi_sales': 0,
      'other_sales': 0,
      'status': 'open',
      'notes': '',
    });
  }

  Future<Map<String, dynamic>> closeShift(int id, double closingCash) async {
    final db = await database;
    final rows =
        await db.query('cash_shifts', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return {'ok': false, 'error': 'Not found'};
    final s = CashShift.fromMap(rows.first);
    final expected = s.openingFloat + s.cashSales;
    final variance = closingCash - expected;
    await db.update(
        'cash_shifts',
        {
          'closing_cash': closingCash,
          'expected_cash': expected,
          'variance': variance,
          'closed_at': DateTime.now().toIso8601String(),
          'status': 'closed',
        },
        where: 'id = ?',
        whereArgs: [id]);
    return {'ok': true, 'variance': variance, 'expected': expected};
  }

  // ---- Drawings ----
  Future<List<Drawing>> getDrawings() async {
    final db = await database;
    final rows = await db.query('drawings', orderBy: 'id DESC');
    return rows.map(Drawing.fromMap).toList();
  }

  Future<int> addDrawing(Drawing d) async {
    final db = await database;
    final id = await db.insert('drawings', d.toMap()..remove('id'));
    await db.insert('cash_ledger', {
      'type': 'drawing',
      'amount': -d.amount,
      'method': d.method,
      'ref_type': 'drawing',
      'ref_id': id,
      'notes': d.reason,
      'created_at': DateTime.now().toIso8601String(),
    });
    return id;
  }

  // ---- UPI accounts ----
  Future<List<UpiAccount>> getUpiAccounts() async {
    final db = await database;
    final rows = await db.query('upi_accounts', orderBy: 'name ASC');
    return rows.map(UpiAccount.fromMap).toList();
  }

  Future<int> insertUpi(UpiAccount a) async {
    final db = await database;
    return db.insert('upi_accounts', a.toMap()..remove('id'));
  }

  Future<void> updateUpi(UpiAccount a) async {
    final db = await database;
    await db
        .update('upi_accounts', a.toMap(), where: 'id = ?', whereArgs: [a.id]);
  }

  Future<void> deleteUpi(int id) async {
    final db = await database;
    await db.delete('upi_accounts', where: 'id = ?', whereArgs: [id]);
  }

  Future<Map<String, dynamic>> getCashbox() async {
    final open = await getOpenShift();
    final drawings = await getDrawings();
    final drawingsTotal =
        drawings.fold<double>(0, (s, d) => s + d.amount);
    final opening = double.tryParse(
            await getSetting('cash_opening_balance') ?? '0') ??
        0;
    final baseOpen = open?.openingFloat ?? opening;
    final cashSales = open?.cashSales ?? 0;
    final expected = baseOpen + cashSales - drawingsTotal;
    return {
      'openShift': open,
      'openingBalance': opening,
      'expectedCash': double.parse(expected.toStringAsFixed(2)),
      'drawingsTotal': drawingsTotal,
      'cashSales': cashSales,
      'upiSales': open?.upiSales ?? 0,
      'cardSales': open?.cardSales ?? 0,
      'otherSales': open?.otherSales ?? 0,
      'drawings': drawings.take(20).toList(),
    };
  }

  // ---- Coupons ----
  Future<List<Coupon>> getCoupons() async {
    final db = await database;
    final rows = await db.query('coupons', orderBy: 'code ASC');
    return rows.map(Coupon.fromMap).toList();
  }

  Future<int> insertCoupon(Coupon c) async {
    final db = await database;
    return db.insert('coupons', c.toMap()..remove('id'));
  }

  Future<void> deleteCoupon(int id) async {
    final db = await database;
    await db.delete('coupons', where: 'id = ?', whereArgs: [id]);
  }

  Future<Map<String, dynamic>> validateCoupon(
      String code, double subtotal) async {
    final db = await database;
    final rows = await db.query('coupons',
        where: 'code = ?', whereArgs: [code.trim().toUpperCase()], limit: 1);
    if (rows.isEmpty) return {'ok': false, 'error': 'Invalid coupon'};
    final c = Coupon.fromMap(rows.first);
    if (c.active != 1) return {'ok': false, 'error': 'Coupon inactive'};
    if (c.expiresAt != null &&
        c.expiresAt!.isNotEmpty &&
        DateTime.now()
                .toIso8601String()
                .substring(0, 10)
                .compareTo(c.expiresAt!.substring(0, 10)) >
            0) {
      return {'ok': false, 'error': 'Coupon expired'};
    }
    if (c.maxUses != null && c.usedCount >= c.maxUses!) {
      return {'ok': false, 'error': 'Coupon fully redeemed'};
    }
    if (subtotal < c.minOrder) {
      return {'ok': false, 'error': 'Minimum order ${c.minOrder}'};
    }
    double disc =
        c.discountType == 'pct' ? subtotal * (c.value / 100) : c.value;
    if (c.maxDiscount != null) disc = disc.clamp(0, c.maxDiscount!);
    disc = disc.clamp(0, subtotal);
    return {
      'ok': true,
      'code': c.code,
      'discount': double.parse(disc.toStringAsFixed(2)),
      'name': c.name,
    };
  }

  Future<void> _bumpCouponUse(String code) async {
    final db = await database;
    final rows = await db.query('coupons',
        where: 'code = ?', whereArgs: [code.trim().toUpperCase()], limit: 1);
    if (rows.isEmpty) return;
    final c = Coupon.fromMap(rows.first);
    await db.update('coupons', {'used_count': c.usedCount + 1},
        where: 'id = ?', whereArgs: [c.id]);
  }

  // ---- Quotations ----
  Future<List<Quotation>> getQuotations() async {
    final db = await database;
    final rows = await db.query('quotations', orderBy: 'id DESC');
    return rows.map(Quotation.fromMap).toList();
  }

  Future<int> insertQuotation(Quotation q) async {
    final db = await database;
    return db.insert('quotations', q.toMap()..remove('id'));
  }

  Future<void> deleteQuotation(int id) async {
    final db = await database;
    await db.delete('quotations', where: 'id = ?', whereArgs: [id]);
  }

  Future<Map<String, dynamic>> convertQuotation(int id) async {
    final db = await database;
    final rows =
        await db.query('quotations', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return {'ok': false, 'error': 'Not found'};
    final q = Quotation.fromMap(rows.first);
    if (q.status == 'converted') {
      return {'ok': false, 'error': 'Already converted'};
    }
    final items = Invoice.decodeItems(q.itemsJson);
    final res = await checkout(
      items: items,
      clientId: q.clientId,
      clientName: q.clientName,
      discount: q.discount,
      notes: '${q.notes} | From quote ${q.quoteNumber}',
      payments: const [],
    );
    if (res['ok'] != true) return res;
    await db.update(
        'quotations',
        {
          'status': 'converted',
          'converted_invoice_id': res['id'],
        },
        where: 'id = ?',
        whereArgs: [id]);
    return res;
  }

  // ---- Returns ----
  Future<List<ReturnRecord>> getReturns() async {
    final db = await database;
    final rows = await db.query('returns', orderBy: 'id DESC');
    return rows.map(ReturnRecord.fromMap).toList();
  }

  Future<Map<String, dynamic>> createReturn({
    required List<InvoiceItem> items,
    int? invoiceId,
    int? clientId,
    String clientName = '',
    bool restock = true,
    bool creditToClient = false,
    String refundMethod = 'cash',
    String notes = '',
  }) async {
    if (items.isEmpty) return {'ok': false, 'error': 'No items'};
    final total = items.fold<double>(0, (s, it) => s + it.lineTotal);
    final retNo = 'RET-${DateTime.now().millisecondsSinceEpoch}';
    final db = await database;
    final id = await db.insert('returns', {
      'return_number': retNo,
      'invoice_id': invoiceId,
      'client_id': clientId,
      'client_name': clientName,
      'total': total,
      'restock': restock ? 1 : 0,
      'credit_to_client': creditToClient ? 1 : 0,
      'refund_method': refundMethod,
      'notes': notes,
      'items_json': Invoice(
              invoiceNumber: retNo, items: items)
          .encodeItems(),
      'created_at': DateTime.now().toIso8601String(),
    });

    if (restock) {
      for (final it in items) {
        if (it.variantId != null) {
          await adjustVariantStock(
              it.variantId!, it.qty, 'Return $retNo',
              refType: 'return', refId: id);
        } else if (it.productId != null) {
          await adjustStock(it.productId!, it.qty, 'Return $retNo',
              refType: 'return', refId: id);
        }
      }
    }

    if (creditToClient && clientId != null) {
      await adjustClientCredit(clientId, total, 'Return $retNo');
    } else if (!creditToClient && total > 0) {
      await _addToOpenShift(refundMethod, -total);
      await db.insert('cash_ledger', {
        'type': 'return_refund',
        'amount': -total,
        'method': refundMethod,
        'ref_type': 'return',
        'ref_id': id,
        'notes': 'Refund $retNo',
        'created_at': DateTime.now().toIso8601String(),
      });
    }

    return {'ok': true, 'id': id, 'returnNumber': retNo, 'total': total};
  }

  // ---- Price lists ----
  Future<List<PriceList>> getPriceLists() async {
    final db = await database;
    final rows = await db.query('price_lists', orderBy: 'name ASC');
    return rows.map(PriceList.fromMap).toList();
  }

  Future<int> insertPriceList(PriceList p) async {
    final db = await database;
    return db.insert('price_lists', p.toMap()..remove('id'));
  }

  Future<void> deletePriceList(int id) async {
    final db = await database;
    await db
        .delete('price_list_items', where: 'price_list_id = ?', whereArgs: [id]);
    await db.delete('price_lists', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> setPriceListItem(
      int listId, int productId, double price) async {
    final db = await database;
    final existing = await db.query('price_list_items',
        where: 'price_list_id = ? AND product_id = ?',
        whereArgs: [listId, productId],
        limit: 1);
    if (existing.isEmpty) {
      await db.insert('price_list_items', {
        'price_list_id': listId,
        'product_id': productId,
        'price': price,
      });
    } else {
      await db.update('price_list_items', {'price': price},
          where: 'id = ?', whereArgs: [existing.first['id']]);
    }
  }

  Future<Map<int, double>> getPriceListPrices(int listId) async {
    final db = await database;
    final rows = await db.query('price_list_items',
        where: 'price_list_id = ?', whereArgs: [listId]);
    return {
      for (final r in rows)
        r['product_id'] as int: (r['price'] as num).toDouble()
    };
  }

  // ---- Overview ----
  Future<Map<String, dynamic>> getOverview() async {
    final products = await getProducts();
    final clients = await getClients();
    final invoices = await getInvoices();
    final defaultLimit =
        int.tryParse(await getSetting('default_low_stock_limit') ?? '5') ?? 5;
    final low = products
        .where((p) => p.stock <= (p.lowStockLimit ?? defaultLimit.toDouble()))
        .toList();
    final revenuePaid = invoices
        .where((i) => i.status == 'paid')
        .fold<double>(0, (s, i) => s + i.total);
    final moneyToReceive = invoices
        .where((i) => i.status == 'unpaid' || i.status == 'partial')
        .fold<double>(0,
            (s, i) => s + (i.total - i.amountPaid).clamp(0.0, double.infinity));
    return {
      'products': products.length,
      'clients': clients.length,
      'invoices': invoices.length,
      'lowStock': low.length,
      'revenuePaid': revenuePaid,
      'moneyToReceive': moneyToReceive,
      'lowStockProducts': low.take(20).toList(),
    };
  }

  // ---- GST / GSTR-1 ----
  Future<Map<String, dynamic>> getGstSummary({String? from, String? to}) async {
    final invoices = await getInvoices();
    final clients = await getClients();
    final clientById = {for (final c in clients) c.id: c};

    final filtered = invoices.where((inv) {
      final d = (inv.createdAt ?? '').length >= 10
          ? inv.createdAt!.substring(0, 10)
          : '';
      if (from != null && from.isNotEmpty && d.compareTo(from) < 0) return false;
      if (to != null && to.isNotEmpty && d.compareTo(to) > 0) return false;
      return true;
    }).toList();

    double totalTaxable = 0, totalTax = 0, totalValue = 0;
    double b2bTaxable = 0, b2bTax = 0, b2cTaxable = 0, b2cTax = 0;
    final byRate = <double, Map<String, double>>{};
    final byHsn = <String, Map<String, dynamic>>{};
    final b2bInvoices = <Map<String, dynamic>>[];
    final b2cInvoices = <Map<String, dynamic>>[];

    for (final inv in filtered) {
      final client = inv.clientId != null ? clientById[inv.clientId] : null;
      final gstin = (client?.gstin ?? '').trim();
      final isB2B = gstin.length >= 15;
      final invTaxable =
          (inv.subtotal - inv.discount).clamp(0.0, double.infinity);
      totalTaxable += invTaxable;
      totalTax += inv.taxAmount;
      totalValue += inv.total;

      final row = {
        'invoice_number': inv.invoiceNumber,
        'date': (inv.createdAt ?? '').length >= 10
            ? inv.createdAt!.substring(0, 10)
            : '',
        'client_name': inv.clientName,
        'gstin': gstin,
        'taxable': double.parse(invTaxable.toStringAsFixed(2)),
        'tax': double.parse(inv.taxAmount.toStringAsFixed(2)),
        'total': inv.total,
        'status': inv.status,
      };
      if (isB2B) {
        b2bTaxable += invTaxable;
        b2bTax += inv.taxAmount;
        b2bInvoices.add(row);
      } else {
        b2cTaxable += invTaxable;
        b2cTax += inv.taxAmount;
        b2cInvoices.add(row);
      }

      for (final it in inv.items) {
        final line = it.lineTotal;
        final rate = it.taxPercent;
        byRate.putIfAbsent(rate, () => {'taxable': 0, 'tax': 0});
        byRate[rate]!['taxable'] = byRate[rate]!['taxable']! + line;
        byRate[rate]!['tax'] = byRate[rate]!['tax']! + it.lineTax;

        final hsn = it.name; // simplified; HSN from product if needed
        byHsn.putIfAbsent(
            hsn,
            () => {
                  'hsn': hsn,
                  'description': it.name,
                  'qty': 0.0,
                  'taxable': 0.0,
                  'tax': 0.0,
                  'rate': rate
                });
        byHsn[hsn]!['qty'] = (byHsn[hsn]!['qty'] as double) + it.qty;
        byHsn[hsn]!['taxable'] = (byHsn[hsn]!['taxable'] as double) + line;
        byHsn[hsn]!['tax'] = (byHsn[hsn]!['tax'] as double) + it.lineTax;
      }
    }

    final rateRows = byRate.entries.map((e) {
      final tax = e.value['tax']!;
      return {
        'rate': e.key,
        'taxable': double.parse(e.value['taxable']!.toStringAsFixed(2)),
        'cgst': double.parse((tax / 2).toStringAsFixed(2)),
        'sgst': double.parse((tax / 2).toStringAsFixed(2)),
        'tax': double.parse(tax.toStringAsFixed(2)),
      };
    }).toList()
      ..sort((a, b) => (a['rate'] as double).compareTo(b['rate'] as double));

    final hsnRows = byHsn.values.map((h) {
      final tax = h['tax'] as double;
      return {
        'hsn': h['hsn'],
        'description': h['description'],
        'qty': double.parse((h['qty'] as double).toStringAsFixed(3)),
        'rate': h['rate'],
        'taxable': double.parse((h['taxable'] as double).toStringAsFixed(2)),
        'cgst': double.parse((tax / 2).toStringAsFixed(2)),
        'sgst': double.parse((tax / 2).toStringAsFixed(2)),
        'tax': double.parse(tax.toStringAsFixed(2)),
      };
    }).toList();

    return {
      'invoiceCount': filtered.length,
      'totalTaxable': double.parse(totalTaxable.toStringAsFixed(2)),
      'totalTax': double.parse(totalTax.toStringAsFixed(2)),
      'totalCgst': double.parse((totalTax / 2).toStringAsFixed(2)),
      'totalSgst': double.parse((totalTax / 2).toStringAsFixed(2)),
      'totalInvoiceValue': double.parse(totalValue.toStringAsFixed(2)),
      'byRate': rateRows,
      'hsn': hsnRows,
      'b2b': {
        'count': b2bInvoices.length,
        'taxable': double.parse(b2bTaxable.toStringAsFixed(2)),
        'tax': double.parse(b2bTax.toStringAsFixed(2)),
        'invoices': b2bInvoices,
      },
      'b2c': {
        'count': b2cInvoices.length,
        'taxable': double.parse(b2cTaxable.toStringAsFixed(2)),
        'tax': double.parse(b2cTax.toStringAsFixed(2)),
        'invoices': b2cInvoices,
      },
      'gstr1': {
        'b2b': b2bInvoices,
        'b2c': b2cInvoices,
        'hsn': hsnRows,
        'byRate': rateRows,
      },
    };
  }

  // ---- Backup / restore ----
  Future<Map<String, dynamic>> buildBackup() async {
    final db = await database;
    final stores = [
      'products',
      'clients',
      'invoices',
      'payments',
      'tax_slabs',
      'settings',
      'inventory_movements',
      'product_variants',
      'held_bills',
      'cash_shifts',
      'coupons',
      'quotations',
      'returns',
      'price_lists',
      'price_list_items',
      'upi_accounts',
      'drawings',
      'cash_ledger',
      'credit_transactions',
    ];
    final data = <String, dynamic>{};
    for (final s in stores) {
      try {
        data[s] = await db.query(s);
      } catch (_) {
        data[s] = [];
      }
    }
    return {
      'format': 'orbitbills-flutter-backup',
      'version': 2,
      'exportedAt': DateTime.now().toIso8601String(),
      'stores': data,
    };
  }

  Future<void> restoreBackup(Map<String, dynamic> payload,
      {bool merge = false}) async {
    final stores = payload['stores'] as Map<String, dynamic>? ?? payload;
    final db = await database;
    final order = [
      'tax_slabs',
      'settings',
      'products',
      'product_variants',
      'clients',
      'credit_transactions',
      'invoices',
      'payments',
      'quotations',
      'returns',
      'held_bills',
      'cash_shifts',
      'coupons',
      'price_lists',
      'price_list_items',
      'upi_accounts',
      'drawings',
      'cash_ledger',
      'inventory_movements',
    ];
    for (final name in order) {
      if (!stores.containsKey(name)) continue;
      final rows = stores[name];
      if (rows is! List) continue;
      if (!merge) {
        try {
          await db.delete(name);
        } catch (_) {}
      }
      for (final row in rows) {
        if (row is! Map) continue;
        final map = Map<String, dynamic>.from(row);
        try {
          await db.insert(name, map,
              conflictAlgorithm: ConflictAlgorithm.replace);
        } catch (_) {}
      }
    }
  }

  /// Export backup as pretty JSON string (user can save/share)
  Future<String> exportBackupJson() async {
    final payload = await buildBackup();
    return const JsonEncoder.withIndent('  ').convert(payload);
  }
}
