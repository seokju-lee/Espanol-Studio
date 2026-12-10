# Español Studio v10.0 – Frequency-based curriculum expansion

This release preserves the 65 authored v9 units and their question IDs, then adds a separate, explicitly labeled corpus-derived practice track interleaved with those units. The six CEFR bands remain official labels; ten internal substages per band are app-specific and are not calibrated proficiency levels.

## Build-time targets

| CEFR band | Units | Newly introduced distinct words/expressions |
|---|---:|---:|
| A1 | 40 | 1000 |
| A2 | 50 | 1500 |
| B1 | 60 | 2000 |
| B2 | 70 | 2500 |
| C1 | 80 | 3000 |
| C2 | 100 | 5000 |
| Total | 400 | 15000 |

- 335 generated practice units + 65 authored units, 60 internal substages.
- 6,030 new selected Spanish sentences, with existing linked Korean translations preferred when available; otherwise the original English translations remain visible.
- 47,181 question instances with the current v9 core. The same sentence is reused in five skills. This is not 47,181 independently authored examples.
- The added dictionary headwords retain English Wiktionary definitions and attribution. They are not certified Korean translations; the app's existing on-device Korean explanation is available after answering. Generated content uses estimated frequency, sentence length and exact-word overlap, not externally calibrated CEFR tags. Some sentences do not contain the assigned words. Generated cloze tasks reconstruct source sentences rather than teaching distinct new grammar concepts. This is not a professionally reviewed 400-lesson course.
- The offline vocabulary book indexes the expanded curriculum. Existing v9 progress, completed units and bookmarks keep their identifiers. Generated item keys are deterministic for a fixed dataset; a fresh upstream corpus after cache eviction can change unit assignments. Preserve the first successful `CurriculumExpanded.json` snapshot for future releases if stable generated content is required.
- Existing AI Studio, speech, pronunciation and grading behavior is retained. No new API cost.

## Build and verification

From an existing v9 checkout, copy the update folders, `project.yml` and this README, then run `python Tools/enable_v10.py` to patch the existing `.github/workflows/ios.yml` without changing its runner/Xcode settings. Commit the modified workflow too. The full archive includes a prepatched workflow. The CI step downloads actual corpus/dictionary data using the existing builders, produces `Sources/CurriculumExpanded.json` and `Sources/CurriculumExpansionStats.json`, and checks the expanded Swift data model before creating the IPA. Generated learning files are cached together using a key based on the builder scripts and base curriculum. Do not commit synthetic test data. The release fails if there are not enough source headwords or parallel sentences to meet the target.

Local verification: `python3 Tests/test_expansion.py`, `python3 Tests/test_persistence.py`, `python3 Tests/test_expanded_swift.py` and `swiftc -frontend -parse Sources/*.swift`. The first and third tests run a full-size synthetic fixture when no expanded data file is provided. The workflow calls the third test against the actual generated file. The source archive does not contain the generated 15,000-headword dataset; live source downloads, complete iOS SDK compilation, installation and learning quality still need verification. See `CurriculumExpansionStats.json` in the build artifact for actual corpus coverage and language statistics.

---

# v9.0 – Expanded curriculum and vocabulary book

- 65 units across 18 internal substages (A1.1–C2.3). The six official CEFR bands and short adaptive placement remain unchanged; placement starts at a conservative substage rather than claiming fine-grained certification.
- 520 vocabulary entries, 390 model sentences and 18 original contextual passages with reading and listening comprehension, for 2,506 core question instances. The same model sentence supports several skills. The existing supplementary corpus and dictionary remain unchanged.
- Vocabulary book: learned expressions (including prior marks), favorites, current unit and level filters, bilingual search, pronunciation and example audio, scheduled review (1/3/7/14/30/60 days). Curriculum word entries retain unit/word IDs.
- Free responses tolerate acute vowel accents and punctuation, with orthography coaching and canonical spelling; keep ñ and ü distinct. Multiple choice remains exact. ASR spelling is not attributed to the learner. No general semantic equivalence scoring.
- Existing unit IDs, legacy question IDs and completed units remain; new prior units can be studied from the roadmap, and completed units support supplemental practice without changing current progress.
- Curriculum topic references (not copied lesson content): Instituto Cervantes PCIC, OpenLearn Spanish courses, UT Austin COERLL Spanish OER. Links are included in References & licenses.
- Run `python3 Tools/curriculum.py` to regenerate data; `python3 Tests/test_persistence.py` to exercise Foundation-only state and grading. Full Apple SDK compilation and real iPhone interaction still require the existing GitHub Actions build and device testing.

---

# Español Studio 9.0

