import 'dart:math';

class UsernameFormat {
  static const String symbols = "@#\$%&*!";
  static final Random _rand = Random();

  static String generateUsername(String fullName) {
    // Step 1: Extract clean letters from name
    String cleanName = fullName.replaceAll(RegExp(r'[^A-Za-z]'), '');
    String namePart =
        cleanName.length >= 3
            ? cleanName.substring(0, 3)
            : cleanName.padRight(3, "X");

    namePart = namePart[0].toUpperCase() + namePart.substring(1).toLowerCase();

    // Step 2: Random characters
    String upper = String.fromCharCode(65 + _rand.nextInt(26)); // A–Z
    String lower = String.fromCharCode(97 + _rand.nextInt(26)); // a–z
    int number = _rand.nextInt(10); // 0–9
    String symbol = symbols[_rand.nextInt(symbols.length)];
    int tail = 10 + _rand.nextInt(89); // 2-digit random

    // Step 3: Final username
    return "USR$upper$lower$number$symbol$namePart$tail";
  }
}

String generateRedeemId() {
  final now = DateTime.now();
  final dateStr =
      "${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}";
  final random =
      (1000 + DateTime.now().millisecondsSinceEpoch % 9000)
          .toString(); // 4 digit random
  return "REDEEM-$dateStr-$random";
}
