import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../api/ipypos_api.dart';

enum PortalRole {
  admin('Super Admin', 'admin@pos.local', 'Admin@123'),
  vendor('Vendor', 'vendor@pos.local', 'Vendor@123'),
  customer('User', 'user@pos.local', 'Customer@123');

  const PortalRole(this.label, this.demoEmail, this.demoPassword);
  final String label;
  final String demoEmail;
  final String demoPassword;
}

typedef PortalRow = Map<String, dynamic>;

class PortalAccounts {
  static final instance = PortalAccounts();
  static const live = true;
  static const _key = 'baishakheemarket.portal.accounts.v1';
  final _prefs = SharedPreferencesAsync();
  final _admin = AdminService();

  PortalRow _seed(PortalRole role, String name, String id, String status,
          String location,
          {String category = 'Grocery & Daily Needs', String? owner}) =>
      {
        'id': id,
        'name': name,
        'role': role.name,
        'status': status,
        'email': '$id@example.test',
        'phone': '+91 00000 00000',
        'address': location,
        'location': location,
        'category': category,
        'ownerName': owner ?? name,
        'createdAt': '2025-01-22T10:24:00',
        'activity': <PortalRow>[],
      };

  Future<List<PortalRow>> _read() async {
    final saved = await _prefs.getString(_key);
    if (saved != null) return rows(jsonDecode(saved));
    return [
      _seed(PortalRole.admin, 'Super Admin', 'admin', 'APPROVED',
          'Bengaluru, KA'),
      _seed(PortalRole.vendor, 'Lakshmi Grocery', 'vendor', 'APPROVED',
          'Chennai, TN'),
      _seed(PortalRole.customer, 'Demo Customer', 'user', 'APPROVED',
          'Bengaluru, KA'),
      _seed(PortalRole.vendor, 'Sharma Kirana Store', 'sharma', 'PENDING',
          'Noida, UP',
          owner: 'Rakesh Sharma'),
      _seed(PortalRole.vendor, 'Sri Balaji Electronics', 'balaji', 'PENDING',
          'Bengaluru, KA',
          category: 'Electronics & Appliances'),
      _seed(PortalRole.vendor, 'Apna Fashion Hub', 'apna', 'PENDING',
          'Jaipur, RJ',
          category: 'Apparel & Accessories'),
      _seed(PortalRole.customer, 'Aarav Singh', 'aarav', 'PENDING', 'Delhi'),
      _seed(PortalRole.customer, 'Priya Kapoor', 'priya', 'PENDING',
          'Mumbai, MH'),
      _seed(PortalRole.customer, 'Rahul Khandelwal', 'rahul', 'PENDING',
          'Pune, MH'),
    ];
  }

  Future<void> register(PortalRole role, PortalRow fields) async {
    if (role == PortalRole.admin)
      throw StateError('Admin accounts are provisioned separately.');

    final api = AccountService();
    await (role == PortalRole.vendor
        ? api.registerVendor(fields)
        : api.registerCustomer(fields));

    try {
      final list = await _read();
      final id = fields['email']?.toString().split('@').first ??
          'user_${DateTime.now().millisecondsSinceEpoch}';
      list.removeWhere((r) => r['id'] == id || r['email'] == fields['email']);
      list.insert(0, {
        'id': id,
        'name': fields['name'] ?? fields['ownerName'] ?? 'New User',
        'role': role.name,
        'status': 'PENDING',
        'email': fields['email'] ?? '',
        'phone': fields['phone'] ?? '+91 00000 00000',
        'address': fields['address'] ?? fields['location'] ?? '',
        'location': fields['location'] ?? '',
        'category': fields['category'] ?? 'Grocery & Daily Needs',
        'ownerName': fields['ownerName'] ?? fields['name'] ?? '',
        'createdAt': DateTime.now().toIso8601String(),
        'activity': <PortalRow>[],
      });
      await _prefs.setString(_key, jsonEncode(list));
    } catch (_) {}

    final prefs = SharedPreferencesAsync();
    await prefs.setString(
        'baishakheemarket.user.name',
        fields['name']?.toString() ??
            fields['ownerName']?.toString() ??
            'Priya Menon');
    await prefs.setString(
        'baishakheemarket.user.email', fields['email']?.toString() ?? '');
    await prefs.setString('baishakheemarket.user.image',
        fields['imageUrl']?.toString() ?? fields['logoUrl']?.toString() ?? '');
  }

