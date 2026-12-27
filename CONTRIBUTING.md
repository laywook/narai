# Contributing to Narai

Bug reports, ideas and pull requests are welcome. For anything larger than a
small fix, open an [issue](https://github.com/laywook/narai/issues) first so we
can agree on the approach.

## Set up

Use the Flutter version pinned in
[`.github/workflows/ci.yml`](.github/workflows/ci.yml), then follow
[Run](README.md#run) in the README. Debug builds need no signing key and
install separately as **Narai Dev**.

[`GLOSSARY.md`](GLOSSARY.md) defines the project's terms, and
[`docs/adr`](docs/adr) records the design decisions.

## Before opening a pull request

CI runs these, and both must pass:

```sh
flutter analyze
flutter test
```

- Add or update a test when behaviour changes.
- Put user-facing text in both `lib/core/l10n/app_id.arb` and `app_en.arb`,
  then run `flutter gen-l10n`.
- After changing the database schema, run
  `dart run build_runner build --delete-conflicting-outputs`.
- Commit the generated files.
- Never commit API keys, `android/key.properties` or a keystore.

`integration_test/` runs on a device. Always pass `--no-uninstall`, or the test
run can remove the installed app and its data.

## Licence

Contributions are licensed under the project's [MIT License](LICENSE). Only add
data or code whose licence allows this, and name its source.
