import 'package:ecosortai/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthService validators', () {
    test('validateName enforces at least 2 trimmed characters', () {
      expect(AuthService.validateName(''), isNotNull);
      expect(AuthService.validateName(' A '), isNotNull);
      expect(AuthService.validateName('  Faizan  '), isNull);
    });

    test('validateEmail accepts valid emails and rejects malformed ones', () {
      expect(AuthService.validateEmail(''), isNotNull);
      expect(AuthService.validateEmail('not-an-email'), isNotNull);
      expect(AuthService.validateEmail('user@domain'), isNotNull);
      expect(AuthService.validateEmail('  User@Example.COM '), isNull);
    });

    test('validatePassword enforces minimum length of 6', () {
      expect(AuthService.validatePassword('12345'), isNotNull);
      expect(AuthService.validatePassword('123456'), isNull);
    });

    test('displayFirstName falls back gracefully for null user', () {
      expect(AuthService.displayFirstName(null), 'there');
    });
  });
}
