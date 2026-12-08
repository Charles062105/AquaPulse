class Validators {
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _fullNamePattern = RegExp(
    r"^[\p{L}][\p{L} .'-]*$",
    unicode: true,
  );
  static final _mobilePattern = RegExp(r'^09\d{9}$');

  static String? requiredText(String? value, {required String label}) {
    if (value == null || value.trim().isEmpty) return 'Enter $label.';
    return null;
  }

  static String? namePart(String? value, {required String label}) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Enter $label.';
    if (name.length > 40) return 'Use 40 characters or fewer.';
    if (!_fullNamePattern.hasMatch(name)) {
      return 'Use letters, spaces, hyphens, or apostrophes only.';
    }
    return null;
  }

  static String? fullName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Enter your full name.';
    if (name.length < 2 || name.length > 80) {
      return 'Enter your full name using 2 to 80 characters.';
    }
    if (!_fullNamePattern.hasMatch(name)) {
      return 'Use letters, spaces, hyphens, or apostrophes only.';
    }
    return null;
  }

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (!_emailPattern.hasMatch(email)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  /// Login accepts existing accounts that were created with Firebase's
  /// minimum length. New passwords use [newPassword].
  static String? password(String? value) {
    if (value == null || value.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    return null;
  }

  static String? newPassword(String? value) {
    if (value == null || value.length < 8) {
      return 'Password must be at least 8 characters.';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(value) ||
        !RegExp(r'\d').hasMatch(value)) {
      return 'Password must include letters and numbers.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) return 'Confirm your password.';
    if (value != password) return 'Passwords do not match.';
    return null;
  }

  static String? phone(String? value) {
    final phone = value?.trim() ?? '';
    if (phone.length < 7) return 'Enter a valid phone number.';
    return null;
  }

  static String? philippineMobile(String? value) {
    if (normalizePhilippineMobile(value) == null) {
      return 'Enter a valid Philippine mobile number, such as 09XXXXXXXXX.';
    }
    return null;
  }

  /// Returns `09` plus nine digits, or null when [value] is not a Philippine
  /// mobile number. Accepts `09`, `639`, and `+639` forms, with spaces or dashes.
  static String? normalizePhilippineMobile(String? value) {
    var raw = (value ?? '').trim().replaceAll(RegExp(r'[\s\-()]'), '');
    if (raw.startsWith('+')) raw = raw.substring(1);
    if (raw.startsWith('63') && raw.length == 12) {
      raw = '0${raw.substring(2)}';
    } else if (raw.length == 10 && raw.startsWith('9')) {
      raw = '0$raw';
    }
    if (!_mobilePattern.hasMatch(raw)) return null;
    return raw;
  }

  static String? optionalText(
    String? value, {
    required String label,
    int max = 120,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    if (text.length > max) {
      return '$label must be $max characters or fewer.';
    }
    return null;
  }
}
