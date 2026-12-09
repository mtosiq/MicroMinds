import 'package:flutter_test/flutter_test.dart';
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
}
