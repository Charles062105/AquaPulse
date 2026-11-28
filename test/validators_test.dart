import 'package:aquera/app/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators', () {
    test('validates email format and trims surrounding whitespace', () {
      expect(Validators.email('  customer@example.com '), isNull);
      expect(Validators.email('not-an-email'), isNotNull);
    });

    test('rejects empty required fields and accepts non-empty input', () {
      expect(Validators.requiredText('  ', label: 'name'), isNotNull);
      expect(Validators.requiredText('Aquera Customer', label: 'name'), isNull);
    });

    test('requires a phone number with at least seven characters', () {
      expect(Validators.phone('123456'), isNotNull);
      expect(Validators.phone('09123456789'), isNull);
    });

    test('accepts a full name and rejects blanks or symbols', () {
      expect(Validators.fullName('  '), isNotNull);
      expect(Validators.fullName('Maria'), isNull);
      expect(Validators.fullName("Ana-Maria Dela Cruz"), isNull);
      expect(Validators.fullName('Maria123'), isNotNull);
    });

    test('requires a new password with letters and numbers', () {
      expect(Validators.newPassword('short1'), isNotNull);
      expect(Validators.newPassword('longpassword'), isNotNull);
      expect(Validators.newPassword('aquera123'), isNull);
      expect(Validators.confirmPassword('aquera123', 'other123'), isNotNull);
      expect(Validators.confirmPassword('aquera123', 'aquera123'), isNull);
    });

    test('normalizes accepted Philippine mobile numbers', () {
      expect(Validators.philippineMobile('12345'), isNotNull);
      expect(Validators.philippineMobile('09171234567'), isNull);
      expect(
        Validators.normalizePhilippineMobile('+63 917-123-4567'),
        '09171234567',
      );
      expect(Validators.normalizePhilippineMobile('9171234567'), '09171234567');
      expect(Validators.normalizePhilippineMobile('021234567'), isNull);
    });

    test('allows optional address text and limits its length', () {
      expect(Validators.optionalText('  ', label: 'Barangay'), isNull);
      expect(Validators.optionalText('Poblacion', label: 'Barangay'), isNull);
      expect(Validators.optionalText('x' * 121, label: 'Barangay'), isNotNull);
    });
  });
}
