import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:elibra_app/app/app.dart';
import 'package:elibra_app/core/auth/token_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TokenStore.instance.load();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const ElibraApp());
}
