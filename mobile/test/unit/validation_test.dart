import 'package:colombo_open_deck/viewmodels/auth_viewmodel.dart';
import 'package:colombo_open_deck/viewmodels/booking_form_viewmodel.dart';
import 'package:colombo_open_deck/viewmodels/profile_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Auth form validation', () {
    test('email', () {
      expect(AuthViewModel.validateEmail(''), isNotNull);
      expect(AuthViewModel.validateEmail('not-an-email'), isNotNull);
      expect(AuthViewModel.validateEmail('ajith@example.com'), isNull);
    });
    test('password needs 6+ characters', () {
      expect(AuthViewModel.validatePassword('12345'), isNotNull);
      expect(AuthViewModel.validatePassword('123456'), isNull);
    });
  });

  group('Booking form validation', () {
    test('phone accepts Sri Lankan formats', () {
      expect(BookingFormViewModel.validatePhone('+94 77 123 4567'), isNull);
      expect(BookingFormViewModel.validatePhone('0771234567'), isNull);
      expect(BookingFormViewModel.validatePhone('12345'), isNotNull);
      expect(BookingFormViewModel.validatePhone('abc'), isNotNull);
    });
    test('name', () {
      expect(BookingFormViewModel.validateName(' '), isNotNull);
      expect(BookingFormViewModel.validateName('Ajith'), isNull);
    });
  });

  test('server URL must be http(s)', () {
    expect(ProfileViewModel.validateUrl('localhost:3000'), isNotNull);
    expect(ProfileViewModel.validateUrl('https://colombo-open-deck.vercel.app/api/v1'), isNull);
  });
}
