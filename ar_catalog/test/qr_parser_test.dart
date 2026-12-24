import 'package:ar_catalog/services/qr_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final valid = <String, int>{
    '1': 1,
    '2': 2,
    '3': 3,
    '17': 17,
    '2147483647': 2147483647,
    ' 002 ': 2,
    '0001': 1,
    '\t3\n': 3,
  };
  for (final entry in valid.entries) {
    test('допустимый ввод $entry', () {
      expect(parseQrId(entry.key), entry.value);
    });
  }

  final invalid = <String?>[
    null,
    '',
    ' ',
    'abc',
    '-1',
    '0',
    '1.5',
    '+1',
    '0x10',
    '1x',
    '1 2',
    'https://example.com/2',
    '2147483648',
    '9999999999999999999999999999999999',
    '００２',
    'q',
    '1\n2',
  ];
  for (final input in invalid) {
    test('отклоняет "$input"', () {
      expect(parseQrId(input), isNull);
    });
  }
}
