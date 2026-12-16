# Español Studio v17.5.1 — Three answer attempts

- Normal practice allows three submissions per question per round. First and second wrong submissions show remaining attempts, without automatic answer reveal. Correct submissions or the third wrong submission show the answer and Korean explanation. Existing optional hints and defer-to-review action remain available; placement remains single-attempt.
- Persist the optional wrong-submission count across resumes, reset it for each next question and retry round. Keep existing first-failure review accounting and prevent credit after automatic reveal. Build 177.

---

# Español Studio v17.5 — Answer feedback and meaning-based hints

- Show the correct answer and Korean meaning after grading both correct and incorrect submissions. Incorrect answers are locked until the next retry; no credit for copying a revealed answer. Persist the reveal flag as an optional checkpoint field.
- Use actual sentence patterns and matching Korean vocabulary glosses for the first hint, followed by the existing first-letter mask. No character-count-only fallback. Unknown patterns explicitly lack an item-specific hint; no remote AI required.
- Grammar tile feedback uses the original Korean prompt as the meaning, not a generic unit note. Starter cloze questions also include sentence translations.
- Build 176. Existing data and progress retained. Linux parser and focused Foundation tests; iOS Release build and actual device UI not verified.

---

# Español Studio v17.4.1 — SwiftUI compiler hotfix

- Split grammar tile views, drop decoding and accessibility actions into small typed helpers to address the App.swift:715 type-check timeout. Retain drag reordering, tap removal, hints and progress. Reject stale question drops.
- Build number 175. Linux syntax and existing logic tests only; iOS SDK build must be verified in Actions.

---

# Español Studio v17.4 — Grammar tiles and question-specific hints

- Grammar tile labels are lowercase and omit punctuation (including standalone punctuation tiles). Spanish accents and ñ are retained. The full original sentence, question ID, saved tile indices and audio are unchanged. Tile grading compares the visible word sequence; original orthography is shown after grading. New rounds avoid presenting an already solved visible ordering when a distinct swap is possible.
- Selected tiles can be dragged onto another selected tile to reorder; tapping removes a tile. VoiceOver actions move tiles one position forward or backward. Reordering updates the existing checkpoint, without touching learning/mastery records.
- Hints no longer display arbitrary unit notes. First-stage hints use actual answer structure or an attested vocabulary example; grammar clues are limited to observable sentence features. The next hint retains the first-letter mask; grammar hints use lowercase, punctuation-free text. Full model answers remain available at stage three. This is deterministic, not a professionally authored grammatical analysis of every item.
- Copy Sources, Tests, project.yml and README.md into the existing repository. Existing progress and review schedules are preserved. Linux Swift syntax and independent logic tests only; actual iOS drag interaction/build requires device or CI validation.

---

# Español Studio v15 — Custom study rounds and richer topic units

## Current release
- Choose 1–100 questions each round (10/20/30/50 shortcuts). Choose the exact number of review questions within that total, including zero. Due/independent-review items are prioritized; previously learned items can fill the rest. Repeated mistakes/strong hints trigger additional mastery rounds after the chosen initial count. After completion, “다음 회차 설정” opens a fresh configuration screen. One shared progress ledger and one active non-chat checkpoint remain.
- Adds 1,893 hand-authored vocabulary/phrase entries and 375 Spanish/Korean sentence pairs to the existing 65 core units via two bundled JSON resource files. Each core unit now has 32–42 vocabulary entries; A1 greeting unit has 42. The original 335 generated units, cached corpus, question IDs, references, 400-unit structure and 60 internal stages stay intact. Runtime additions are included in the curriculum/wordbook and mastery marks. Repeated vocabulary across different topics is possible; counts refer to entries, not globally unique lemmas.
- The selected unit is always used first. Only after its remaining new items cannot meet the requested count does the app use nearby units of the same CEFR band, retaining each question's original unit ID. No invented content or duplicate IDs to meet a quota; if the total new/review supply is insufficient, adjust the settings. The selected unit is not a hard cap on session size.
- Grammar uses shuffled word tiles to reconstruct a model sentence (including full legacy curriculum sentence exercises). This tests model word order, not all equally valid Spanish paraphrases. Hints and independent-mastery retries remain available. Old standalone non-curriculum reviews/diagnostic items can retain legacy formats.
- Home/Learn show the current topic, learning level, goal, resume or new practice, and six skill buttons instead of the per-skill fixed fractions. Unit selection remains unrestricted; selecting a topic does not alter the recommended progression. Today review can also use a configurable count. The wordbook and favorite quick-practice shortcuts remain unchanged.
- No new learning reset: v14's one-time reset marker is preserved. Existing progress is retained; newly added required material can reopen a previously completed core unit. No change to Gemini, API keys, companion state, icon, bundle ID, CI runner or corpus generator. The expansion is authored by AI and not professionally proofread or CEFR-certified.
- Validation: Swift Foundation regression tests on Linux, 400-unit synthetic fixture with appended material, stable legacy IDs, exact new/review count, selected-unit-first fallback, tile reconstruction, persistence, and Swift syntax parsing. Actual iOS SDK/SwiftUI compilation and device rendering are unverified.

