# Narai privacy policy

Narai is a Japanese vocabulary flashcard app. It has no account, no ads, no
analytics and no app backend. This policy explains when data leaves the
device.

_Last updated: 2026-12-30._

## Data kept on the device

Decks, Entries, Cards, review history, settings and the downloaded Dictionary
Pack are stored in a local SQLite database. API keys are stored only in the
system Keychain (iOS) or Keystore (Android). The developer cannot read any of
this data. Uninstalling the app removes it; exported database files are under
the user's control.

## Device backup

If the user has device backup turned on, the phone's own backup service
(Android backup or iCloud Backup) can store a copy of the database: Decks,
Entries, Cards, review history and settings. On Android the same data can move
to a new phone during device setup. The copy belongs to the user's Google or
Apple account and the developer cannot read it. On Android it never contains
API keys. Uninstalling the app does not remove it; the user can turn backup off
or delete the copy in the system settings.

## AI providers

AI features are optional and bring-your-own-key. The app sends data to a
provider only after the user adds an API key for that provider and accepts the
in-app consent notice. The user can revoke consent for a provider at any time;
revoking stops further AI requests to that provider.

When consent is granted, the app sends the following to the chosen provider
directly from the device. The connection uses HTTPS; the only exception is a
custom provider address the user enters on the same device or a private
network, which may use plain HTTP:

- the Japanese word and its Reading;
- the Gloss and part of speech;
- locally generated kanji candidates, used as hints for kanji decoys;
- a few answers from other Entries in the same Deck, used as Decoy candidates.

A Suggest request sends the word, Reading and part of speech, plus an optional
short dictionary hint; decoy generation also uses the Gloss, locally generated
kanji candidates and same-Deck answers. Nothing else is sent. The developer
never receives this data, does not store it on a server, and does not share it
with anyone else. The chosen provider processes the data under its own privacy
policy and terms. The connection test sends only "Reply with OK" and no user
content.

## Crash and error reports

Release builds send a report to Sentry, which acts as a processor for the
developer and stores it in the European Union, when the app crashes, cannot start or cannot load a page. A report
contains the stack trace, app version, operating system, device model, device
details such as language, time zone, memory and battery level, and the state of
the app at that moment. Sentry adds the country, worked out from the connection.
Error messages are removed before sending, so only the error type is kept. It never contains the user's identity, API keys, request headers or bodies, words, readings,
Glosses, Answers, screen contents or database contents. Screenshots and view
hierarchies are disabled, as are session tracking and default personally
identifiable information. These reports are used only to find and fix problems.

## Problem reports by email

"Report a problem" fills in an email that the user sends from their own email
app. The app itself sends nothing. The email contains what the user writes, the
app version, the system version and, when opened from an error screen, the error
message and stack trace. An error message can quote words from the user's Decks.
The user sees these details in the app first and can edit or remove them.

The developer receives the email together with the sender's address, uses both
only to fix the problem and to reply, and deletes them within 12 months.

## Dictionary download

The Dictionary Pack is downloaded from GitHub Releases. GitHub sees the usual
connection metadata (such as the IP address) for any download, under GitHub's
privacy policy. The developer hosts no download server and keeps no download
logs.

## Notifications

The daily Review reminder is scheduled locally. The app requests notification
permission only when the user turns the reminder on, and the developer receives
nothing from it.

## Children

The app is not directed at children and collects no personal information from
anyone.

## Changes and contact

Material changes to this policy will be published with the app. Send privacy
questions and requests to <support@laywook.com>. Other questions can also be
opened at <https://github.com/laywook/narai/issues>, which is public.
