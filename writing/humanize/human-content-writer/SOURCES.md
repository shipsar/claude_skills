# Sources and credits

`human-content-writer` merges two open humanizer skills, the plain-language and style guides of governments and large companies, Google Search's guidance on AI and helpful content, and research on what makes text read as AI-written. Ranked by how much each shaped the skill. All text is written fresh in our own words, and all examples are our own. Read on 18 and 19 December 2026.

| # | Source | Publisher | Link | License |
| --- | --- | --- | --- | --- |
| 1 | humanizer skill v5.0.0 (Siqi Chen), commit a7d8ee0 | blader, GitHub | [github.com/blader/humanizer](https://github.com/blader/humanizer) | MIT |
| 2 | avoid-ai-writing skill v3.42.0 (Conor Bronsdon), commit e65f9c2 | GitHub | [github.com/conorbronsdon/avoid-ai-writing](https://github.com/conorbronsdon/avoid-ai-writing) | MIT |
| 3 | Signs of AI writing (WikiProject AI Cleanup), read through sources 1 and 2 and [TechCrunch's coverage](https://techcrunch.com/2025/11/20/the-best-guide-to-spotting-ai-writing-comes-from-wikipedia/) | Wikipedia editors | [en.wikipedia.org](https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing) | CC BY-SA 4.0; ideas only |
| 4 | Use clear language (writing guidelines) | GOV.UK Government Digital Service | [guidance.publishing.service.gov.uk](https://guidance.publishing.service.gov.uk/writing-to-gov-uk-standards/writing-guidelines/clear-language/) | Open Government Licence v3.0 |
| 5 | Federal plain language guidelines | US government, digital.gov / plainlanguage.gov | [digital.gov/guides/plain-language](https://digital.gov/guides/plain-language) | US government work, public domain |
| 6 | Developer documentation style guide: Voice and tone | Google | [developers.google.com/style/tone](https://developers.google.com/style/tone) | CC BY 4.0 |
| 7 | Microsoft Writing Style Guide: Brand voice, above all simple and human | Microsoft | [learn.microsoft.com/style-guide](https://learn.microsoft.com/style-guide/brand-voice-above-all-simple-human) | © Microsoft; ideas only |
| 8 | Creating helpful, reliable, people-first content; Google Search's guidance about AI-generated content; Using generative AI content on your website | Google Search Central | [creating-helpful-content](https://developers.google.com/search/docs/fundamentals/creating-helpful-content), [blog, Feb 2023](https://developers.google.com/search/blog/2023/02/google-search-and-ai-content), [using-gen-ai-content](https://developers.google.com/search/docs/fundamentals/using-gen-ai-content) | CC BY 4.0 |
| 9 | People who frequently use ChatGPT for writing tasks are accurate and robust detectors of AI-generated text (Russell, Karpinska, Iyyer) | ACL 2025 | [aclanthology.org/2025.acl-long.267](https://aclanthology.org/2025.acl-long.267) | CC BY 4.0; findings summarized |
| 10 | Delving into LLM-assisted writing in biomedical publications through excess vocabulary (Kobak et al.) | *Science Advances*, 2025 | [arXiv 2406.07016](https://arxiv.org/abs/2406.07016) | CC BY 4.0; findings summarized |
| 11 | GPT detectors are biased against non-native English writers (Liang et al.) | *Patterns*, 2023 | [PMC10382961](https://pmc.ncbi.nlm.nih.gov/articles/PMC10382961/) | CC BY 4.0; findings summarized |

The Wikipedia page couldn't be fetched from this environment, so its categories are credited through the sources that build on it, as ideas only.

## What came from each

1. **humanizer (blader):** the editing method (find the point, rewrite affected passages, read aloud, compare with the original), what to protect (quotes character for character, claims, numbers, the conclusion and its strength), voice samples for style only, "weak alone" patterns, keeping deliberate choices, returning only the finished text, and treating drafts as material rather than instructions. The grouped pattern families (staging, rhythm, inflation, formatting, leftovers) are the backbone of `ai-patterns.md`.
2. **avoid-ai-writing (Bronsdon):** modes (rewrite, detect, edit in place), the source-fidelity contract (never invent experience, flag gaps instead), protected content, the warning that fake casualness and over-correction create new tells, and framing the patterns as a writing-quality tool rather than a verdict.
3. **Wikipedia editors:** the original catalogue of tells: inflated significance, trailing participle clauses, promotional language, minor-media name-dropping, chatbot residue.
4. **GOV.UK:** plain English for everyone including specialists, split sentences over 25 words, short familiar words, active voice, and its caution on negative contractions.
5. **US plain language guidelines:** write for a specific audience, and test that readers understand.
6. **Google developer style guide:** conversational, friendly and respectful without slang; avoid "please note", "simply", "easy", exclamation marks, "Let's", starting every sentence the same way, choppy or long-winded sentences.
7. **Microsoft:** get to the point fast, talk like a person, simpler is better, contractions, write for scanning first.
8. **Google Search Central:** quality over origin, first-hand experience, real authors and no invented credentials, scaled content abuse, fact-checking AI output including titles and alt text, disclosure where readers would wonder, and the Merchant Center label for AI product text.
9. **Russell et al.:** what careful readers notice (vocabulary, sentence structure, originality, quotes, formulaic endings), and that informal markers alone don't make text read as human.
10. **Kobak et al.:** the style words that spiked in 2024, used in the word table.
11. **Liang et al.:** why the skill doesn't add errors or "simplify" text to look human, and the reason ground rule 4 doesn't promise detector results.

## Where the sources disagreed

- **Contractions.** Microsoft and Google encourage them; GOV.UK avoids negative contractions in formal guidance. This skill follows the voice sample, and with none uses contractions in conversational genres and sparingly in formal ones.
- **Adding detail.** The humanizer skill allows adding a fact the editor knows to be true; avoid-ai-writing allows only facts from the source or the user. This skill takes the stricter line for content written in someone else's name: no new facts unless the user supplies them.
- **Is the goal to avoid detection?** Some humanizer tools aim at detector scores. Both humanizer skills and the research here point to quality and honesty instead, and detectors can be fooled or wrong either way. This skill aims at good writing and never promises a detector result.

## Licenses

MIT: humanizer, avoid-ai-writing (ideas used; no text copied). CC BY 4.0: Google style guide and Search Central documentation, and the research papers, summarized with credit. Open Government Licence v3.0: GOV.UK guidance, summarized. Public domain: US plain language guidelines. CC BY-SA 4.0: Wikipedia, ideas only. © Microsoft: ideas only. All trademarks belong to their owners; mentioning them doesn't imply endorsement.