Install by copying Sources, Tests, project.yml and README.md into the existing v10+ repository. No corpus cache invalidation required. See historical notes below.

---

# Español Studio v14.0 — Daily learning dashboard and Gemini translation recovery

## Current release
- One active non-conversation checkpoint, one curriculum mastery ledger for all six skills. Mixed batches of up to 18 questions; all required questions must be correct and required independent review cleared. Review, vocabulary book and favorites share the same question identity and checkpoint. The separate free-practice and non-chat AI Studio entry points are removed, while their source/data are retained for compatibility.
- No locked curriculum units after placement/beginner setup. Browsing a unit does not move the recommended progression. Switching the active study session requires confirmation; the old input draft is discarded but mastery and pending review records remain. Migration consolidates suspended v12 checkpoints; old 75% completion flags are recalculated from saved question marks. XP, coins, wardrobe, names and earned records are retained.
- Editable learner name (profile) and companion name (studio), adjustable XP target (30/50/100/150/200). Five procedural 3D characters with distinct proportions; penguin uses a separate egg-shaped model, flippers and beak. Fixed exposure, HDR disabled, matte lighting for a brighter predictable render. Physical rendering must be checked on device.
- Independent AI chat uses Gemini by default (gemini-3.5-flash), optional Apple AI. Enter a personal API key in AI Studio; it is stored in Keychain only, not source or backups. Use an unbilled Free Tier project to avoid charges. The user may edit the model ID. The REST request passes conversation history and asks for one JSON object with Spanish reply, Korean translations, correction and hint. A rejected response may use one extra request. No audio is sent to Gemini; text and history are sent to Google. No silent paid fallback. Rate-limit errors retain the learner input. The hint is a non-modal panel, so the microphone remains usable.
- Keep bundle ID and existing macOS runner/data build workflow. Copy Sources, Tests, project.yml and README.md over an existing v10+ checkout. Previous release notes below are historical, not current behavior.

## Validation
Actual Swift Codable/mastery/review state tests and the 400-unit synthetic fixture pass on Linux; source parsing and the framework-independent Gemini HTTP/JSON client type-check pass. No Apple SDK, iPhone rendering, Keychain, or authenticated Google API test was available. Actual corpus size depends on the build. Do not commit credentials or synthetic curriculum data.

---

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

## v11.0 — Timed conversation and Nico companion

