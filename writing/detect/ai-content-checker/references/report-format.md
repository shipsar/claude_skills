# Report format

Put the answer first. Keep the report as short as the evidence allows; a 200-word post needs a short report.

## Template

```markdown
**Likelihood:** <Likely AI-written | Leaning AI | Can't tell | Leaning human | Likely human-written>
<optional: , possibly mixed or AI-edited>
**Confidence:** <low | medium | high>, because <one line: length, genre, what was available>

**Pointing to AI**
- <signal>: "<short quote>" (<where: paragraph or heading>)
- <signal>: <measured value from the script, with what it means>

**Pointing to a person**
- <signal>: "<short quote>"

**What limits this check**
- <length, genre, second-language writing, possible editing, sections not read>

**Next step**
<one or two lines; for high-stakes checks, the fair next step from accuracy-and-limits.md section 6>
```

Rules:

- Quote short fragments (under 15 words each), enough to find the passage.
- List signals strongest first. Three to six per side is usually enough; say "and N more of the same kind" rather than listing every stock word.
- Use the script's numbers only where they mean something to the reader ("sentences are nearly all 18 to 24 words long", not "CV 0.31").
- Don't give a percentage. Bands and confidence say what the evidence supports; a number implies a calibration this method doesn't have.
- If the user asks for a percentage, explain once why the report uses bands, and give the band.

## Example: a marketing blog post (about 600 words)

> **Likelihood:** Likely AI-written
> **Confidence:** medium, because it's a long piece but a genre where human writers also use templates.
>
> **Pointing to AI**
> - Chatbot leftover at the end: "I hope this helps!"
> - Every section follows the same pattern (claim, three bolded benefits, one-line lesson), and every paragraph is 3 sentences.
> - Stock framing: "In today's fast-paced digital world", "plays a pivotal role", "a testament to the resilience".
> - 19 AI-associated style words in 600 words (pivotal, seamless, leverage, robust, unlock and others), clustered in the introduction and conclusion.
>
> **Pointing to a person**
> - None found: no figures, places, names or experiences specific to the writer's business.
>
> **What limits this check**
> - Template-driven marketing posts were common before AI tools. A human could have written this from a content brief.
>
> **Next step**
> If it's your own site's content, the writer skill can rewrite it around your real figures and experience.

## Example: a student essay, high stakes

> **Likelihood:** Leaning AI
> **Confidence:** low, because the essay is 320 words and you mentioned the student writes in English as a second language.
>
> **Pointing to AI**
> - "Not only... but also" frames in three of five paragraphs.
> - Closing paragraph is generic: "Ultimately, technology will continue to shape our future in profound ways."
>
> **Pointing to a person**
> - A specific memory in paragraph 2: "my uncle's phone repair stall near Lajpat Nagar".
> - Two grammar slips typical of hand-written drafts ("informations", "discuss about").
>
> **What limits this check**
> - Short text. Even, plain sentences are common in second-language writing, and detectors have flagged such writing far more often than native writing.
>
> **Next step**
> Don't treat this as evidence of misconduct on its own. Ask for drafts or the document's version history, compare with the student's in-class writing, or ask them to talk through how they wrote it.

## Example: a short LinkedIn post (90 words)

> **Likelihood:** Can't tell
> **Confidence:** low, because 90 words is too short to judge.
>
> It has a hook line and one-line paragraphs, which is LinkedIn's house style whoever writes it, and one stock phrase ("game-changer"). Nothing here separates a person from a model. A longer sample by the same author would help.

## Self-check mode (called by human-content-writer)

Return only:

```markdown
Remaining AI-leaning signals (strongest first):
1. <signal>: "<quote>" (<where>)
2. ...
Script: <words> words, <n> stock words, <n> stock phrases, sentence-length variation <low|normal|high>
```

Or "No AI-leaning signals above weak level." No band, no confidence.
