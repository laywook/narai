import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// An option of the Card being asked. Its text alone may also be the answer
/// shown beside the prompt.
Finder reviewOption(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => switch (widget.key) {
      ValueKey<String>(:final value) => value.startsWith('review.option.'),
      _ => false,
    },
  ),
  matching: find.text(label),
);
