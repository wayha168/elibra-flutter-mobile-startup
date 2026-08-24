import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:elibra_app/app/app.dart';
import 'package:elibra_app/core/auth/auth_api.dart';
import 'package:elibra_app/core/auth/token_store.dart';
import 'package:elibra_app/core/catalog/catalog_store.dart';
import 'package:elibra_app/core/library/library_store.dart';
import 'package:elibra_app/core/library/playlist_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TokenStore.instance.load();
  await AuthApi.instance.loadSession();
  await LibraryStore.instance.load();
  await PlaylistStore.instance.load(
    accountId: AuthApi.instance.currentUser?.id,
  );
  // Fire-and-forget so cold start isn't blocked on API; pages listen for updates.
  CatalogStore.instance.load();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const ElibraApp());
}
