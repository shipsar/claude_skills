# Sources and credits

`testing-qa` merges ideas from the testing and QA skills and guides below, ranked by how much they shaped it. All text here is written fresh; no source file was copied.

Sources were read on 14 December 2026 from their published pages and registry listings. Where a commit was not visible, the column says n/a.

| # | Source | Publisher | Link | License | Commit |
| --- | --- | --- | --- | --- | --- |
| 1 | test-driven-development, verification-before-completion, systematic-debugging (condition-based waiting) | Jesse Vincent (obra/superpowers) | [github.com/obra/superpowers](https://github.com/obra/superpowers) | MIT | n/a |
| 2 | Best practices for Playwright tests | Microsoft Playwright | [playwright.dev/docs/best-practices](https://playwright.dev/docs/best-practices) | Apache-2.0 (docs) | n/a |
| 3 | webapp-testing (look first, then act; server lifecycle helper) | Anthropic | [github.com/anthropics/skills](https://github.com/anthropics/skills) | Apache-2.0; ideas only | n/a |
| 4 | test-driven-development, incremental-implementation, debugging-and-error-recovery, browser-testing-with-devtools | Addy Osmani | [github.com/addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) | MIT | n/a |
| 5 | tdd (vertical slices), diagnosing-bugs (ends in a regression test) | Matt Pocock | [github.com/mattpocock/skills](https://github.com/mattpocock/skills) | MIT; ideas only | n/a |
| 6 | property-based-testing, mutation-testing | Trail of Bits | [github.com/trailofbits/skills](https://github.com/trailofbits/skills) | CC BY-SA 4.0; ideas only | n/a |
| 7 | e2e-testing (page objects, flaky test quarantine, CI artifacts) | Affaan Mustafa (Everything Claude Code) | [tessl.io listing](https://tessl.io/registry/skills/github/affaan-m/everything-claude-code/e2e-testing) | Not stated on the page; ideas only | n/a |
| 8 | Guiding principles | Testing Library | [testing-library.com](https://testing-library.com/docs/guiding-principles) | MIT | n/a |
| 9 | Software Engineering at Google: testing chapters (test sizes, flaky tests) | Google | [abseil.io/resources/swe-book](https://abseil.io/resources/swe-book) | CC BY-NC-ND 4.0; ideas only | n/a |
| 10 | The Practical Test Pyramid | Ham Vocke on martinfowler.com | [martinfowler.com](https://martinfowler.com/articles/practical-test-pyramid.html) | Ideas only | n/a |
| 11 | Claude Code best practices (give the agent a check to run; ask for evidence) | Anthropic | [code.claude.com/docs/en/best-practices](https://code.claude.com/docs/en/best-practices) | Ideas only | n/a |

## What came from each

1. **obra/superpowers:** watch the test fail before writing code; delete code written before its test; one failing test at a time; never claim done without running the check; wait for conditions, not time.
2. **Playwright best practices:** test user-visible behaviour; isolation per test; role and label locators; web-first assertions; traces on CI; lint for floating promises; sharding; cross-browser projects.
3. **Anthropic webapp-testing:** for quick agent checks, make sure the server runs, look at the rendered page first, then act and check; clean up servers and browsers afterwards.
4. **Addy Osmani:** red-green-refactor with the test pyramid; thin vertical slices each tested and committed; reproduce, localize, reduce, fix, guard.
5. **Matt Pocock:** vertical slices rather than layers; bug work ends with a regression test.
6. **Trail of Bits:** properties (round trip, invariants, idempotence, oracle) and mutation testing as the test of the tests.
7. **Everything Claude Code:** page objects with locator fields, quarantine of flaky tests, `--repeat-each` to find flakes, CI artifacts and reporters.
8. **Testing Library:** tests that resemble how software is used give the most confidence; query by role and label.
9. **Software Engineering at Google:** small, medium and large test sizes; the cost of flaky tests; hermetic tests.
10. **Practical Test Pyramid:** levels, contract tests between services, pushing tests down to the cheapest level.
11. **Claude Code best practices:** the agent needs something that comes back pass or fail; ask for the command and its output as evidence.

## Where the sources disagreed

- **Pyramid or trophy.** Backend-leaning sources favour many unit tests; UI-leaning sources favour integration and component tests. This skill picks the shape by the kind of app and keeps end-to-end tests few either way.
- **Mocks.** Some guides mock all dependencies for unit isolation; superpowers and Testing Library warn that this tests the mocks. This skill mocks only boundaries the team doesn't own and uses real databases for query code.
- **Retries.** Some CI configs retry to get green; Google and superpowers treat a pass on retry as a flake to fix. This skill allows retries only as a reporting tool, with tracked quarantine.
