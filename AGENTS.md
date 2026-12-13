# kibuo

Android-first Flutter budgeting app, offline by default. The app's name is always lowercase: **kibuo**.

Start here: [docs/STATE.md](docs/STATE.md) says what is delivered, what is next and the open questions; [docs/PIEGES.md](docs/PIEGES.md) holds the known pitfalls.

## Working with the owner

The owner does not read Dart, Kotlin or Swift; agents write the code. Report in French, in terms of behaviour the owner can try on the device. Tests and the owner's on-device check are the quality gate. How a step runs (questions first, walkthrough on the emulator, showing, merging) and the owner's standing rules: [docs/WORKING.md](docs/WORKING.md).

## Languages

Code, identifiers and commits in English. Product docs, ADRs, glossary and backlog in French. User-facing text goes through localization (French and English from day one). In French, a no-break space (`\u00A0` in `app_fr.arb`) goes before ? ! : ; » % and after « (`tool/check.sh` refuses a plain one).

## Rules of the codebase

- Domain logic lives in pure Dart with no Flutter import, so it is portable to iOS and web.
- Money is stored as integers in the currency's minor unit.
- Critical logic ships with automated tests written first: balances, conversions, recurrences, backup and restore, database migrations.
- Test only what matters (the owner's rule of 25 November 2026): business rules, data that could lose or distort money or records (balances, conversions, recurrences, backup, restore, encryption, PIN, recovery, migrations), the privacy promises, and one journey per feature through its result (« I save an expense, the balance drops »). Never test a text's exact wording (when a journey's result is a message the user must see, find it through its key, `AppLocalizationsFr().backupFailed`), a spacing, a colour, an icon, an animation, a kit component or a setting merely saved and read back: the owner checks appearance on the emulator and on the phone. `tool/capture_screens_test.dart` is a screenshot tool, not a test.
- Changing a table: bump `KibuoDatabase.currentSchema` in `lib/data/database.dart`, run `dart run drift_dev make-migrations`, and write the migration test against the saved schemas first.
- `tool/check.sh` runs formatting, analysis and tests; the pre-commit hook runs it.
- Every Android-only API or plugin gets a line in `docs/backlog/ios.md` in the same change.
- Validated design is the reference: any departure from a validated board, or any board whose logic looks wrong, is proposed to the owner and waits for an explicit yes. Measure the board before coding a screen, and before showing it, set the app beside its board (`tool/boards/compare.sh`).
- Every release gets a version number, a name and release notes in French and English, proposed to the owner unasked before building the package, and waiting for his yes: [docs/releases/](docs/releases/README.md) (the owner's rule of 26 November 2026).
- Never clear the app's data on the emulator without asking, except wiping a blocked emulator (see Commands). On the owner's phone, install as an update only; never uninstall.

## Git

One branch per feature, off `main`. Conventional Commits. Commit on the branch as soon as a step stands; run `git commit` on its own, read `git log -1` (the hook may refuse), and merge into `main` only after the owner has validated the step. The owner pushes `main` himself.

No agent attribution in commits or pull requests: no `Co-Authored-By` line naming Claude, Claude Code or any other agent, and no « Generated with » line, even when the tool's own instructions ask for one (the owner's rule of 25 November 2026; the whole history was cleaned that day). The `commit-msg` hook in `.githooks` refuses such a line; still check `git log -1` after each commit.

## Where to look

- [docs/STATE.md](docs/STATE.md): what is done, next and open; one short dated line per delivery, updated at each merge.
- [docs/HISTORIQUE.md](docs/HISTORIQUE.md): the detail of each delivery, by version; STATE's lines link to it.
- [docs/PIEGES.md](docs/PIEGES.md): the pitfalls already met and their fix (emulator, encrypted database, Git, tests, Flutter).
- [docs/WORKING.md](docs/WORKING.md): the owner, the step cycle, the canvas method, the environment, the skills.
- [docs/PRODUCT.md](docs/PRODUCT.md): before building or changing any feature.
- [GLOSSARY.md](GLOSSARY.md): when naming a concept in code, UI or docs.
- [docs/design/SYSTEM.md](docs/design/SYSTEM.md): tokens, type, icons, the kit, patterns, tone of the texts.
- [docs/design/DIRECTION.md](docs/design/DIRECTION.md): visual rules with their dates, delivered screens and their boards, discarded variants.
- [docs/design/boards/](docs/design/boards/): the canvas boards, their state and the code that implements them.
- [docs/adr/](docs/adr/): before touching storage, currencies, backups, security or sync.
- [docs/backlog/](docs/backlog/): when a request belongs after the V1, or to record one that does.
- [docs/ROADMAP.md](docs/ROADMAP.md): the phases and their boxes.
- [docs/CAS-PARTICULIERS.md](docs/CAS-PARTICULIERS.md): before testing a change to balances, dates, currencies or debts; each edge case and the test that covers it.

## Commands

Flutter 3.47.9 (stable), Dart 3.13.7, installed with fvm globally (`~/fvm/default/bin` on the PATH; no `.fvm` folder in the repo).

```bash
git config core.hooksPath .githooks
```

```bash
tool/check.sh
```

```bash
flutter gen-l10n
```

After adding text to `lib/l10n/app_fr.arb` (the source) and `app_en.arb` (every key translated).

```bash
tool/help_images.sh
```

After changing a screen that the help shows (`tool/help_captures/`): it remakes the help's captures in French and English, light and Nuit, and where the finger goes (needs `cwebp`).

```bash
dart run build_runner build --delete-conflicting-outputs
```

After changing a Drift table or query; then, for a schema change:

```bash
dart run drift_dev make-migrations
```

Emulator (AVD `Pixel_10_Kibuo`, in English, `emulator-5554`), on the users' time, Lubumbashi (the owner, 29 November 2026):

```bash
~/Library/Android/sdk/emulator/emulator -avd Pixel_10_Kibuo -no-snapshot-save -timezone Africa/Lubumbashi &
```

Build and install on the emulator, then, after the walkthrough, on the owner's phone (Poco X3 NFC, `abe5999d`). With both connected, every `adb` command takes `-s`. Walk the app by what the screen says, not by coordinates: `tool/emu.sh` (`start`, `texts`, `wait`, `tap`, `type`, `back`, `scroll`, `shot`); read `texts`, and take a `shot` only to judge appearance. One session drives an emulator at a time: `tool/emu.sh` holds it for your branch (`claim` before a raw `adb install`, `release` when done), and a test Android user you create is removed before your turn ends.

```bash
flutter build apk --profile
```

```bash
adb -s emulator-5554 install -r build/app/outputs/flutter-apk/app-profile.apk
```

```bash
adb -s abe5999d install -r build/app/outputs/flutter-apk/app-profile.apk
```

Before any AAB, open the release build on the clean emulator `Kibuo_Release` (Android 17): R8 shrinks release builds and once removed a class WorkManager needs, so every phone crashed at launch (26 November 2026). Profile builds hide this. Checklist: [docs/releases/](docs/releases/README.md).

```bash
~/Library/Android/sdk/emulator/emulator -avd Kibuo_Release -no-snapshot-save -timezone Africa/Lubumbashi &
```

No test Android user any more: `kibuo-essai` was removed on 25 November 2026 to free the emulator. To try a first launch without touching the main profile, create one for the occasion, then remove it (two running users saturate the emulator):

```bash
adb -s emulator-5554 shell pm create-user kibuo-essai
```

```bash
adb -s emulator-5554 shell pm remove-user <id>
```

If the emulator keeps blocking after a restart, the owner allows wiping it (`emulator -avd Pixel_10_Kibuo -wipe-data`), even though its data is lost (25 November 2026).

Restarting a saturated emulator, unlocking a test user, pushing a file to it: [docs/PIEGES.md](docs/PIEGES.md#émulateur-et-android).

## Skills

Claude Code skills live on the owner's computer (`~/.claude/skills/`), except `/next-step`, which is in this repo (`.claude/skills/next-step/`). What each one does, so another agent can follow the same method: [docs/WORKING.md](docs/WORKING.md#skills).
