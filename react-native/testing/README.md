# Testing skills for React Native

| Skill | What it does |
| --- | --- |
| [`react-native-testing`](react-native-testing/SKILL.md) | Write, fix and review tests for React Native and Expo apps: jest-expo setup, React Native Testing Library v13 and v14, native module and network mocks, hooks, state stores, Expo Router and React Navigation tests, Maestro and Detox end-to-end flows, exploratory device QA, release-build checks and CI. Built from testing skills and docs published by Callstack, Expo, Maestro, Wix Detox and others ([sources](react-native-testing/SOURCES.md)). |

## Install

```bash
# for every project on this machine
cp -r react-native/testing/react-native-testing ~/.claude/skills/

# or for one project
cp -r react-native/testing/react-native-testing <your-app>/.claude/skills/
```

Then ask Claude, for example "Add tests for the sign-in screen", "This test keeps warning about act()", "Set up Maestro e2e tests on EAS" or "QA the release build on an Android emulator".

For test strategy, TDD and flaky test policy across stacks, pair it with [`testing/qa/testing-qa`](../../testing/qa/testing-qa/SKILL.md).

## Layout

```
react-native-testing/
  SKILL.md                          workflow, levels, rules, output format
  SOURCES.md                        ranked sources, links, licenses, what came from each
  references/
    setup-and-mocks.md              jest-expo, RNTL versions, transforms, native mocks, MSW, timers, setup errors
    component-tests-rntl.md         queries, userEvent, async rules, matchers, custom render, anti-patterns
    hooks-state-navigation.md       renderHook, React Query, Zustand, Redux, forms, Expo Router, React Navigation
    e2e-maestro-detox.md            which journeys, Maestro or Detox, flows, EAS Workflows, test data, flakiness
    device-qa-and-ci.md             exploratory device QA, release builds, platform matrix, OTA, CI pipeline
    review-checklist.md             PR and suite review checklist, grep checks
```
