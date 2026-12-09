import 'package:flutter_test/flutter_test.dart';
import 'package:MicroMinds/src/viewmodels/notification_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('stores notifications and restores read state', () async {
    final viewModel = NotificationViewModel();
    await viewModel.initialize();

    await viewModel.addNotification('Signed in', 'You signed in successfully.');

    expect(viewModel.notifications, hasLength(1));
    expect(viewModel.unreadCount, 1);

    final notificationId = viewModel.notifications.single.id;
    await viewModel.markAsRead(notificationId);

    final restoredViewModel = NotificationViewModel();
    await restoredViewModel.initialize();

    expect(restoredViewModel.notifications.single.isRead, isTrue);
    expect(restoredViewModel.unreadCount, 0);

    await restoredViewModel.clearAll();
    expect(restoredViewModel.notifications, isEmpty);
  });
}
