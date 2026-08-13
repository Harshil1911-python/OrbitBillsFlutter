class Client {
  final int? id;
  final String name;
  final String email;
  final String phone;
  final String address;
  final String gstin;
  final String notes;
  final double creditBalance;
  final String? createdAt;

  Client({
    this.id,
    required this.name,
    this.email = '',
    this.phone = '',
    this.address = '',
    this.gstin = '',
    this.notes = '',
    this.creditBalance = 0,
    this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'gstin': gstin,
        'notes': notes,
        'credit_balance': creditBalance,
        'created_at': createdAt ?? DateTime.now().toIso8601String(),
      };

  factory Client.fromMap(Map<String, dynamic> m) => Client(
        id: m['id'] as int?,
        name: m['name'] as String? ?? '',
        email: m['email'] as String? ?? '',
        phone: m['phone'] as String? ?? '',
        address: m['address'] as String? ?? '',
        gstin: m['gstin'] as String? ?? '',
        notes: m['notes'] as String? ?? '',
        creditBalance: (m['credit_balance'] as num?)?.toDouble() ?? 0,
        createdAt: m['created_at'] as String?,
      );
}
