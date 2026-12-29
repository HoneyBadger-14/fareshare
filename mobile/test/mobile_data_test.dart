import 'package:fareshare_mobile/data/money.dart';
import 'package:fareshare_mobile/ui/group_forms.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

void main() {
  setUpAll(() async => initializeDateFormatting());

  test('money input uses the device decimal separator without guessing', () {
    Intl.defaultLocale = 'en_US';
    expect(parseMoney('12.34'), 1234);
    expect(parseMoney('12,34'), isNull);
    expect(inputMoney(1234), '12.34');
    expect(money(1234, 'USD'), 'USD 12.34');

    Intl.defaultLocale = 'de_DE';
    expect(parseMoney('12,34'), 1234);
    expect(parseMoney('12.34'), isNull);
    expect(inputMoney(1234), '12,34');
    expect(money(1234, 'EUR'), 'EUR 12,34');
  });

  test('equal split UUID order matches Java signed comparison', () {
    expect(
        compareUuidLikeJava(
          '80000000-0000-0000-0000-000000000000',
          '70000000-0000-0000-0000-000000000000',
        ),
        lessThan(0));
  });
}
