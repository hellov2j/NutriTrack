import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutritrack_ai/app/app.dart';

void main() {
  testWidgets('App renders without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: NutriTrackApp()),
    );

    // Verify the dashboard tab is shown
    expect(find.text('Dashboard'), findsWidgets);
  });
}
