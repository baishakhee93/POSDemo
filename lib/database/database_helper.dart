import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../api/ipypos_api.dart';

typedef Json = Map<String, dynamic>;

const pendingKey = 'bishakhee.pending.sqlite.v1';

String money(int paise) => (paise / 100).toStringAsFixed(2);

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  final _prefs = SharedPreferencesAsync();
  static const _catalogKey = 'baishakheemarket.web.catalog';
  static const _ordersKey = 'baishakheemarket.web.orders';

  static const defaultProducts = [
    {
      'id': 'p1',
      'name': 'Red Rice (Kerala Matta)',
      'category': 'Atta & Rice',
      'unit': '1 kg',
      'pricePaise': 9800,
      'icon': '🌾',
    },
    {
      'id': 'p2',
      'name': 'Fresh Cow Milk',
      'category': 'Dairy',
      'unit': '1 L',
      'pricePaise': 5600,
      'icon': '🥛',
    },
    {
      'id': 'p3',
      'name': 'Assam Tea',
      'category': 'Tea & Beverages',
      'unit': '250 g',
      'pricePaise': 6200,
      'icon': '🍵',
    },
    {
      'id': 'p4',
      'name': 'Aashirvaad Atta',
      'category': 'Atta & Rice',
      'unit': '5 kg',
      'pricePaise': 29900,
      'icon': '🌾',
    },
    {
      'id': 'p5',
      'name': 'Fortune Sunflower Oil',
      'category': 'Oils & Ghee',
      'unit': '1 L',
      'pricePaise': 16500,
      'icon': '🌻',
    },
    {
      'id': 'p6',
      'name': 'Toor Dal',
      'category': 'Grocery',
      'unit': '1 kg',
      'pricePaise': 13800,
      'icon': '🫘',
    },
    {
      'id': 'p7',
      'name': 'Tata Salt Iodised',
      'category': 'Grocery',
      'unit': '1 kg',
      'pricePaise': 2800,
      'icon': '🧂',
    },
    {
      'id': 'p8',
      'name': 'Sugar',
      'category': 'Grocery',
      'unit': '1 kg',
      'pricePaise': 4900,
      'icon': '🍚',
    },
  ];

  Future<List<Json>> _readWeb(
    String key, [
    List<Json> defaults = const [],
  ]) async {
    final raw = await _prefs.getString(key);
    return raw == null
        ? defaults.map(Json.of).toList()
        : (jsonDecode(raw) as List)
            .map((row) => Json.from(row as Map))
            .toList();
  }

  Future<void> _upsertWeb(
    String key,
    String id,
    Json row, [
    List<Json> defaults = const [],
  ]) async {
    final rows = await _readWeb(key, defaults);
    rows.removeWhere((item) => item[id] == row[id]);
    rows.add(row);
    await _prefs.setString(key, jsonEncode(rows));
  }

  Future<void> saveProduct(Json product) async {
    try {
      await ProductService().addProduct(product);
    } catch (_) {
      try {
        await ProductService().updateProduct(product['id'].toString(), product);
      } catch (_) {}
    }
    if (kIsWeb) {
      await _upsertWeb(_catalogKey, 'id', product, defaultProducts);
      return;
    }
    final db = await database;
    await db.insert(
      'catalog',
      product,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteProduct(String id) async {
    if (kIsWeb) {
      final rows = await _readWeb(_catalogKey, defaultProducts);
      rows.removeWhere((item) => item['id'].toString() == id);
      await _prefs.setString(_catalogKey, jsonEncode(rows));
      return;
    }
    final db = await database;
    await db.delete(
      'catalog',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updateFulfillment(String orderId, String status) async {
    if (kIsWeb) {
      final rows = await _readWeb(_ordersKey);
      final order = rows.firstWhere((row) => row['orderId'] == orderId);
      order['fulfillmentStatus'] = status;
      await _prefs.setString(_ordersKey, jsonEncode(rows));
      return;
    }
    final db = await database;
    await db.update(
      'orders',
      {'fulfillmentStatus': status},
      where: 'orderId = ?',
      whereArgs: [orderId],
    );
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('bishakhee_market.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 4,
      onCreate: _createDB,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE orders ADD COLUMN payerName TEXT');
        }
        if (oldVersion < 3) {
          await db.execute(
            'ALTER TABLE orders ADD COLUMN fulfillmentStatus TEXT',
          );
          await db.execute(
            "UPDATE orders SET fulfillmentStatus = paymentStatus, paymentStatus = 'LEGACY' WHERE paymentStatus IN ('PACKED', 'SHIPPED')",
          );
          for (final column in ['stock INTEGER', 'tax REAL', 'discount REAL']) {
            await db.execute('ALTER TABLE catalog ADD COLUMN $column');
          }
        }
        if (oldVersion < 4) {
          await db.execute('ALTER TABLE catalog ADD COLUMN category TEXT');
        }
      },
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE catalog (
        id TEXT PRIMARY KEY,
        name TEXT,
        category TEXT,
        unit TEXT,
        pricePaise INTEGER,
        stock INTEGER,
        tax REAL,
        discount REAL,
        icon TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE orders (
        orderId TEXT PRIMARY KEY,
        amount REAL,
        paymentStatus TEXT,
        fulfillmentStatus TEXT,
        paytmTransactionId TEXT,
        paymentMode TEXT,
        payerName TEXT,
        createdAt INTEGER,
        cartJson TEXT
      )
    ''');

    final batch = db.batch();
    for (final prod in defaultProducts) {
      batch.insert(
        'catalog',
        prod,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<Map<String, dynamic>>> getCatalog() async {
    try {
      final res = await ProductService().listProducts();
      List items = [];
      if (res is List) {
        items = res;
      } else if (res is Map) {
        items = res['content'] ?? res['items'] ?? res['data'] ?? [];
      }
      if (items.isNotEmpty) {
        return items.map((e) {
          final map = Map<String, dynamic>.from(e as Map);
          map['id'] = map['id']?.toString() ?? 'p1';
          map['name'] = map['name'] ?? 'Product';
          map['category'] = map['category'] ??
              map['categoryName'] ??
              map['businessCategory'] ??
              (map['id'] == 'p2'
                  ? 'Dairy'
                  : map['id'] == 'p3'
                      ? 'Tea & Beverages'
                      : map['id'] == 'p1' || map['id'] == 'p4'
                          ? 'Atta & Rice'
                          : map['id'] == 'p5'
                              ? 'Oils & Ghee'
                              : 'Grocery');
          map['categoryName'] = map['categoryName'] ?? map['category'];
          map['unit'] = map['unit'] ?? map['sku'] ?? '1 unit';
          final rawPrice = map['pricePaise'] ?? map['price'];
          if (rawPrice is num) {
            map['pricePaise'] =
                rawPrice < 1000 ? (rawPrice * 100).round() : rawPrice.toInt();
          } else {
            map['pricePaise'] = 9800;
          }
          map['icon'] = map['icon'] ?? '🛍️';
          return map;
        }).toList();
      }
    } catch (_) {}

    List<Map<String, dynamic>> local = [];
    if (kIsWeb) {
      local = await _readWeb(_catalogKey, defaultProducts);
    } else {
      try {
        final db = await instance.database;
        local = await db.query('catalog');
        if (local.isEmpty) {
          for (final prod in defaultProducts) {
            await db.insert('catalog', prod,
                conflictAlgorithm: ConflictAlgorithm.replace);
          }
          local = defaultProducts;
        }
      } catch (_) {
        local = defaultProducts;
      }
    }
    return local.isEmpty ? defaultProducts : local;
  }

  Future<List<String>> getCategories() async {
    try {
      final res = await StorefrontService().listStorefrontCategories();
      List items = [];
      if (res is List) {
        items = res;
      } else if (res is Map) {
        items = res['content'] ?? res['items'] ?? res['data'] ?? [];
      }
      if (items.isNotEmpty) {
        return items
            .map((e) {
              if (e is String) return e;
              if (e is Map) {
                return e['name']?.toString() ??
                    e['title']?.toString() ??
                    e['category']?.toString() ??
                    '';
              }
              return e.toString();
            })
            .where((s) => s.isNotEmpty)
            .toList();
      }
    } catch (_) {
      try {
        final res = await CategoryService().listCategories();
        List items = [];
        if (res is List) {
          items = res;
        } else if (res is Map) {
          items = res['content'] ?? res['items'] ?? res['data'] ?? [];
        }
        if (items.isNotEmpty) {
          return items
              .map((e) {
                if (e is String) return e;
                if (e is Map) {
                  return e['name']?.toString() ??
                      e['title']?.toString() ??
                      e['category']?.toString() ??
                      '';
                }
                return e.toString();
              })
              .where((s) => s.isNotEmpty)
              .toList();
        }
      } catch (_) {}
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> getCategoryObjects() async {
    try {
      final res = await StorefrontService().listStorefrontCategories();
      List items = [];
      if (res is List) {
        items = res;
      } else if (res is Map) {
        items = res['content'] ?? res['items'] ?? res['data'] ?? [];
      }
      if (items.isNotEmpty) {
        return items.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (_) {
      try {
        final res = await CategoryService().listCategories();
        List items = [];
        if (res is List) {
          items = res;
        } else if (res is Map) {
          items = res['content'] ?? res['items'] ?? res['data'] ?? [];
        }
        if (items.isNotEmpty) {
          return items.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        }
      } catch (_) {}
    }
    return [];
  }

  Future<void> saveOrder(Map<String, dynamic> order) async {
    try {
      await SalesService().createOrder(order);
    } catch (_) {}
    if (kIsWeb) {
      await _upsertWeb(_ordersKey, 'orderId', order);
      return;
    }
    final db = await instance.database;
    await db.insert(
      'orders',
      order,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getOrders() async {
    try {
      final res = await SalesService().listOrders();
      List items = [];
      if (res is List) {
        items = res;
      } else if (res is Map) {
        items = res['content'] ?? res['items'] ?? res['data'] ?? [];
      }
      if (items.isNotEmpty) {
        return items.map((e) {
          final map = Map<String, dynamic>.from(e as Map);
          map['orderId'] =
              map['orderId']?.toString() ?? map['id']?.toString() ?? 'ord1';
          map['amount'] = map['amount'] ?? map['totalAmount'] ?? 0.0;
          map['paymentMode'] =
              map['paymentMode'] ?? map['paymentMethod'] ?? 'CASH_ON_DELIVERY';
          map['fulfillmentStatus'] =
              map['fulfillmentStatus'] ?? map['status'] ?? 'PLACED';
          map['createdAt'] = map['createdAt'] is int
              ? map['createdAt']
              : DateTime.now().millisecondsSinceEpoch;
          return map;
        }).toList();
      }
    } catch (_) {}
    if (kIsWeb) {
      return (await _readWeb(_ordersKey))
        ..sort(
          (a, b) => ((b['createdAt'] ?? 0) as num)
              .compareTo((a['createdAt'] ?? 0) as num),
        );
    }
    try {
      final db = await instance.database;
      return await db.query('orders', orderBy: 'createdAt DESC');
    } catch (_) {
      return [];
    }
  }
}
