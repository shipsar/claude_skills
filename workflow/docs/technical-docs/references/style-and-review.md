# Style, diagrams, drift audits and review

## Contents

1. Writing style
2. Examples and code blocks
3. Diagrams as code
4. Auditing docs for drift
5. Docs in CI
6. Review checklist

## 1. Writing style

Drawn from Google's developer documentation style guide and plain-language practice:

- **Second person, present tense, active voice:** "You configure the key in Settings", "The server returns 404".
- **Lead with the point.** First sentence of a page or section says what it's for or the answer.
- **Short sentences and paragraphs.** One idea per paragraph. Lists for steps and options; tables for comparisons.
- **Plain words.** "Use" not "utilize", "start" not "initiate". Define a term the first time; use it the same way every time.
- **Specific over vague:** numbers, names, exact UI labels, exact error messages.
- **Conditions before instructions:** "If the build fails, run X", so the reader knows whether the step applies before reading it.
- **Sentence-case headings** that say what the section does ("Rotate a key", not "Key rotation considerations").
- **No "simply", "just", "easy", "obviously".** They make readers who are stuck feel worse.
- **Inclusive, global English:** avoid idioms and culture-specific examples; many readers translate.
- **Accessible:** descriptive link text, alt text for images, don't convey meaning by color alone, real headings for structure.
- **Date things that age:** "As of December 2026" on anything about versions, limits or prices.

## 2. Examples and code blocks

- Every code block is copy-pasteable and was run. Mark the language for highlighting.
- Show the expected output after commands where it helps the reader confirm success.
- Use placeholders that are obviously placeholders (`<your-api-key>`, `example.com`) and explain them once.
- Don't include the prompt (`$`) in blocks meant for copying, or include it consistently and say so.
- Keep examples minimal but realistic; show the common case first, edge cases after.
- Prefer testing examples automatically: doctests, snippets compiled in CI, or examples imported from real test files.

## 3. Diagrams as code

- Mermaid (renders on GitHub and most doc sites) for flowcharts, sequence diagrams, ER diagrams and state machines; PlantUML or D2 where needed; C4 model levels (context, container, component) for architecture.
- Keep the source in the repo so diagrams change with the code in PRs.
- One diagram, one question: "how does a payment flow?" not "everything".
- Label arrows with what flows (requests, events, data) and direction.
- Add a sentence of text explaining the diagram for readers who can't see it.

```mermaid
sequenceDiagram
  Client->>API: POST /charges (Idempotency-Key)
  API->>DB: find key
  alt key seen
    API-->>Client: original response
  else new key
    API->>Provider: create charge
    API->>DB: store key + response
    API-->>Client: 201 Created
  end
```

## 4. Auditing docs for drift

When asked to check docs, or before a release:

1. **Diff what changed** since the last release or in the PR: new or renamed commands, flags, env vars, endpoints, config keys, UI labels, error messages, versions.
2. **Map changes to docs:** for each change, search the docs for the old name and the feature. Build a coverage map: documented and correct, documented but wrong, not documented.
3. **Fix facts directly:** paths, commands, counts, versions, renamed options. These are safe.
4. **Ask before subjective or risky changes:** rewriting narrative, changing recommendations, version bumps, removing pages, editing past changelog entries.
5. **Run the docs:** quick start from a fresh clone, every command in changed how-tos.
6. **Check links:** internal links and anchors, and external links (with a link checker).
7. Report gaps that need new pages rather than inventing large content unasked.

Signals of drift to grep for: references to files that don't exist, env vars in docs but not in `.env.example` (or the reverse), CLI flags not in `--help`, endpoints not in the OpenAPI spec, version numbers that don't match the package files.

## 5. Docs in CI

- Lint prose and Markdown (markdownlint, Vale with a style package).
- Check links (lychee, markdown-link-check).
- Build the docs site on every PR and fail on warnings; deploy previews for review.
- Generate reference docs from code or schemas in CI and fail if the committed version is stale.
- Test code samples (doctests, compiled snippets).
- A PR template line: "Docs updated, or not needed because ...".

## 6. Review checklist

- [ ] The doc has one type and one reader; title says what it helps with.
- [ ] The first lines tell the reader whether they're in the right place.
- [ ] Facts match the current code: commands run, endpoints and options exist, versions correct.
- [ ] Every example was run and its output is current.
- [ ] Prerequisites, permissions and environment variables are listed.
- [ ] Errors and troubleshooting for known failure modes are covered.
- [ ] No duplicated facts that will drift; links to the single source of truth.
- [ ] No secrets, internal hostnames or personal data.
- [ ] Links work; images have alt text; headings are real headings.
- [ ] Style: active voice, second person, plain words, no "simply/just".
- [ ] Linked from where readers will look.
- [ ] Changelog and ADRs updated if the change is user-facing or a significant decision.