- Start a voice or keyboard conversation with a topic and 3/5/10/15 minute wall-clock duration. The CEFR substage comes from the active curriculum. Time keeps running while paused or backgrounded; audio is stopped in the background. A farewell, manual end, or timer expiration closes the session and prevents microphone restart. New conversations start with clean context; previous conversations are archived locally.
- Reject copied answers, repeated questions (including selected common intent paraphrases), multiple questions in one response and early goodbyes; try one regeneration and, on selected familiar subjects, a contextual fallback. These are heuristic checks, not proof of arbitrary semantic equivalence or human-like model behavior. Existing on-device Foundation Models are unchanged.
- Keep corrected learner expressions separate from conversation speech. For the reported A1 study-agreement error, use a deterministic correction; other corrections are generated by the on-device model. The optional repeat practice plays the target, captures the learner separately and compares recognized words. It does not send practice speech as a dialogue turn or measure phonetic accuracy.
- Nico, a vector fox companion, gains levels from the existing XP total. Spend existing coins on nine unlockable background, fur and accessory items. Equipped items, name and purchase history are saved with existing progress. Conversation rewards are granted once on close (minimum two learner turns, capped at 80 XP/40 coins per session). No real-money purchases.
- Existing bundle ID, curriculum generator and macOS runner are unchanged. Core Swift model regression tests and source parsing were run outside Xcode; iOS SDK type checking, installation, visual rendering, microphone timing and actual model responses require device/CI verification.

## v12 — Companion Studio and conversation hints

- Optional lightbulb next to the microphone and in text mode. Pauses voice input, shows a context-aware learner reply on demand, allows Spanish sample reveal and playback, never sends that example as a learner turn. The timed session continues while hints are open. Existing correction / independent repeat practice stays separate. Hints are screened for question echo and missing translation; this is not a semantic accuracy guarantee.
- Five free species (fox, rabbit, cat, bear, penguin), shared wardrobe/coins/XP, preserves v11 save data (missing species defaults to fox). Custom names are preserved when switching. Default names follow species. Thirteen wardrobe items, category tabs, 3D previews before purchase, explicit buy/equip button, no coins charged for previews.
- Original procedural SceneKit meshes with PBR materials, shadows, lighting, idle motion (respects Reduce Motion), camera drag/zoom, cached 3D card thumbnails. No downloaded art assets. SceneKit is deprecated but still available on iOS 26; a future RealityKit migration is possible. Rendering quality/performance and iOS SDK compile require device/CI testing.
- Apple Foundation Models remains the inference backend. For a future optional local LLM engine, evaluate MLX Swift LM with an iOS 26-compatible pinned version or llama.cpp Metal, quantized Qwen3-4B-Instruct-2507 and smaller non-thinking alternatives. Download model weights separately from IPA; cache in Application Support, verify size/integrity, bound context and generation, and measure memory, thermal behavior, first-token latency and repeat/grammar accuracy on the actual iPhone 17 before making it default. No API key required for local inference. Do not assume it outperforms Apple without testing.
- Mandatory end-of-session retry rounds for ordinary learning, supplemental practice, vocabulary and scheduled review. Preserve original question positions, repeat only unresolved wrong answers until correct, retain first-pass score and save retry state independently per session. Placement exams remain first-attempt-only. An already-open pre-v12 session cannot reconstruct earlier per-question errors that were not saved in its checkpoint; its currently displayed error can be recovered. Existing long-term review scheduling remains separate. Foundation-only Swift regression tests cover multi-round retries, resumed retry state, duplicate answer submission, all-correct pass, legacy checkpoints and placement exclusion.

## v12.1 — 즉시 정정, 학습 힌트, 둥근 서체

- 오답 이후 입력 및 선택을 잠그지 않고, 텍스트 정정 후 다시 확인하면 로컬 채점으로 즉시 정답 처리. 선택형과 말하기도 재시도 가능.
- 첫 오답과 정정 성공만 기록하며 같은 문항의 정답 보상은 한 번만 지급. 정정된 문항은 해당 세션의 오답 라운드에서 제외하고 첫 시도 정답률은 유지.
- 모든 일반 학습 영역에 3단계 힌트: 맥락/학습 방법, 첫 글자 또는 보기 좁히기, 선택적 모범 답안. 레벨 진단에는 힌트를 제공하지 않음. 힌트 단계는 현재 문항에 저장.
- 정답 후 계속하기는 설명/AI 번역/발음 재생과 독립적으로 즉시 표시.
- 앱 전역에 시스템 rounded 서체를 사용하고 기존 serif 제목 제거. 한국어는 iOS 지원 글꼴로 fallback.

