import 'package:elibra_app/core/library/playlist_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('playlists are isolated by account and survive reload', () async {
    SharedPreferences.setMockInitialValues({});
    final store = PlaylistStore.instance;

    await store.load(accountId: 'account-a', force: true);
    final playlist = await store.create(name: 'Reading list');
    await store.addBook(playlist.id, 'book-a');

    await store.load(accountId: 'account-b', force: true);
    expect(store.customPlaylists, isEmpty);

    await store.load(accountId: 'account-a', force: true);
    expect(store.customPlaylists, hasLength(1));
    expect(store.customPlaylists.single.bookIds, ['book-a']);
  });
}