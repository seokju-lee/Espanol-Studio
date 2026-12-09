# Español Studio

An offline-first Spanish learning app for iPhone 17, built with SwiftUI and Apple's on-device Foundation Models framework. Designed for Korean-speaking learners progressing from beginner to advanced Spanish.

## Features

- A1–C2 practice and a 24-question preliminary placement test
- Vocabulary, grammar, reading, writing, listening, and speaking exercises
- On-device AI conversation, contextual writing feedback, and generated lessons
- Automatic mistake tracking, spaced repetition, and skill-based recommendations
- XP, coins, local progress storage, and JSON backup and restoration
- Speech recognition, text-to-speech, and acoustic pronunciation practice
- No advertisements, paid content, API subscriptions, or app-imposed usage quotas

## Requirements

- iPhone 17 running iOS 26 or later
- Apple Intelligence enabled, with its on-device model ready
- Windows PC with Git and Sideloadly for deployment
- GitHub account and a free Apple Account for personal signing
- Internet access during cloud builds and initial Apple model setup

## Build on Windows

Install [Git for Windows](https://git-scm.com/download/win). Create an empty GitHub repository (without an initial README). Public repositories can use standard GitHub-hosted runners free of charge; private repositories are subject to the applicable Actions quotas and billing policies. Never upload personal learning backups or credentials.

Extract the project ZIP. Open Git Bash **inside the extracted `Espanol-Studio-Final` directory**, not your Windows home directory. Verify the location before staging files:

```bash
pwd
ls -la
test -f project.yml && test -f .github/workflows/ios.yml && test -d Sources && echo "Project directory confirmed"
```

Continue only if the confirmation appears. Replace `YOUR_USERNAME` with your GitHub username.

```bash
git init
git add .
git status --short
```

Check that only project files are staged, then run:

```bash
git commit -m "Initial Espanol Studio release"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/Espanol-Studio.git
git push -u origin main
```

If Git requests an author identity, configure `user.name` and `user.email` first. If the project is already uploaded, do not initialize it again; commit only the changed files and push.

### GitHub Actions

The workflow at `.github/workflows/ios.yml` runs automatically on pushes to `main`. It can also be started manually from **Actions → Build unsigned iPhone IPA → Run workflow**.

The workflow downloads educational datasets, generates the Xcode project with XcodeGen, builds for a physical iPhone using the macOS runner, and packages an unsigned IPA. After a successful run, download `Espanol-Studio-IPA` from the Artifacts section and extract `Espanol-Studio-unsigned.ipa`. The artifact also contains `CorpusStats.json` with dataset counts.

## Install on iPhone

1. Install [Sideloadly](https://sideloadly.io/) and its required Apple software using the official Windows instructions.
2. Connect the iPhone via USB and approve the trust prompt.
3. Select the unsigned IPA in Sideloadly and sign it with your Apple Account.
4. Enable Developer Mode and trust the developer identity in iOS Settings if required.
5. Enable Apple Intelligence and allow its model setup to finish.

### Automatic signing renewal

Free personal signing normally expires after seven days. Enable Wi-Fi device sync and Sideloadly Automatic Refresh, and allow its background service to start with Windows. The phone and PC must be reachable during renewal. Successful automatic renewal is not guaranteed. Keep the same signing account and app identifier, and export a backup before deleting or reinstalling the app. The PC is not required for normal learning sessions.

## Educational corpus

- `Tools/corpus.py` imports directly linked Tatoeba sentences, prioritizing Korean translations and falling back to English. Target: 50,000 distinct Spanish sentences; the build fails below 30,000. Each sentence can support up to four exercise formats.
- `Tools/dictionary.py` imports English Wiktionary data via Kaikki/Wiktextract. Target: 25,000 distinct headwords; minimum: 15,000 usable vocabulary questions. Definitions are in English.
- `Tools/generate.py` supplies controlled template exercises.

External data is downloaded at build time and bundled locally. Targets are not verified delivered counts. Sentence lengths and frequency bands are approximate difficulty proxies, not validated CEFR classifications. Community-contributed examples may contain errors or inappropriate material. Exact-answer matching may reject valid alternatives. AI-generated content is not independently verified.

## Pronunciation lab

Records and plays back microphone audio, provides reference speech, and measures pitch contour, median pitch, pitch range, duration, internal pauses, voiced fraction, and clipping. Recognized word timestamps are displayed. These are acoustic indicators rather than a calibrated phoneme-level pronunciation score. No trained phoneme-scoring model is included.

## Privacy and limitations

Learning records are stored locally. The AI integration uses Apple Foundation Models rather than an external LLM API or a Windows inference server. On-device speech recognition and AI availability depend on device settings and language support. The placement test is preliminary and does not certify CEFR proficiency.

Swift syntax parsing and limited data conversion checks were performed in the original development environment. Full external corpus import, Apple SDK compilation, IPA signing, physical-device testing, and automatic renewal have not been verified. Inspect GitHub Actions logs if the build fails. No guarantee of native-level proficiency or pronunciation scoring accuracy is made.

## Data attribution

- [Tatoeba](https://tatoeba.org/en/downloads): CC BY 2.0 FR, https://creativecommons.org/licenses/by/2.0/fr/. Sentence authors and IDs are bundled in `CorpusCredits.json` and exercise explanations. Changes include selection, deduplication, approximate difficulty bands, and exercise formatting.
- [English Wiktionary](https://en.wiktionary.org/) contributors: CC BY-SA 4.0, https://creativecommons.org/licenses/by-sa/4.0/. Extracted via [Kaikki](https://kaikki.org/) and Wiktextract (Tatu Ylonen, LREC 2022). Entry links appear in exercise explanations. Adapted dictionary content retains CC BY-SA 4.0.
