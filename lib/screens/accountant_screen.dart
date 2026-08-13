import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../utils/constants.dart';

class AccountantScreen extends StatefulWidget {
  const AccountantScreen({super.key});

  @override
  State<AccountantScreen> createState() => _AccountantScreenState();
}

class _AccountantScreenState extends State<AccountantScreen> {
  Map<String, dynamic>? _gst;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final g = await DatabaseService.instance.getGstSummary();
    if (mounted) {
      setState(() {
        _gst = g;
        _loading = false;
      });
    }
  }

  Future<void> _exportGstr1() async {
    final g = _gst?['gstr1'];
    if (g == null) return;
    final json = const JsonEncoder.withIndent('  ').convert(g);
    await Clipboard.setData(ClipboardData(text: json));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('GSTR-1 JSON copied to clipboard')));
    }
  }

  Future<void> _logout() async {
    await context.read<AuthService>().logout();
    if (mounted) Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    final byRate = (_gst?['byRate'] as List?) ?? [];
    final b2b = _gst?['b2b'] as Map? ?? {};
    final b2c = _gst?['b2c'] as Map? ?? {};
    return Scaffold(
      appBar: AppBar(
        title: const Text('Accountant · GST'),
        actions: [
          IconButton(
            icon: const Icon(Icons.copy_all),
            tooltip: 'Export GSTR-1 JSON',
            onPressed: _exportGstr1,
          ),
          IconButton(
            icon: const Icon(Icons.dashboard),
            onPressed: () => Navigator.pushNamed(context, '/admin'),
          ),
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text('GST summary (this device)',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  _row('Invoices', '${_gst?['invoiceCount'] ?? 0}'),
                  _row('Taxable value',
                      '${AppConstants.currency}${_gst?['totalTaxable'] ?? 0}'),
                  _row('Total tax',
                      '${AppConstants.currency}${_gst?['totalTax'] ?? 0}'),
                  _row('CGST',
                      '${AppConstants.currency}${_gst?['totalCgst'] ?? 0}'),
                  _row('SGST',
                      '${AppConstants.currency}${_gst?['totalSgst'] ?? 0}'),
                  _row('Invoice value',
                      '${AppConstants.currency}${_gst?['totalInvoiceValue'] ?? 0}'),
                  const SizedBox(height: 16),
                  const Text('B2B / B2C',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  _row('B2B invoices', '${b2b['count'] ?? 0}'),
                  _row('B2B tax', '${AppConstants.currency}${b2b['tax'] ?? 0}'),
                  _row('B2C invoices', '${b2c['count'] ?? 0}'),
                  _row('B2C tax', '${AppConstants.currency}${b2c['tax'] ?? 0}'),
                  const SizedBox(height: 16),
                  const Text('Tax by rate',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  if (byRate.isEmpty)
                    const Text('No tax data yet',
                        style: TextStyle(color: Colors.black45))
                  else
                    ...byRate.map((r) {
                      final m = r as Map;
                      return Card(
                        child: ListTile(
                          title: Text('GST ${m['rate']}%'),
                          subtitle: Text(
                              'Taxable: ${AppConstants.currency}${m['taxable']}'),
                          trailing: Text(
                            '${AppConstants.currency}${m['tax']}\nC ${m['cgst']} / S ${m['sgst']}',
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _exportGstr1,
                    icon: const Icon(Icons.file_download),
                    label: const Text('Copy simplified GSTR-1 JSON'),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.black54)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
