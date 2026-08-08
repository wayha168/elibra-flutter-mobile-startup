import 'package:elibra_app/core/auth/auth_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthUser', () {
    test('fromJson maps subscribe + nested role', () {
      final user = AuthUser.fromJson({
        'id': 'u1',
        'email': 'reader@elibra.test',
        'name': 'Reader One',
        'user_subscribe': true,
        'status': 'active',
        'role': {'name': 'user'},
      });

      expect(user.id, 'u1');
      expect(user.displayName, 'Reader One');
      expect(user.initial, 'R');
      expect(user.userSubscribe, isTrue);
      expect(user.roleName, 'user');
      expect(user.isUserRole, isTrue);
    });

    test('displayName falls back to email local-part', () {
      final user = AuthUser.fromJson({
        'id': 'u2',
        'email': 'vehas@example.com',
      });
      expect(user.displayName, 'vehas');
      expect(user.initial, 'V');
    });

    test('blocks admin roles', () {
      final admin = AuthUser.fromJson({
        'id': 'a1',
        'email': 'admin@example.com',
        'role': {'name': 'admin'},
      });
      expect(admin.isUserRole, isFalse);
    });

    test('allows opaque role_id without role name', () {
      final user = AuthUser.fromJson({
        'id': 'u3',
        'email': 'opaque@example.com',
        'role_id': '019ece48-aaaa-bbbb-cccc-ddddeeeeffff',
      });
      expect(user.isUserRole, isTrue);
    });
  });
}
