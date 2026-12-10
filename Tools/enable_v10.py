"""Patch existing CI without changing its runner, Xcode selection or signing."""
from pathlib import Path
root=Path(__file__).resolve().parents[1]
p=root/'.github/workflows/ios.yml';s=p.read_text(encoding='utf-8')
if 'python3 Tools/expand_v10.py' not in s:
    anchor='          python3 Tools/dictionary.py\n'
    if s.count(anchor)!=1:raise SystemExit('Expected one dictionary build step; inspect ios.yml manually.')
    s=s.replace(anchor,anchor+'          python3 Tools/expand_v10.py\n')
if '            Sources/CurriculumExpansionStats.json' not in s:
    anchor='            Sources/CorpusStats.json\n'
    if s.count(anchor)!=1:raise SystemExit('Expected one artifact path; inspect ios.yml manually.')
    s=s.replace(anchor,anchor+'            Sources/CurriculumExpansionStats.json\n            Sources/CurriculumExpanded.json\n')
# Cache all generated data together; include the immutable v10 base and builders.
if 'id: learning_data_cache_v10' not in s:
    anchor='      - name: Build offline corpus (required)\n'
    if s.count(anchor)!=1:raise SystemExit('Expected one offline corpus step; inspect ios.yml manually.')
    cache='''      - uses: actions/cache@v4
        id: learning_data_cache_v10
        with:
          path: |
            Sources/Corpus.json
            Sources/CorpusCredits.json
            Sources/VocabularyIndex.json
            Sources/CorpusStats.json
            Sources/Dictionary.json
            Sources/CurriculumExpanded.json
            Sources/CurriculumExpansionStats.json
          key: learning-v10-${{ hashFiles('Tools/corpus.py', 'Tools/dictionary.py', 'Tools/expand_v10.py', 'Sources/Curriculum.json') }}
'''
    s=s.replace(anchor,cache+anchor+"        if: steps.learning_data_cache_v10.outputs.cache-hit != 'true'\n")
    anchor='      - name: Generate Xcode project\n'
    if s.count(anchor)!=1:raise SystemExit('Expected one Xcode project step; inspect ios.yml manually.')
    s=s.replace(anchor,'''      - name: Verify curriculum expansion
        run: |
          python3 Tests/test_expansion.py
          python3 Tests/test_persistence.py
          python3 Tests/test_expanded_swift.py Sources/CurriculumExpanded.json
          cat Sources/CurriculumExpansionStats.json
'''+anchor)
p.write_text(s,encoding='utf-8');print('v10 CI enabled (existing runner preserved)')
