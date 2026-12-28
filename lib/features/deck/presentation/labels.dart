import '../../../core/l10n/app_localizations.dart';
import '../../note/domain/face.dart';

String faceLabel(Face face, AppLocalizations l10n) => switch (face) {
  Face.kanji => l10n.faceKanji,
  Face.reading => l10n.faceReading,
  Face.gloss => l10n.faceGloss,
};
