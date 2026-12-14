# Debugging skills for React Native

| Skill | What it does |
| --- | --- |
| [`frontend-expo-bug-analyse`](frontend-expo-bug-analyse/SKILL.md) | Analyse, reproduce, root-cause and fix bugs in Expo and React Native apps, or hunt for bugs in a codebase or diff. A triage workflow plus a catalogue of 425 bug classes, each with symptom, detection, cause and fix. Built from bug-finding and debugging skills and guides published by Sentry, Expo, Callstack, Vercel, Software Mansion, Anthropic and others ([sources](frontend-expo-bug-analyse/SOURCES.md)). |

## Install

Copy the skill folder into your skills directory:

```bash
# for every project on this machine
cp -r react-native/debugging/frontend-expo-bug-analyse ~/.claude/skills/

# or for one project
cp -r react-native/debugging/frontend-expo-bug-analyse <your-app>/.claude/skills/
```

Then ask Claude about a bug, for example "The app crashes on launch in the TestFlight build but not in dev", "Push notifications don't open the right screen on Android", or "Find bugs in my branch".

## Layout

```
frontend-expo-bug-analyse/
  SKILL.md                                   iron rules, triage workflow, severity, report format
  SOURCES.md                                 ranked sources, links, licenses, what came from each
  references/
    triage-and-tools.md                      symptom-to-layer table, tools, commands, logs, bisecting
    react-rendering-state-hooks.md           RS, HK: render crashes, state, keys, effects, closures
    async-network-storage.md                 AN, ST: races, offline, fetch, caching, storage, migrations
    navigation-deep-links.md                 NV, DL: expo-router, React Navigation, deep and universal links
    lists-performance-memory.md              PM: lists, recycling, jank, memory leaks, startup
    platform-layout-keyboard.md              PL: iOS vs Android, layout, safe areas, keyboard, orientation
    animation-gestures.md                    AG: Reanimated, worklets, Gesture Handler, sheets
    media-assets-fonts.md                    MA: images, fonts, splash screen, audio, video
    device-features-notifications.md         DF: permissions, push, background, camera, location
    native-build-updates.md                  NB: native modules, config plugins, EAS Build, OTA, Hermes, New Architecture
    accessibility-i18n-time.md               AX, IN, DT: screen readers, RTL, plurals, dates, time zones, money
    security-privacy.md                      SE: secrets, tokens, WebView, deep link abuse, privacy
    forms-input.md                           FM: inputs, validation, autofill, keyboards
    web-target.md                            WB: react-native-web, static rendering, DOM components
    errors-crashes-observability.md          EC: error boundaries, crash reporting, source maps
    review-checklist.md                      bug-hunting checklist, grep patterns, report format
```
