const maxGlossLength = 48;

/// The non-empty ";"-separated meanings in a Gloss.
List<String> glossSenses(String value) => [
  for (final part in value.split(';'))
    if (part.trim().isNotEmpty) part.trim(),
];

/// [glosses] with the most meanings first, otherwise in their given order.
List<String> mostSensesFirst(Iterable<String> glosses) {
  final counted = [
    for (final gloss in glosses)
      (gloss: gloss, count: glossSenses(gloss).length),
  ];
  final counts = {for (final item in counted) item.count}.toList()
    ..sort((a, b) => b.compareTo(a));
  return [
    for (final count in counts)
      for (final item in counted)
        if (item.count == count) item.gloss,
  ];
}
