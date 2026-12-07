import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_diabetes_mobile/core/theme/app_theme.dart';
import 'package:smart_diabetes_mobile/features/web/presentation/web_landing_page.dart';

void main() {
  testWidgets('landing hero starts near the top on a phone viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const WebLandingPage(),
      ),
    );

    expect(
      tester.getTopLeft(find.text('صحة أفضل • متابعة أذكى')).dy,
      lessThan(180),
    );
  });
}
