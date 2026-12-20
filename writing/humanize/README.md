# Humanize skills

| Skill | What it does |
| --- | --- |
| [`human-content-writer`](human-content-writer/SKILL.md) | Rewrites any content (blog posts, articles, social posts, emails, web and product copy, cover letters, essays) so it reads as written by a person, keeping the meaning, facts and quotes, and writes new content in that style. Removes AI patterns, adds specifics and voice, matches a writing sample, never invents facts, and self-checks with [`ai-content-checker`](../detect/ai-content-checker/SKILL.md). Built from GOV.UK, US plain language, Google and Microsoft style guides, Google Search guidance, two open humanizer skills and published research ([sources](human-content-writer/SOURCES.md)). |

## Install

```bash
cp -r writing/humanize/human-content-writer writing/detect/ai-content-checker ~/.claude/skills/
```

Then ask Claude, for example "Humanize this post" or "Make this email sound like me, not ChatGPT".
