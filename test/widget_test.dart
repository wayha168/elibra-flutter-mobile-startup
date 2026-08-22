import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:elibra_app/app/app.dart';
import 'package:elibra_app/features/auth/presentation/login_page.dart';
import 'package:elibra_app/features/intro/presentation/first_access_intro_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      FirstAccessIntroPage.seenKey: true,
    });
    LoginPage.initializeGoogleSignIn = false;
  });

  tearDown(() {
    LoginPage.initializeGoogleSignIn = true;
  });

  testWidgets('Login page shows E-Libra branding', (WidgetTester tester) async {
    await tester.pumpWidget(const ElibraApp());
    await tester.pump();

    expect(find.textContaining('E-Libra'), findsWidgets);
    expect(find.text('Sign in'), findsOneWidget);
  });
}
