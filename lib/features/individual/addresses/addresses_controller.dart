import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/address.dart';
import '../../../core/services/address_service.dart';
import '../../shared/providers/auth_provider.dart';

/// Addresses of the signed-in user (empty when signed out). Watches the user id
/// so a different user never sees the previous user's addresses.
class AddressesController extends AsyncNotifier<List<Address>> {
  AddressService get _service => ref.read(addressServiceProvider);

  @override
  Future<List<Address>> build() async {
    final userId = ref.watch(authProvider.select((u) => u?.userId));
    if (userId == null) return const [];
    return _service.getMyAddresses();
  }

  /// (Re)loads the list; failures end up in [state] as AsyncError.
  Future<void> load() async {
    final userId = _userId;
    if (userId == null) {
      state = const AsyncData([]);
      return;
    }
    state = const AsyncLoading<List<Address>>().copyWithPrevious(state);
    final result = await AsyncValue.guard(_service.getMyAddresses);
    if (userId == _userId) state = result;
  }

  Future<Address> add(AddressInput input) async {
    late Address created;
    await _mutate(() async {
      created = await _service.create(input);
      return [..._current, created];
    });
    return created;
  }

  Future<void> edit(int id, AddressInput input) => _mutate(() async {
    final updated = await _service.update(id, input);
    return [for (final a in _current) a.id == id ? updated : a];
  });

  Future<void> remove(int id) => _mutate(() async {
    await _service.delete(id);
    return [
      for (final a in _current)
        if (a.id != id) a,
    ];
  });

  int? get _userId => ref.read(authProvider)?.userId;

  List<Address> get _current => state.valueOrNull ?? const [];

  /// Keeps the previous list visible while in flight; on failure restores it
  /// and rethrows. Results for a user who signed out meanwhile are dropped.
  Future<void> _mutate(Future<List<Address>> Function() action) async {
    final userId = _userId;
    final previous = state;
    state = const AsyncLoading<List<Address>>().copyWithPrevious(previous);
    try {
      final result = await action();
      if (userId == _userId) state = AsyncData(result);
    } catch (_) {
      if (userId == _userId) state = previous;
      rethrow;
    }
  }
}

final addressesProvider =
    AsyncNotifierProvider<AddressesController, List<Address>>(
      AddressesController.new,
    );
