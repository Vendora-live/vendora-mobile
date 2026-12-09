import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/models/product.dart';

const recentlyViewedKey = 'recentlyViewed.products';

/// Same cap as the web (`RV_MAX` in product-detail.component.ts).
const recentlyViewedMax = 10;

/// Products opened on this device, newest first, deduped by id. Like the web
/// (localStorage) it is per device, shared by guests and signed-in users.
class RecentlyViewedNotifier extends AsyncNotifier<List<Product>> {
  @override
  Future<List<Product>> build() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(
        recentlyViewedKey,
      );
      if (raw == null) return const [];
      final list = <Product>[];
      for (final e in jsonDecode(raw) as List) {
        try {
          list.add(Product.fromJson(Map<String, dynamic>.from(e as Map)));
        } catch (_) {
          // Skip an unreadable entry, keep the rest.
        }
      }
      return list;
    } catch (_) {
      // Corrupt data or no storage: the section simply stays hidden.
      return const [];
    }
  }

  /// Puts [product] first (replacing an older snapshot) and saves the list.
  Future<void> record(Product product) async {
    // Awaiting first also keeps this off the widget build/initState frame.
    final current = await future;
    final next = [
      product,
      ...current.where((p) => p.id != product.id),
    ].take(recentlyViewedMax).toList();
    state = AsyncData(next);
    try {
      await (await SharedPreferences.getInstance()).setString(
        recentlyViewedKey,
        jsonEncode(next.map((p) => p.toJson()).toList()),
      );
    } catch (_) {
      // Storage unavailable: keep the in-memory list for this session.
    }
  }
}

final recentlyViewedProvider =
    AsyncNotifierProvider<RecentlyViewedNotifier, List<Product>>(
      RecentlyViewedNotifier.new,
    );
