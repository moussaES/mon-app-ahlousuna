import 'package:flutter_test/flutter_test.dart';
import 'package:ahlou_suna/utils/formatters.dart';

void main() {
  test('formatFcfa formats Senegal currency cleanly', () {
    expect(formatFcfa(1250000), '1 250 000');
    expect(formatFcfa(410000), '410 000');
    expect(formatFcfa(25000), '25 000');
  });

  test('formatDateFr converts ISO to French format', () {
    expect(formatDateFr('2027-03-20'), '20/03/2027');
    expect(formatDateFr('2027-03-20', withYear: false), '20/03');
  });
}
