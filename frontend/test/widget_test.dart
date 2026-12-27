import 'package:flutter_test/flutter_test.dart';
import 'package:dealpulse_jo/main.dart';
import 'package:dealpulse_jo/services/api_client.dart';

void main() {
  testWidgets('DealPulseApp renders Linear Fintech Glass shell, floating dock, and switches',
      (WidgetTester tester) async {
    final api = ApiClient();
    await tester.pumpWidget(DealPulseApp(api: api));
    expect(find.text('DealPulse JO'), findsOneWidget);
    expect(find.text('Jordan Tech'), findsOneWidget);
    expect(find.text('Temu'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Temu Vet'), findsOneWidget);
  });
}
