# UI/UX skills for React Native

| Skill | What it does |
| --- | --- |
| [`react-native-ui-ux`](react-native-ui-ux/SKILL.md) | Design, build and review beautiful, native-feeling React Native and Expo screens. Merged from ten UI/UX skills published by Expo, Anthropic, Vercel, Callstack, Software Mansion, Google and Figma ([sources](react-native-ui-ux/SOURCES.md)). |

## Install

Copy the skill folder into your skills directory:

```bash
# for every project on this machine
cp -r react-native/ui-ux/react-native-ui-ux ~/.claude/skills/

# or for one project
cp -r react-native/ui-ux/react-native-ui-ux <your-app>/.claude/skills/
```

Then ask Claude to build or review a screen, for example "Design the onboarding screen for my Expo app" or "Review the UI of src/screens/home".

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
    review-checklist.md            fast pass, 20 tells of generic UI, grep checks, output format
```