- 한 발화에서 정정한 목표 문장 전체가 연속된 단어로 들어 있으면 정답. 단어 일부나 순서가 다른 문장은 불인정. 말하기, 발음 연습, AI 회화 중 다시 말하기 및 스페인어 받아쓰기 음성 답변에 적용. 일반 텍스트 채점과 객관식은 기존 전체 답안 일치 유지.
- 목표 문장 인식 시 무음 기준 0.60초, 미일치 상태 1.85초, 자유 회화 기존 1.35초. 확정 ASR 결과에 정답이 들어 있으면 추가 인식 대기 없이 채점. 미확정 결과 자체는 채점하지 않음. 실제 시간은 기기와 모델에 의존.
- Foundation-only tests cover corrected transcript span, wrong partial/word substring rejection, persisted hints, retry rewards and endpoint behavior. Swift syntax parse passed; full iOS SDK build and microphone/typography testing remain unverified.

## v12.2 — 인라인 힌트 및 도움받은 문항 복습

- 1단계 학습 가이드는 기존처럼 별도 설명으로 표시. 2단계 첫 글자, 3단계 모범 답안은 답안 입력창의 옅은 안내 텍스트로 표시하며 실제 답안은 자동 입력하지 않음. 올바른 접두사를 입력하면 나머지 힌트만 옅게 표시. 말하기는 마이크 아래 안내 영역, 선택형은 후보 흐리기 및 정답 후보 강조.
- 2단계 이상 열면 즉시 복습 목록에 등록. 해당 세션 종료 후에는 힌트를 하나도 사용하지 않고 정답을 맞힐 때까지 집중 복습. 신규 문항에서 1단계만 사용한 정답은 별도 복습 대상에 넣지 않되, 이미 집중 복습 대상인 문항은 1단계만 사용해도 다시 출제. 다른 세션으로 이동해도 독립 풀이 필요 여부를 저장.
- 도움받아 맞힌 답은 정답으로 표시하되 독립 숙달은 별도 확인. 동일 세션 내 같은 문항의 정답 수, XP 및 코인 중복 지급 방지. 일반 학습에서 독립 재정답 후에도 장기 복습 목록 유지. 복습 세션에서 독립적으로 맞히면 기존 간격 반복 일정 적용.
- 기존 저장 형식과 앱 식별자 유지. 레벨 진단 시험은 힌트 및 반복 복습 제외.

- 모든 정답형 퀴즈(6영역, 추가 연습, 자유 문제은행, 단어장, 오답·즐겨찾기 복습)에 동일 규칙 적용. 발음 연습과 회화 표현 다시 말하기에도 3단계 도움 및 오답 추천을 추가. 자유 회화·자유 작문은 정답이 하나가 아니므로 도움은 제공하되 모범 답안 일치를 강제하지 않음.
- 같은 문제를 연속 3회 오답 제출하면 문제 즐겨찾기 추천. 정답 제출 시 연속 횟수 초기화. 추천 거절 후에는 추가 3회 연속 오답이 쌓일 때 다시 표시. 별도 문제 즐겨찾기 저장, 복습 탭에서 모아 풀기 및 삭제, 단어장 즐겨찾기는 기존대로 유지. 오답 중복 제출은 추천 카운터에는 포함하되 기존 점수/XP 기록 정책 유지.
- Foundation Swift 상태 테스트: 6개 영역 공통 규칙, 강한 힌트 이후 첫 번째 힌트만 사용한 재정답 재출제, 독립 정답 종료, 교차 세션 저장, 추천 및 즐겨찾기 복원 통과. iOS SDK 컴파일과 실제 UI 렌더링은 미검증.

## v12.3 — 타이핑 도중에도 이어지는 힌트

- 답안 입력창에서 2·3단계 힌트를 열어도 입력값과 커서 위치를 유지하고, 입력한 글자 바로 뒤에 남은 첫 글자/모범 답안만 희미하게 표시. 실제 답안에는 힌트 문자가 들어가지 않음.
- 대소문자, 악센트, 생략된 문장부호와 연속 공백을 고려해 일치하는 접두사를 계산. 오타가 있으면 힌트가 사라지는 대신 첫 불일치 단어부터 별도 줄에 표시하고 입력 부분을 확인하도록 안내.
- UIKit의 동일한 두 텍스트 레이아웃을 사용해 여러 줄에서도 힌트 위치를 맞춤. 기존 복습, 즐겨찾기, 채점 및 XP 정책 유지. 실제 iOS 렌더링과 키보드 동작은 기기 검증 필요.

