import 'package:flutter_test/flutter_test.dart';
import 'package:parqueadero_app/utils.dart';

void main() {
  test('formats Colombian license plates', () {
    expect(placaRegex.hasMatch('ABC123'), isTrue);
    expect(placaRegex.hasMatch('ABC12D'), isTrue);
    expect(placaRegex.hasMatch('abc123'), isFalse);
  });
}
