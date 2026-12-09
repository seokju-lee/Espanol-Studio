# Español Studio 3 — iPhone 17

## Windows에서 무료 개인 설치
1. GitHub 계정을 만들고 새 저장소를 생성합니다. 공개 저장소의 표준 GitHub-hosted runner는 무료이며, 비공개 저장소는 사용량 제한/과금 정책을 확인하세요. 공개 저장소에는 개인정보나 백업을 업로드하지 마세요.
2. ZIP을 풀고 이 폴더의 모든 파일(숨김 `.github` 포함)을 저장소의 main 브랜치에 올립니다. GitHub Desktop을 이용해도 됩니다.
3. GitHub Actions → Build unsigned iPhone IPA → Run workflow. 빌드가 성공하면 Artifacts의 Espanol-Studio-IPA를 다운로드하고 압축을 풀어 IPA를 얻습니다.
4. https://sideloadly.io/ 에서 Sideloadly를 설치하고 공식 Windows 설치 안내에 따라 필요한 Apple 구성요소를 설치합니다. USB로 아이폰 연결, 신뢰 승인, 무료 Apple 계정으로 IPA 서명 및 설치. 필요하면 iOS 설정에서 개발자 모드 및 개발자 신뢰를 활성화합니다.
5. 동일 Wi-Fi에서 기기 동기화 및 Sideloadly Automatic Refresh를 활성화하고 Windows 시작 시 실행하도록 설정합니다. 만료 전 PC와 기기가 연결되어야 합니다. 동일 앱 ID/계정 유지, 삭제 전 백업 권장.
6. 아이폰 설정에서 Apple Intelligence를 활성화하고 모델 준비를 완료합니다. 스페인어 음성 인식 모델 지원 여부도 확인합니다. 앱의 AI는 Apple Foundation Models만 사용하며 외부 API/PC를 호출하지 않습니다.

## 기능
기존 72문제, 24문항 간이 진단, 6개 영역, 오답 간격 반복, XP/코인, 로컬 기록에 더해 AI 회화, 첨삭, 생성형 수업, 인식 문장 비교, JSON 백업/복원을 구현합니다. 코인은 핵심 콘텐츠 해금에 필요하지 않습니다. 생성형 수업은 검수된 대규모 콘텐츠 DB의 대체물이 아닙니다. 발음 비교는 단어 편집 거리이며 음소/억양 평가가 아닙니다.

## 검증
Linux Swift 구문 파싱만 확인했습니다. Apple SDK 타입 검사, GitHub 빌드, Sideloadly 서명, iPhone 실기기 기능은 미검증입니다. GitHub Actions의 빌드 로그를 확인하세요. AI 모델의 지원 언어 및 상태, 음성 인식 가용성은 기기 설정에 따라 달라집니다. Apple 무료 서명은 통상 7일마다 갱신해야 하며 자동 갱신 성공은 보장되지 않습니다.

## 4.0 corpus edition
GitHub Actions builds corpus before compiling iOS. `Tools/corpus.py` imports directly linked Tatoeba sentences with author and sentence-ID attribution (CC BY 2.0 FR), preferring Korean and falling back to English. It targets 50,000 unique Spanish sentences and fails the build below 30,000. Up to four exercises per sentence. `Tools/dictionary.py` retrieves English Wiktionary structured data via Kaikki/Wiktextract and targets 25,000 distinct headwords (minimum 15,000 usable vocabulary questions); English glosses, not fabricated Korean translations. Both scripts require internet at BUILD time only. The app uses bundled JSON, no corpus downloads during use. CorpusStats.json records actual sentence and exercise counts. Dataset source changes may break the build; no external full import has been run in this environment. Length/frequency bands are rough difficulty proxies and not CEFR validation. Starter placement remains separate. Community contributed data is not individually reviewed and can contain inappropriate or erroneous examples. Exact answer matching can reject valid alternatives. The original controlled templates are not a certified curriculum.

### Attribution
Tatoeba https://tatoeba.org/en/downloads — CC BY 2.0 FR https://creativecommons.org/licenses/by/2.0/fr/ ; individual sentence authors and IDs are bundled in CorpusCredits.json and shown in exercise explanations. Changes: selection, deduplication, rough difficulty bands, exercise formatting. Wiktionary contributors https://en.wiktionary.org/ — CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/ ; extracted via https://kaikki.org/ and Wiktextract (Tatu Ylonen, LREC 2022); entry links in exercise explanations. Adapted dictionary content retains CC BY-SA 4.0.

### Pronunciation
Records real microphone samples and reports acoustic pitch contour, median pitch, pitch range, duration, internal pauses, voiced fraction and clipping; displays recognized word timestamps and allows recording playback. These are measured acoustic indicators, not calibrated phoneme accuracy. No phoneme-level model or trained scoring rubric is included. No artificial native-likeness score. Device compile and microphone tests remain necessary.
