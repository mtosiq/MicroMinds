import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:MicroMinds/src/services/firebase_kitchen_store.dart';
import 'package:MicroMinds/src/viewmodels/kitchen_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('persists collection items and water intake', () async {
    final viewModel = KitchenViewModel();
    await viewModel.initialize();

    expect(await viewModel.addItem('pantry', 'Rice'), isTrue);
    expect(await viewModel.addItem('pantry', 'rice'), isFalse);
    await viewModel.addWater();

    expect(viewModel.items('pantry'), ['Rice']);
    expect(viewModel.waterLitres, 0.25);

    final restored = KitchenViewModel();
    await restored.initialize();

    expect(restored.items('pantry'), ['Rice']);
    expect(restored.waterLitres, 0.25);

    await restored.removeItem('pantry', 'Rice');
    expect(restored.items('pantry'), isEmpty);
  });

  test('saves kitchen state under the signed-in user', () async {
    final remoteStore = _FakeKitchenRemoteStore();
    final viewModel = KitchenViewModel(remoteStore: remoteStore);
    await viewModel.initialize();

    await viewModel.addItem('grocery', 'Tomatoes');
    await viewModel.addWater();

    expect(remoteStore.savedUserId, 'user-123');
    expect(
      remoteStore.savedValue,
      containsPair('lists', {
        'grocery': ['Tomatoes']
      }),
    );
    expect(
      (remoteStore.savedValue!['water'] as Map<String, Object?>)['litres'],
      0.25,
    );
  });

  test('loads realtime kitchen state for the signed-in user', () async {
    final remoteStore = _FakeKitchenRemoteStore();
    final viewModel = KitchenViewModel(remoteStore: remoteStore);
    await viewModel.initialize();
    final dataLoaded = Completer<void>();
    viewModel.addListener(() {
      if (viewModel.items('saved').contains('Tomato Soup') &&
          viewModel.waterLitres == 0.75) {
        dataLoaded.complete();
      }
    });

    remoteStore.emit({
      'lists': {
        'saved': ['Tomato Soup'],
      },
      'water': {
        'litres': 0.75,
        'date': DateTime.now().toIso8601String().substring(0, 10),
      },
    });
    await dataLoaded.future.timeout(const Duration(seconds: 1));

    expect(viewModel.items('saved'), ['Tomato Soup']);
    expect(viewModel.waterLitres, 0.75);
  });
}

class _FakeKitchenRemoteStore implements KitchenRemoteStore {
  final _kitchenChanges =
      StreamController<Map<String, Object?>?>.broadcast(sync: true);
  Map<String, Object?>? savedValue;
  String? savedUserId;

  @override
  String? get currentUserId => 'user-123';

  @override
  Stream<String?> get userIds => const Stream<String?>.empty();

  @override
  Stream<Map<String, Object?>?> watchKitchen(String userId) =>
      _kitchenChanges.stream;

  @override
  Future<void> saveKitchen(String userId, Map<String, Object?> value) async {
    savedUserId = userId;
    savedValue = value;
  }

  void emit(Map<String, Object?>? value) => _kitchenChanges.add(value);
}
