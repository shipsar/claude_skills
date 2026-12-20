# Writing skills

Agent skills for content writing: rewriting text so it reads as written by a person, and checking whether a text was likely written by a person or by AI. Each skill credits the guides and research it learned from in its `SOURCES.md`.

| Folder | What's inside |
| --- | --- |
| [`humanize/`](humanize/) | [`human-content-writer`](humanize/human-content-writer/SKILL.md): rewrites any content so it reads as human-written, keeping meaning and facts, and writes new content in that style |
| [`detect/`](detect/) | [`ai-content-checker`](detect/ai-content-checker/SKILL.md): reports how likely a text is to be AI-written, with the signals found and how sure the check can be |

The two work together: the writer runs the checker on its own rewrite and fixes what it finds. For app interface text (buttons, errors, empty states) use [`react-native-humanizer-ui-ux`](../react-native/ui-ux/react-native-humanizer-ui-ux/SKILL.md).

## Install both

Copy the whole area so the writer can find the checker's script:

```bash
for s in writing/*/*/; do cp -r "$s" ~/.claude/skills/; done
```

When copied this way the two skills sit side by side in `~/.claude/skills/`, and the writer falls back to its own checklist if it can't reach the checker's script by its repo path. Or install the plugin: `claude plugin install writing-skills@shipsar-skills`.

## Layout

```
human-content-writer/
  SKILL.md, SOURCES.md
  references/ ai-patterns.md, human-voice.md, genres.md
ai-content-checker/
  SKILL.md, SOURCES.md
  references/ signals.md, accuracy-and-limits.md, report-format.md
  scripts/ text_signals.py   (Python 3.9+, standard library only, no network)
```

Ask Claude, for example: "Humanize this blog post", "Rewrite this LinkedIn post so it sounds like me, here are three of my old posts", or "Was this cover letter written by AI?"

## A note on AI detection

No method, this one included, can prove who wrote a text. Published studies found detectors wrongly flag some human writers, especially people writing in a second language, and miss AI text that has been paraphrased. The checker reports a likelihood with its evidence and limits, and says plainly that its result should never be the only basis for a decision about a person.