  Future<void> signIn(PortalRole role, String email, String password) async {
    await AuthService().login(email, password);
    final profile = object(await AccountService().getCurrentProfile());

    final prefs = SharedPreferencesAsync();
    await prefs.setString(
        'baishakheemarket.user.name',
        profile['fullName']?.toString() ??
            profile['name']?.toString() ??
            'Priya Menon');
    await prefs.setString(
        'baishakheemarket.user.email', profile['email']?.toString() ?? email);
    await prefs.setString(
        'baishakheemarket.user.image',
        profile['imageUrl']?.toString() ??
            profile['avatarUrl']?.toString() ??
            '');
  }

  Future<void> signOut() async {
    try {
      await AuthService().logout();
    } catch (_) {
      // AuthService clears the token even if the server is unreachable.
    }
  }

  Future<List<PortalRow>> accounts(bool vendor) async {
    try {
      return rows(await (vendor
          ? _admin.listVendors(status: null)
          : _admin.listCustomers(status: null)));
    } catch (_) {
      if (live) rethrow;
    }
    return (await _read())
        .where((r) => r['role'] == (vendor ? 'vendor' : 'customer'))
        .toList();
  }

  Future<PortalRow> details(String id, bool vendor) async {
    try {
      return object(
          await (vendor ? _admin.getVendor(id) : _admin.getCustomer(id)));
    } catch (_) {
      if (live) rethrow;
    }
    return (await _read()).firstWhere((row) => row['id'] == id);
  }

  Future<void> decide(
      String id, bool vendor, bool approve, String reason) async {
    try {
      final data = {
        'status': approve ? 'APPROVED' : 'REJECTED',
        if (reason.isNotEmpty) 'reason': reason,
      };
      await (vendor
          ? _admin.decideVendor(id, data)
          : _admin.decideCustomer(id, data));
      return;
    } catch (_) {
      if (live) rethrow;
    }

    final accounts = await _read();
    final row = accounts.firstWhere((item) => item['id'] == id);
    if (row['status'] != 'PENDING')
      throw StateError('This account has already been reviewed.');
    final status = approve ? 'APPROVED' : 'REJECTED';
    row['status'] = status;
    row['activity'] = [
      {
        'title': 'Account ' + status.toLowerCase(),
        'createdAt': DateTime.now().toIso8601String(),
        'reason': reason
      },
      ...rows(row['activity']),
    ];
    await _prefs.setString(_key, jsonEncode(accounts));
  }

  Future<List<PortalRow>> activity() async {
    try {
      return rows(await _admin.listActivity());
    } catch (_) {
      if (live) rethrow;
    }
    final events = [
      for (final row in await _read())
        for (final entry in rows(row['activity']))
          {...entry, 'accountName': row['name']},
    ];
    events.sort((a, b) =>
        b['createdAt'].toString().compareTo(a['createdAt'].toString()));
    return events;
  }

  Future<PortalRow> metrics() async {
    try {
      return object(await _admin.getDashboard());
    } catch (_) {
      if (live) rethrow;
    }
    return {};
  }

  static PortalRow object(dynamic value) {
    final data = value is Map && value['data'] is Map ? value['data'] : value;
    if (data is! Map) throw const FormatException('Unexpected API response.');
    final row = Map<String, dynamic>.from(data);
    if (row['stores'] is List && (row['stores'] as List).isNotEmpty) {
      final store = row['stores'][0];
      if (store is Map) {
        row['storeName'] ??= store['name'];
        row['address'] ??= store['address'];
        row['category'] ??= store['category'];
      }
    }
    return row;
  }

  static List<PortalRow> rows(dynamic value) {
    if (value is Map)
      value = value['content'] ?? value['items'] ?? value['data'];
    if (value is Map) value = value['content'] ?? value['items'];
    if (value is! List)
      throw const FormatException('Expected a list response.');
    return value.map((item) {
      final row = Map<String, dynamic>.from(item as Map);
      if (row['stores'] is List && (row['stores'] as List).isNotEmpty) {
        final store = row['stores'][0];
        if (store is Map) {
          row['storeName'] ??= store['name'];
          row['address'] ??= store['address'];
          row['category'] ??= store['category'];
        }
      }
      return row;
    }).toList();
  }
}
