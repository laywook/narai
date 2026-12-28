import 'dart:async';

import 'package:narai/features/dictionary/domain/dictionary_release.dart';
import 'package:narai/features/dictionary/domain/dictionary_status.dart';

/// Dictionary downloads that stay halfway instead of using the network.
class FakeDownloads implements DictionaryDownloads {
  final _changes = StreamController<DictionaryStatus>.broadcast();
  bool failToSave = false;

  @override
  DictionaryPack? pack;

  @override
  DictionaryPack? installedPack;

  @override
  DictionaryStatus status = const DictionaryUnavailable(
    DictionaryProblem.notDownloaded,
  );

  @override
  Stream<DictionaryStatus> get changes => _changes.stream;

  @override
  void choose(DictionaryPack pack) {
    if (failToSave) throw StateError('disk full');
    this.pack = pack;
    emit(const DictionaryDownloading(received: 1, total: 2));
  }

  void emit(DictionaryStatus value) {
    status = value;
    _changes.add(value);
  }

  @override
  Future<void> refresh() async {}

  @override
  void cancel() {}
}