## v12.4 — 둥근 빈칸 힌트

- 2단계 첫 글자 힌트의 점 표시를 연보라색 라운드 슬롯(글자당 짧은 밑줄 하나)으로 변경. 말하기와 발음 연습에도 동일한 렌더러 적용. 3단계 답안은 옅은 실제 글씨로 표시.
- 타이핑한 접두사, 커서, 여러 줄 입력 및 오타 안내 유지. 기존 힌트 사용 횟수, 복습/즐겨찾기, 보상 정책 변경 없음.

## v13.1 — character facial geometry and Gemini setup

- Species-specific face surfaces drive eye, highlight, muzzle, mouth, and glasses positions. The initial camera is closer to a front view. Run `python3 Tests/test_pet_face.py` for the Swift geometric visibility checks; this is not a SceneKit render test.
- Gemini settings provide one save-and-test action, accept AI Studio authorization keys via `x-goog-api-key`, show only saved-key status, and allow explicit replacement/deletion. Never put keys in source, ZIPs, backups or Git. For personal use, enter your own key on the phone; a public production app should use a secured backend. Rotate any shared key via Google AI Studio and verify the replacement. Live API and device rendering require an actual device test.

## v13.2 — Conversation flow and responsiveness

- In a voice conversation the central recording button now finalizes and submits the current recording immediately instead of cancelling the whole conversation. ASR still needs to finish recognition; tapping during AI playback skips playback and starts listening. The explicit End Conversation control remains separate.
- Reject hints copied from previous learner turns, including old cached suggestions. For a common beginner greeting dead-end, add a new everyday question and use a matching example answer. Validate new suggestions against the actual latest tutor message and learner history. Hints remain visible during speech, and validated hints are cached.
- Gemini receives the actual latest learner utterance as the user role; instructional metadata stays in the system instruction. Limit history to 16 turns, request concise JSON (768 tokens A1/A2, 1280 higher levels), and offer Flash-Lite in settings. The minimum thinking setting remains unchanged. A valid greeting reply can be advanced locally without another network request. No automatic switch to a paid model.
- These are code-level changes; iOS device recognition and remote API latency still require real-device measurement.

## v14.0 — Daily learning dashboard, translation recovery and learning reset

- Home and Learn use a daily-practice dashboard: current selected unit, remaining mastery, daily XP goal, due reviews, one resumable checkpoint and six actionable skill cards. Each area uses the same curriculum question IDs and marks; switching routes retains completed marks and queues pending mistakes. A short lesson contains up to 12 questions. Unit selection is free and moved to a dedicated picker. A completed lesson is not necessarily a completed unit.
- Translation output now accepts complete Korean turn translations as well as aligned sentence translations. Missing lines get one automatic, independent translation-only repair request; the bubble exposes an explicit retry action if repair is unsuccessful. Repair never changes the Spanish reply or stops the microphone, and merges by stable IDs into the latest draft. An extra Gemini request is used only when necessary.
- This personal-app update intentionally resets learning state once on first launch (including XP, coins, reviews, favorites, chat history, placement and checkpoints). It starts at A1, keeps the learner name, daily goal, owned cosmetics and the independent Keychain/API settings. The one-time reset marker is stored outside the progress payload; subsequent launches preserve new progress. Profile also offers a confirmed manual reset. Exported JSON files outside the app are not deleted; restoring an old file explicitly will restore its data.
- New original 1024×1024 RGB app icon, with Spanish ñ and a speech bubble. The app bundle ID remains unchanged.
- Linux Swift model tests and parsing only; actual Apple SDK, device UI, and live authenticated API remain unverified.

