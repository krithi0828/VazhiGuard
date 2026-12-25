import 'package:flutter_test/flutter_test.dart';
import 'package:vazhiguard_mobile/app.dart';

void main() {
  testWidgets('Home screen renders VazhiGuard title', (tester) async {
    await tester.pumpWidget(const VazhiGuardApp());

    expect(find.text('VazhiGuard'), findsWidgets);
    expect(
      find.text('Road-safety emergency response app for riders and bystanders.'),
      findsOneWidget,
    );
  });
}
