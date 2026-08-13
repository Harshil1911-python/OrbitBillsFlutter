import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../utils/constants.dart';
import '../services/notification_service.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  Map<String, dynamic>? _stats;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final s = await DatabaseService.instance.getOverview();
    if (mounted) {
      setState(() {
        _stats = s;
        _loading = false;
      });
    }
  }

  Future<void> _logout() async {
    await context.read<AuthService>().logout();
    if (mounted) Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin · OrbitBills'),
        actions: [
          if (auth.isMaster || auth.role == 'admin')
            IconButton(
              tooltip: 'Open Billing',
              icon: const Icon(Icons.point_of_sale),
              onPressed: () => Navigator.pushNamed(context, '/billing'),
            ),
          IconButton(
            tooltip: 'Accountant',
            icon: const Icon(Icons.account_balance),
            onPressed: () => Navigator.pushNamed(context, '/accountant'),
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Hello, ${auth.user?.name ?? "Admin"}',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(auth.user?.email ?? '',
                      style: const TextStyle(color: Colors.black54)),
                  const SizedBox(height: 20),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.4,
                    children: [
                      _StatCard(
                          label: 'Products',
                          value: '${_stats?['products'] ?? 0}',
                          icon: Icons.inventory_2,
                          color: Colors.indigo),
                      _StatCard(
                          label: 'Clients',
                          value: '${_stats?['clients'] ?? 0}',
                          icon: Icons.people,
                          color: Colors.teal),
                      _StatCard(
                          label: 'Invoices',
                          value: '${_stats?['invoices'] ?? 0}',
                          icon: Icons.receipt,
                          color: Colors.deepOrange),
                      _StatCard(
                          label: 'Low stock',
                          value: '${_stats?['lowStock'] ?? 0}',
                          icon: Icons.warning_amber,
                          color: Colors.redAccent),
                      _StatCard(
                          label: 'Revenue (paid)',
                          value:
                              '${AppConstants.currency}${(_stats?['revenuePaid'] as num?)?.toStringAsFixed(0) ?? 0}',
                          icon: Icons.payments,
                          color: Colors.green),
                      _StatCard(
                          label: 'To receive',
                          value:
                              '${AppConstants.currency}${(_stats?['moneyToReceive'] as num?)?.toStringAsFixed(0) ?? 0}',
                          icon: Icons.hourglass_bottom,
                          color: Colors.amber.shade800),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text('Quick actions',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _ActionChip(
                        icon: Icons.inventory_2,
                        label: 'Products',
                        onTap: () =>
                            Navigator.pushNamed(context, '/products')
                                .then((_) => _load()),
                      ),
                      _ActionChip(
                        icon: Icons.people,
                        label: 'Clients',
                        onTap: () =>
                            Navigator.pushNamed(context, '/clients')
                                .then((_) => _load()),
                      ),
                      _ActionChip(
                        icon: Icons.receipt_long,
                        label: 'Invoices',
                        onTap: () =>
                            Navigator.pushNamed(context, '/invoices')
                                .then((_) => _load()),
                      ),
                      _ActionChip(
                        icon: Icons.point_of_sale,
                        label: 'Billing POS',
                        onTap: () =>
                            Navigator.pushNamed(context, '/billing')
                                .then((_) => _load()),
                      ),
                      _ActionChip(
                        icon: Icons.account_balance,
                        label: 'GST / Accountant',
                        onTap: () =>
                            Navigator.pushNamed(context, '/accountant'),
                      ),
                      _ActionChip(
                        icon: Icons.apps,
                        label: 'More modules',
                        onTap: () =>
                            Navigator.pushNamed(context, '/more'),
                      ),
                      _ActionChip(
                        icon: Icons.bar_chart,
                        label: 'Analytics',
                        onTap: () =>
                            Navigator.pushNamed(context, '/charts'),
                      ),
                      _ActionChip(
                        icon: Icons.design_services,
                        label: 'Invoice layout',
                        onTap: () =>
                            Navigator.pushNamed(context, '/invoice_layout'),
                      ),
                      _ActionChip(
                        icon: Icons.notifications_active,
                        label: 'Scan alerts',
                        onTap: () async {
                          final n = await NotificationService.instance.scanAndNotify();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(n == 0
                                  ? 'No due invoices or low stock'
                                  : 'Sent $n local notification(s)'),
                            ));
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Data is stored in local SQLite on this device. '
                    'No server required.',
                    style: TextStyle(fontSize: 12, color: Colors.black45),
                  ),
                ],
              ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(value,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text(label, style: const TextStyle(color: Colors.black54)),
          ],
        ),
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ActionChip(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      onPressed: onTap,
    );
  }
}