## v16 — Cozy companion studio and persistent study settings
- Preferences are saved per skill as soon as edited, including before starting a round. Turn off the remember toggle for a one-off round; a capacity adjustment never silently replaces the stored preference. Resetting learning keeps these preferences.
- Original SceneKit miniature worlds: free garden, meadow, sunset village, forest, camping, study room and cafe. Existing background IDs and owned accessories remain compatible.
- Distinct species geometry, rounded ears, expressive face detail, species-specific tail/paw shapes, warm scene lighting; character-only rotation and pinch zoom.
- Shop cards show standalone accessory renders, scenery thumbnails, and character portraits. Added room, cafe, satchel, flower and beret. No external assets or paid services added.
- Linux Swift model/geometry tests do not exercise SceneKit or the iOS SDK; inspect visual quality, rendering performance and gestures on device.

## v17 — Korean-only study content and unified home

- The former Home and Learn tabs are merged into one Study tab (Study / Review / AI Studio / Profile). Current topic, goals, saved session, study rounds, wordbook and companion are accessible in one place.
- Korean teaching content is mandatory at the curriculum, supplemental-bank and session-entry boundaries. English-only source rows remain in the raw corpus; units without at least four distinct Korean vocabulary meanings and four Korean multiword examples are withheld from the active path. Korean direct translations are retained. External dictionary headwords are localized only using independently authored basic glosses or unambiguous exact matches in the authored Korean curriculum. No per-question API request, and no claim of complete dictionary translation.
- 152 additional authored vocabulary items and 12 article-related example sentences in the core curriculum. Article choices use the article family instead of unrelated English glosses. In the full-size synthetic expansion test, 65 active units and 6,486 eligible questions remain; actual corpus counts depend on downloaded data. The raw 400-unit fixture is not the active curriculum.
- Stored English-only review/favorite payloads are preserved in deferred fields and can re-enter the active queues after localization. A checkpoint with unavailable/English items is closed so it cannot resume an invalid question; XP, correct marks, preferences, cosmetics and API settings are not reset. Restoring old backups applies the same filter. If the selected unit is withheld, an available unit at the learner's current level is selected.
- Validation uses Linux Swift, not iOS SDK or the live external corpus. The new Korean glosses and sample sentences have not been professionally reviewed.

## v17.1 — Fixed mastery denominators
- Profile now displays unique mastered eligible curriculum question IDs against all eligible IDs in the current recommended sublevel (e.g. A1.1), not cumulative correct submissions / attempts. The denominator is independent of study rounds, repeats and review scheduling. Every skill uses the same mastery ledger as unit completion. No progress reset.
- Study dashboard shows selected unit mastery separately from recommended sublevel. Repeated correct answers do not increase mastery; losing a previously mastered mark reduces only the numerator. Totals can change when the level or installed curriculum changes, not when answering questions. Empty content is labeled unavailable.

## v17.2 — Delayed-recall mastery
- First unaided success is coverage; mastery requires three independent confirmations separated by at least 24 and 72 hours. Subsequent checks: 7, 14, 30, 60 days; no early-review interval extension. A wrong/assisted response resets confirmation, not prior learning coverage.
- All curriculum review routes share the same ledger. Old units remain eligible across CEFR bands, with overdue/independent-recovery items prioritized. User-selected review quotas remain unchanged.
- Legacy correct flags retain first-pass coverage and XP but do not prove retention; legacy attempts are scheduled for re-confirmation.
- Unit completion is coverage rather than long-term mastery so advancing does not require waiting days for every item. This is an app heuristic, not a validated CEFR assessment.

## v17.3 — Learning progress as primary metric
- Study dashboard and unit overview show unique first-pass independent successes / eligible unit questions. Profile shows overall installed A1–C2 curriculum progress, current recommended sublevel progress, and per-skill progress. Long-term mastery remains a secondary metric.
- Repeat attempts and later mistakes do not reduce or double-count first-pass progress. Denominators depend only on the installed eligible curriculum, not attempts; switching units/levels or changing curriculum content can change the relevant totals.
- No state schema changes, resets or changes to spaced review. Overlay this update onto the existing complete project; this archive does not contain the base curriculum JSON or other unchanged sources.
- Validation: Swift syntax parsing and standalone synthetic ledger test; full original regression suites require missing base project files. iOS build/device UI not tested.
