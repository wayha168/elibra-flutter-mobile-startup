import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:elibra_app/app/app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Login page shows E-Libra branding', (WidgetTester tester) async {
    await tester.pumpWidget(const ElibraApp());
    await tester.pump();

    expect(find.textContaining('E-Libra'), findsWidgets);
    expect(find.text('Sign in'), findsOneWidget);
  });
}
