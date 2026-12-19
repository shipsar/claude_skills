# Detect skills

| Skill | What it does |
| --- | --- |
| [`ai-content-checker`](ai-content-checker/SKILL.md) | Reports how likely a text is to be AI-written as one of five bands with a confidence level, the signals found on each side with quotes, and the limits of the check. Uses a local Python signal script and the close-reading method expert readers used in published research. Never gives a flat verdict, and warns against using the result alone to judge a person ([sources](ai-content-checker/SOURCES.md)). |

## Install

```bash
cp -r writing/detect/ai-content-checker ~/.claude/skills/
```

Then ask Claude, for example "Was this written by AI?" or "Check this cover letter for AI writing".