An offline-first Spanish learning app for iPhone 17, built with SwiftUI and Apple's on-device Foundation Models framework. Designed for Korean-speaking learners progressing from beginner to advanced Spanish.

## Features

- A1–C2 practice and a 6–18-question adaptive preliminary placement test
- Vocabulary, grammar, reading, writing, listening, and speaking exercises
- On-device AI conversation, contextual writing feedback, and generated lessons
- Automatic mistake tracking, spaced repetition, and skill-based recommendations
- XP, coins, local progress storage, and JSON backup and restoration
- Speech recognition, text-to-speech, and acoustic pronunciation practice
- No advertisements, paid content, API subscriptions, or app-imposed usage quotas

## Version 9 changes

- Expanded the original 29 units to 65 units and 18 app-specific substages (A1.1–C2.3). The official CEFR levels remain A1–C2. The authored curriculum includes 520 vocabulary entries, 390 example sentences, 18 contextual reading/listening passages and 2,506 distinct core exercises. Existing corpus and dictionary tooling remain intact. Earlier vocabulary/example indices and unit IDs are preserved so existing checkpoints remain readable. Completed units are not revoked; new practice can be accessed separately. The curriculum is not a complete native-proficiency course.
- Topic sequencing is informed by Instituto Cervantes's [Plan curricular](https://cvc.cervantes.es/ensenanza/biblioteca_ele/plan_curricular/indice.htm), Open University's [OpenLearn Spanish courses](https://www.open.edu/openlearn/education-development/university-ready/free-online-spanish-courses), and UT Austin's [COERLL Spanish materials](https://coerll.utexas.edu/coerll/materials/language/spanish/). These are curricular references; this app is not affiliated with those institutions and does not bundle their courses.
- The vocabulary book supports learned words, bookmarks, all curriculum words, current-unit words, search, level filtering, audio replay and scheduled review. Typed and recognized answers tolerate acute-accent and punctuation differences; typed answers receive spelling guidance, while multiple-choice distinctions and letters such as ñ remain significant. This is a normalization rule, not general semantic equivalence scoring.
- Replaced the file-first primary speech path with AVAudioEngine input streamed to SpeechAnalyzer using progressive transcription. Partial results are visible while speaking, and only finalized results are submitted/graded. Adaptive audio-level silence detection defaults to about 1.35 seconds after the last detected speech, with no-speech and maximum-length limits. The recording is retained for recovery. Model download and initial loading can still delay the first capture. If streaming fails, file-based and strictly on-device legacy recognition remain available. No cloud speech service is introduced.
- AI conversation uses structured Foundation Models generation for Spanish sentences paired with Korean translations, learner feedback, and a suggested reply. The actual learner text, previous tutor question, and a bounded recent dialogue (up to 12 turns and 2,400 characters) are passed to the model; the curriculum is a starting topic rather than a mandatory script. Invalid response structure can trigger one contextual retry. This does not guarantee semantic relevance or humanlike conversation; the on-device model is still the underlying LLM. Voice chat remains sequential rather than full-duplex, and end-to-end latency depends on ASR, generation, speech synthesis, hardware and ambient noise.
- Local tests cover the Foundation-only curriculum, all 18 substages, preservation of old IDs, checkpoint persistence, vocabulary scheduling, answer normalization, recent-history selection and silence-endpoint decisions. All Swift sources pass syntax parsing. Apple SDK type checking, actual speech streaming/latency and dialogue quality on iPhone have not been verified in this environment.

## Version 8 changes

- Independent saved checkpoints by curriculum unit and skill, free-practice level/skill, placement and review route. The home resume shelf and skill tiles reopen saved question order and input; legacy v7 checkpoints are migrated on access. Completion removes only the finished route.
- Simplified navigation and AI studio landing, spring press feedback, shared gradient cards and backgrounds, animated tab selection, question transitions and answer states, and reduced-motion support. All sounds continue to use media volume.
- Conversation screen uses a single voice control with automatic silence-based end of turn (about 1.8 seconds after speech), automatic local transcription, reply generation, Spanish audio playback, then reopening the microphone. The settings sheet contains diagnostics, and keyboard mode remains optional. Previous feedback is collapsed; latest guidance and Korean translations are visible. Conversation remains turn-based, not a streaming full-duplex audio model. The first microphone activation is explicit; backgrounding stops capture. Silence, noise, model availability and transcription errors may interrupt the cycle.
- Speaking exercises auto-grade finalized transcripts; pronunciation practice automatically plays the target sentence, records until silence and displays recognition feedback. Audio diagnostics and acoustic analysis remain accessible in a secondary menu. No phoneme-level pronunciation scoring is implied.
- The previous v7 compile fixes (`SpeechTranscriber.Preset.transcription` and `self.error`) are included. App identity, corpus tooling, curriculum, and data keys are unchanged. Syntax parsing and Foundation-only persistence tests are run locally, not Xcode or physical-device tests.

## Version 7 changes

- AI Studio conversation rebuilt around separate recording, on-device recognition, model generation, and media playback. Includes visible input meter, replay of the recorded clip, model preparation, retry, editable transcript, automatic Spanish reply audio, Korean sentence translations and learner-specific feedback. Optional continuous conversation detects silence heuristically; this is sequential dialogue, not real-time full-duplex calling.
- iOS 26 SpeechAnalyzer downloads Spanish recognition assets through AssetInventory. An offline-only SFSpeechRecognizer fallback is used if the new analyzer fails; no cloud recognition is enabled. The first model download requires connectivity. Microphone recording is independent of Apple Intelligence availability. Pronunciation practice uses the same recorder and retains optional acoustic analysis.
- Placement uses six questions per block (vocabulary, grammar, reading, listening, writing, speaking), starting with A1 and branching to B1 and A2 or C1 when appropriate. Maximum 18 questions. It is a short screening recommendation, not a calibrated CEFR assessment; writing and speaking use exact normalized answer/transcript comparison, and speaking may be skipped as unassessed. Existing placement and curriculum data are retained; choose re-diagnosis to start the new test.
- Existing progress keys, app identity, curriculum and corpus remain unchanged. Swift syntax and platform-independent state/placement tests are checked locally; iOS SDK compilation and microphone/AI behavior require device validation.

## Version 6 changes

- A shared 29-unit curriculum (13 A1, 4 A2, 3 each B1–C2) connects vocabulary, grammar, reading, listening, writing, speaking and AI studio. Each unit has four vocabulary items, four model sentences with Korean meanings, a teaching note, and 24 core exercises (696 exercise IDs across all units). Select a beginner path or use the existing placement test. Existing placed users start at their saved level.
- The first guided session introduces the current unit before practice. The scheduler prioritizes weaker skills and unmastered expressions. Advancement requires all four core expressions in each skill to be attempted, with at least three currently correct; supplemental items never gate advancement. Review of current core items can update mastery. Progress, quiz checkpoints and previous AI conversations remain local and persist across restarts.
- Original corpus/dictionary/expanded questions remain available. Guided supplemental questions require level, exact vocabulary/phrase and length matches (or explicit grammar pattern matches). A1/A2 favor Korean-supported material; when matches are insufficient the authored practice is available. Corpus CEFR and relevance are heuristic, not certified or exhaustive.
- New vocabulary prompts are spoken automatically; the replay button remains. Press feedback includes stronger scale, highlight, haptics and the v5 media sound. Correct/incorrect options have distinct visual states. Automatic vocabulary audio can be disabled separately.
- AI tutoring receives unit context and skill evidence, with conversations stored by unit. Pronunciation lab recommends the same model sentences. The older free-topic tools and original bank remain accessible.
- This compact curriculum is a foundation and not a complete CEFR course. Controlled writing/speaking exercises use model-answer matching rather than semantic or phoneme assessment. AI explanations can be inaccurate. Existing v5 placement records retain their level, but do not retrospectively acquire detailed mastery scores.

## Version 5 changes

- Media audio session for Spanish speech, recording playback and original button/answer sound effects. The ringer/silent switch does not mute media playback; system media volume and audio route still apply.
- Press animations and selection/answer haptics, with switchable sound effects and automatic pronunciation in the profile tab.
- Automatic Spanish answer pronunciation after grading; references and license notices remain separately accessible in each answer and in the profile.
- CEFR-adaptive AI conversation, structured Spanish/Korean sentence pairs, voice auto-send after recording, automatic reply playback and optional continuous voice turns. Continuous mode reopens the microphone after a spoken reply; tap to finish each recording. Stop or leave the view to end it.
- Korean AI translations for English-only corpus/dictionary answers when the on-device model is available.
- Saved quiz checkpoints (including placement, question order, draft answer and grading state), AI conversation history and draft text. Existing progress keys remain unchanged. In-flight AI requests are cancelled on backgrounding; the draft remains available to retry. Live microphone capture is not resumed automatically.

## Update an existing installation

Copy the files from the update archive into the existing repository root; keep the existing `.git` directory and corpus tooling. Commit and push the changed files. Download the new IPA after the Actions build succeeds. Back up learning data first. Install the new IPA using the same SideStore account and app identity, without deleting the existing app. If iOS or the signing tool changes the effective bundle identifier, local progress may not carry over.

## Requirements

- iPhone 17 running iOS 26 or later
- Apple Intelligence enabled, with its on-device model ready
- Windows PC with Git for deployment and SideStore for personal signing (or Sideloadly)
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

Use [SideStore](https://sidestore.io/) and its [official installation guide](https://docs.sidestore.io/). After initial device pairing, connect the required local VPN and select the new IPA in SideStore's My Apps screen. Enable Developer Mode and trust the developer identity if required. Keep Apple Intelligence enabled, allow its models to download, and grant microphone and speech recognition permission when requested.

Free personal signing normally expires after seven days. Use SideStore's refresh feature (or its supported Shortcuts automation) before expiration. Automatic refresh depends on iOS and SideStore compatibility. The computer is not required for normal learning. Disconnect the local VPN after installation or renewal. Keep the same signing account and app identifier, and export a backup before deleting or reinstalling the app.

## Educational corpus

- `Tools/corpus.py` imports directly linked Tatoeba sentences, prioritizing Korean translations and falling back to English. Target: 50,000 distinct Spanish sentences; the build fails below 30,000. Each sentence can support up to four exercise formats.
- `Tools/dictionary.py` imports English Wiktionary data via Kaikki/Wiktextract. Target: 25,000 distinct headwords; minimum: 15,000 usable vocabulary questions. Definitions are in English.
- `Tools/generate.py` supplies controlled template exercises.

External data is downloaded at build time and bundled locally. Targets are not verified delivered counts. Sentence lengths and frequency bands are approximate difficulty proxies, not validated CEFR classifications. Community-contributed examples may contain errors or inappropriate material. Exact-answer matching may reject valid alternatives. AI-generated content is not independently verified.

## Pronunciation lab

Records and plays back microphone audio, provides reference speech, and measures pitch contour, median pitch, pitch range, duration, internal pauses, voiced fraction, and clipping. Recognized word timestamps are displayed. These are acoustic indicators rather than a calibrated phoneme-level pronunciation score. No trained phoneme-scoring model is included.

## Privacy and limitations

Learning records are stored locally. The AI integration uses Apple Foundation Models rather than an external LLM API or a Windows inference server. On-device speech recognition and AI availability depend on device settings and language support. The placement test is preliminary and does not certify CEFR proficiency.

For v6, Swift syntax parsing and the Foundation-only curriculum, matching, and legacy persistence tests passed. Full iOS SDK compilation and device behavior are not verified here. For v5, Swift syntax parsing, the Foundation-only legacy-state migration and round-trip test, and the corpus fixture test passed locally. This environment cannot compile against the Apple SDK or run an iPhone. The modified v5 build, audio routing, recognition, generated translations, IPA installation and automatic renewal still require GitHub Actions and device testing. Inspect GitHub Actions logs if the build fails. No guarantee of native-level proficiency or pronunciation scoring accuracy is made.

## Data attribution

- [Tatoeba](https://tatoeba.org/en/downloads): CC BY 2.0 FR, https://creativecommons.org/licenses/by/2.0/fr/. Sentence authors and IDs are bundled in `CorpusCredits.json` and exercise explanations. Changes include selection, deduplication, approximate difficulty bands, and exercise formatting.
- [English Wiktionary](https://en.wiktionary.org/) contributors: CC BY-SA 4.0, https://creativecommons.org/licenses/by-sa/4.0/. Extracted via [Kaikki](https://kaikki.org/) and Wiktextract (Tatu Ylonen, LREC 2022). Entry links appear in the separate exercise references panel. Adapted dictionary content retains CC BY-SA 4.0.

### v10.1 — conversation quality hotfix

- Spanish dialogue is generated independently of translations, feedback and suggested learner answers. The current curriculum substage determines the difficulty policy. Recent turns are passed in chronological order, with the latest learner utterance explicitly identified. Previously saved obvious echo turns are excluded from model context, not deleted from the transcript.
- Obvious echo, near-copy, repeated tutor turn and labelled/non-dialogue outputs are rejected, then retried once. If the retry fails, the original learner input is kept for another attempt instead of being presented as a tutor reply. This is a heuristic check, not a semantic guarantee.
- Validated Spanish dialogue is saved and spoken immediately; a separate annotation call supplies Korean translations and tutoring guidance without changing the spoken answer. Automatic listening resumes after both audio and annotation finish. Annotation failure does not replace or cancel a valid reply.
- The on-device Foundation Models engine, curriculum data, app identifier, audio capture and progress schema remain unchanged. Real-device conversational quality and latency require testing on iOS.
