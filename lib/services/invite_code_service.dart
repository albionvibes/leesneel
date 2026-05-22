import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Генерация и проверка кодов приглашения в семью.
class InviteCodeService {
  InviteCodeService._();

  static final RegExp codePattern = RegExp(
    r'^[A-Z2-9]{4}-[A-Z2-9]{4}-[A-Z2-9]{4}$',
  );

  static const _chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  static String normalize(String code) =>
      code.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');

  static bool isValidFormat(String code) =>
      codePattern.hasMatch(normalize(code));

  static String hash(String code) =>
      sha256.convert(utf8.encode(normalize(code))).toString();

  static String generate() {
    final r = Random.secure();
    String segment() =>
        List.generate(4, (_) => _chars[r.nextInt(_chars.length)]).join();
    return '${segment()}-${segment()}-${segment()}';
  }
}
