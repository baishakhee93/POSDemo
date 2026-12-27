import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart' show Size, TextField, Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

import 'package:pos_sample/main.dart';
import 'package:pos_sample/repositories/portal_accounts.dart';

base class FakeSharedPreferencesAsyncPlatform
    extends SharedPreferencesAsyncPlatform {
  final Map<String, Object> store = {};

  @override
  Future<void> setString(
      String key, String value, SharedPreferencesOptions options) async {
    store[key] = value;
  }

  @override
  Future<String?> getString(
      String key, SharedPreferencesOptions options) async {
    return store[key] as String?;
  }

  @override
  Future<bool?> getBool(String key, SharedPreferencesOptions options) async {
    return store[key] as bool?;
  }

  @override
  Future<void> setBool(
      String key, bool value, SharedPreferencesOptions options) async {
    store[key] = value;
  }

  @override
  Future<double?> getDouble(
      String key, SharedPreferencesOptions options) async {
    return store[key] as double?;
  }

  @override
  Future<void> setDouble(
      String key, double value, SharedPreferencesOptions options) async {
    store[key] = value;
  }

  @override
  Future<int?> getInt(String key, SharedPreferencesOptions options) async {
    return store[key] as int?;
  }

  @override
  Future<void> setInt(
      String key, int value, SharedPreferencesOptions options) async {
    store[key] = value;
  }

  @override
  Future<void> setStringList(
      String key, List<String> value, SharedPreferencesOptions options) async {
    store[key] = value;
  }

  @override
  Future<List<String>?> getStringList(
      String key, SharedPreferencesOptions options) async {
    return store[key] as List<String>?;
  }

  @override
  Future<void> clear(ClearPreferencesParameters parameters,
      SharedPreferencesOptions options) async {
    store.clear();
  }

  @override
  Future<Map<String, Object>> getPreferences(
      GetPreferencesParameters parameters,
      SharedPreferencesOptions options) async {
    return store;
  }

  @override
  Future<Set<String>> getKeys(GetPreferencesParameters parameters,
      SharedPreferencesOptions options) async {
    return store.keys.toSet();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        FakeSharedPreferencesAsyncPlatform();
  });

  testWidgets('Portal buttons open vendor and admin screens', (tester) async {
    tester.view.physicalSize = const Size(1360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const BaishakheeMarketApp());
    await tester.pumpAndSettle();

    expect(find.text('Choose your portal'), findsOneWidget);
    await tester.tap(find.text('Open Vendor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fill demo credentials'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Seller Dashboard'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Super Admin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fill demo credentials'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Super Admin Dashboard'), findsOneWidget);
  });

  testWidgets('Vendor and user can register and sign in after approval',
      (tester) async {
    tester.view.physicalSize = const Size(1360, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const BaishakheeMarketApp());
    await tester.pumpAndSettle();

    for (final role in [PortalRole.vendor, PortalRole.customer]) {
      final vendor = role == PortalRole.vendor;
      final email = role.name + '@signup.example.test';
      const password = 'DemoSignup123!';
      await tester.tap(find.text('Open ' + role.label));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create an account'));
      await tester.pumpAndSettle();

      Future<void> fill(String label, String value) async {
        final field = find.byWidgetPredicate((widget) =>
            widget is TextField && widget.decoration?.labelText == label);
        await tester.ensureVisible(field);
        await tester.enterText(field, value);
      }

      await fill(vendor ? 'Store name' : 'Full name', 'Sample ' + role.label);
      if (vendor) {
        await fill('Owner name', 'Demo Owner');
        await fill('Business category', 'Grocery');
      }
      await fill('Phone', '9000000000');
      await fill('City and state', 'Bengaluru, KA');
      await fill(vendor ? 'Business address' : 'Address', 'Demo Market Road');
      await fill('Email', email);
      await fill('Password', password);
      await tester.ensureVisible(find.text('Submit for approval'));
      await tester.tap(find.text('Submit for approval'));
      await tester.pumpAndSettle();
      expect(find.text('Registration submitted'), findsOneWidget);

      await fill('Password', password);
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Your account is pending Super Admin approval.'),
          findsOneWidget);

      final service = PortalAccounts.instance;
      final account = (await service.accounts(vendor))
          .singleWhere((row) => row['email'] == email);
      await service.decide(account['id'] as String, vendor, true, '');
      await service.signIn(role, email, password);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Compact storefront loads without SQLite and records a COD order',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const BaishakheeMarketApp());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Open User'), 280);
    await tester.tap(find.text('Open User'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fill demo credentials'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'milk');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Fresh Cow Milk'), 180,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Add'));
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cart', skipOffstage: true).last);
    await tester.pumpAndSettle();
    expect(find.text('Cart & Checkout'), findsOneWidget);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byType(TextField), 'Demo Buyer, Bengaluru 560076');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final checkout = find.textContaining('Place demo order');
    await tester.ensureVisible(checkout);
    await tester.tap(checkout);
    await tester.pumpAndSettle();
    expect(find.text('PLACED'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, skip: !kIsWeb);
}
