import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/widgets/page_body.dart';

void main() {
  for (final (screen, start) in [(1100.0, 304.0), (600.0, 124.0)]) {
    testWidgets('bars line up with the page beside a cutout, $screen wide', (
      tester,
    ) async {
      tester.view.physicalSize = Size(screen, 400);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(left: 100);
      addTearDown(tester.view.reset);
      late EdgeInsets gutters;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              gutters = PageBody.gutters(context);
              return const PageBody(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: SizedBox.expand(key: Key('content')),
                ),
              );
            },
          ),
        ),
      );
      final content = tester.getRect(find.byKey(const Key('content')));
      expect(content.left, start);
      expect(gutters.left, content.left);
      expect(screen - gutters.right, content.right);
    });
  }

  for (final (screen, content) in [(400.0, 400.0), (1100.0, 640.0)]) {
    testWidgets('content is $content wide on a $screen wide screen', (
      tester,
    ) async {
      tester.view.physicalSize = Size(screen, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: const PageBody(
              child: SizedBox(key: Key('bar'), height: 60),
            ),
            body: PageBody(child: ListView(key: const Key('list'))),
          ),
        ),
      );

      final list = tester.getRect(find.byKey(const Key('list')));
      expect(list.width, content);
      expect(list.center.dx, screen / 2);
      expect(list.height, 740);
      expect(tester.getSize(find.byKey(const Key('bar'))), Size(content, 60));
    });
  }
}
