import 'package:flutter_test/flutter_test.dart';

import 'package:spine_line/core/theme/app_theme.dart';

void main() {
  testWidgets('theme builds', (WidgetTester tester) async {
    expect(buildAppTheme().colorScheme.primary, isNotNull);
  });
}
