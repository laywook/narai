import '../../../core/l10n/app_localizations.dart';
import '../domain/entry.dart';

String writingTypeLabel(WritingType type, AppLocalizations l10n) =>
    switch (type) {
      WritingType.kanji => l10n.writingTypeKanji,
      WritingType.kana => l10n.writingTypeKana,
      WritingType.katakana => l10n.writingTypeKatakana,
    };

/// Groups JMdict tags into the vocabulary categories a learner recognises.
String partOfSpeechLabel(List<String> tags, AppLocalizations l10n) {
  final labels = <String>{};
  for (final tag in tags) {
    if (tag == 'n' || tag.startsWith('n-') || tag == 'pn') {
      labels.add(l10n.posNoun);
    } else if (tag.startsWith('v') || tag.startsWith('aux-v')) {
      labels.add(l10n.posVerb);
    } else if (tag.startsWith('adj')) {
      labels.add(l10n.posAdjective);
    } else if (tag.startsWith('adv')) {
      labels.add(l10n.posAdverb);
    } else if (tag == 'exp') {
      labels.add(l10n.posExpression);
    } else if (tag == 'conj') {
      labels.add(l10n.posConjunction);
    } else if (tag == 'prt') {
      labels.add(l10n.posParticle);
    } else if (tag == 'ctr') {
      labels.add(l10n.posCounter);
    } else if (tag == 'pref') {
      labels.add(l10n.posPrefix);
    } else if (tag == 'suf') {
      labels.add(l10n.posSuffix);
    }
  }
  return labels.isEmpty ? l10n.posOther : labels.join(', ');
}
