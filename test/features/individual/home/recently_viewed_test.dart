import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/features/individual/home/recently_viewed.dart';

Product _p(int id) =>
    Product(id: id, name: 'P$id', unitPrice: 10.0 + id, stockQuantity: 1);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer c;

  ProviderContainer fresh() {
    final x = ProviderContainer();
    addTearDown(x.dispose);
    return x;
  }

  Future<List<int>> ids(ProviderContainer x) async =>
      (await x.read(recentlyViewedProvider.future)).map((p) => p.id).toList();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    c = fresh();
  });

  test('starts empty', () async {
    expect(await ids(c), isEmpty);
  });

  test('most recent first, deduped (re-viewing moves to the front)', () async {
    final n = c.read(recentlyViewedProvider.notifier);
    await n.record(_p(1));
    await n.record(_p(2));
    await n.record(_p(3));
    await n.record(_p(1));
    expect(await ids(c), [1, 3, 2]);
  });

  test('keeps the snapshot fresh when a product is viewed again', () async {
    final n = c.read(recentlyViewedProvider.notifier);
    await n.record(_p(1));
    await n.record(
      Product(id: 1, name: 'Renamed', unitPrice: 99, stockQuantity: 1),
    );
    final list = await c.read(recentlyViewedProvider.future);
    expect(list.single.name, 'Renamed');
    expect(list.single.unitPrice, 99);
  });

  test('caps the list at $recentlyViewedMax like the web', () async {
    final n = c.read(recentlyViewedProvider.notifier);
    for (var i = 1; i <= recentlyViewedMax + 3; i++) {
      await n.record(_p(i));
    }
    final got = await ids(c);
    expect(got, hasLength(recentlyViewedMax));
    expect(got.first, recentlyViewedMax + 3);
    expect(got, isNot(contains(1)));
  });

  test('persists on the device and survives a restart', () async {
    await c.read(recentlyViewedProvider.notifier).record(_p(4));
    await c.read(recentlyViewedProvider.notifier).record(_p(5));
    expect(await ids(fresh()), [5, 4]);
  });

  test('broken stored data reads as empty instead of failing', () async {
    SharedPreferences.setMockInitialValues({recentlyViewedKey: '{oops'});
    expect(await ids(fresh()), isEmpty);
  });

  test('skips individual bad entries but keeps good ones', () async {
    SharedPreferences.setMockInitialValues({
      recentlyViewedKey: jsonEncode([
        {'nope': true},
        _p(8).toJson(),
      ]),
    });
    expect(await ids(fresh()), [8]);
  });
}
