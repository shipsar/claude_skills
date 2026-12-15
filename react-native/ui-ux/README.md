# UI/UX skills for React Native

| Skill | What it does |
| --- | --- |
| [`react-native-ui-ux`](react-native-ui-ux/SKILL.md) | Design, build and review beautiful, native-feeling React Native and Expo screens. Merged from ten UI/UX skills published by Expo, Anthropic, Vercel, Callstack, Software Mansion, Google and Figma ([sources](react-native-ui-ux/SOURCES.md)). |
| [`react-native-humanizer-ui-ux`](react-native-humanizer-ui-ux/SKILL.md) | Make an app feel made by people for people: voice and tone, human microcopy, removing AI-writing tells from UI text, empathy and inclusion, and earned personality and delight. Merged from the Humanizer agent skill and guidance by Apple, Google, Atlassian, Shopify, Mailchimp, Microsoft and Nielsen Norman Group ([sources](react-native-humanizer-ui-ux/SOURCES.md)). |

The two skills work together: `react-native-ui-ux` covers how a screen looks, moves and performs; `react-native-humanizer-ui-ux` covers what it says and how it feels.

## Install

Copy the skill folder into your skills directory:

```bash
# for every project on this machine
cp -r react-native/ui-ux/react-native-ui-ux ~/.claude/skills/
cp -r react-native/ui-ux/react-native-humanizer-ui-ux ~/.claude/skills/

# or for one project
cp -r react-native/ui-ux/react-native-ui-ux <your-app>/.claude/skills/
cp -r react-native/ui-ux/react-native-humanizer-ui-ux <your-app>/.claude/skills/
```

Then ask Claude to build or review a screen, for example "Design the onboarding screen for my Expo app", "Review the UI of src/screens/home", "Rewrite the error messages in checkout so they sound human" or "Humanize the copy in locales/en.json".

## Layout

```
react-native-ui-ux/
  SKILL.md                         core workflow and non-negotiables
  SOURCES.md                       the ten sources, links, licenses, what came from each
  references/
    design-direction.md            subject, design plan, color, type, layout, DESIGN.md, Figma/Stitch handoff
    design-tokens.md               theme folder, tokens, component contract, self-critique
    platform-native.md             navigation, tabs, sheets, controls, icons, safe areas, keyboard
    motion-and-gestures.md         frequency gate, springs and curves, gestures, haptics, reduced motion
    accessibility-and-content.md   a11y, Dynamic Type, four screen states, forms, UI writing
    performance.md                 lists, images, re-renders, startup
    visual-assets.md               screen research, illustrations, images, icons, store screenshots
    visual-review.md               simulator screenshots, rubric, ship gate for placeholders
    review-checklist.md            fast pass, 25 tells of generic UI, grep checks, output format

react-native-humanizer-ui-ux/
  SKILL.md                         what "human" means, workflow, non-negotiables
  SOURCES.md                       the sources, links, licenses, what came from each
  references/
    voice-and-tone.md              voice chart, four tone dials, tone map by moment, pronouns, word list
    microcopy-patterns.md          buttons, errors, empty states, alerts, permissions, notifications, paywalls
    ai-tells-in-ui-copy.md         humanizer pass, AI-writing tells in UI text, in-app AI replies, grep checks
    empathy-and-inclusion.md       stress cases, sensitive moments, plain and inclusive language, names, culture
    personality-and-delight.md     needs ladder, deep vs surface delight, celebrations, mascots, expressive moments
    humanizer-review.md            fast pass, moment checks, 15 verbal tells, output format
```
