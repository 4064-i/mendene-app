import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendene/main.dart';

void main() {
  testWidgets('MendeneApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: MendeneApp()));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Mendene Location'), findsWidgets);
  });
}
