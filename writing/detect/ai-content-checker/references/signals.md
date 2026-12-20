# Signals catalogue

Each signal has a strength. **Strong** signals can carry a judgment with a few others. **Medium** signals count in groups. **Weak** signals count only in clusters, because many careful human writers have the same habit. Read every signal in context: the same habit can be deliberate.

## Contents

1. AI-leaning signals: leftovers
2. AI-leaning signals: content and originality
3. AI-leaning signals: structure
4. AI-leaning signals: sentences
5. AI-leaning signals: words
6. AI-leaning signals: formatting
7. Human-leaning signals
8. Signals that mislead
9. Mixed and AI-edited text
10. Genre notes

## 1. AI-leaning signals: leftovers

| Signal | Strength | Example |
| --- | --- | --- |
| Assistant wrapper left in standalone text | Strong | "Great question! Here's a breakdown...", "I hope this helps!", "Let me know if you'd like me to expand any section." |
| Knowledge-cutoff note | Strong | "As of my last update in 2024..." |
| Placeholders never filled | Strong | "[Company Name]", "[insert statistic]", "Your Name" at the end of a letter |
| Markdown where the medium has none | Medium | `**bold**` asterisks and `##` in a pasted email or form field |
| Instruction to the reader that only a prompt would explain | Medium | "Here is a 500-word blog post in a friendly tone:" |

## 2. AI-leaning signals: content and originality

| Signal | Strength | What to look for |
| --- | --- | --- |
| No first-hand detail | Medium | Nothing the writer did, saw, measured or paid. Claims anyone could make about the topic. |
| Optimistically vague ending | Medium | A closing paragraph that sums up and points at "the future", "new heights", "endless possibilities". |
| Inflated significance | Medium | Ordinary things called pivotal, transformative, a testament, a milestone, a beacon. |
| Borrowed authority without a source | Medium | "Experts agree", "studies show", "many believe", with no study or expert named. |
| Invented-sounding people and quotes | Strong when several | Generic full names ("Sarah Thompson", "Dr. Emily Carter"), quotes that sound written, not spoken, every source agreeing. |
| Hedged knowledge gaps that guess at motive | Medium | "Little is known about her early life, suggesting she values privacy." |
| Balanced on everything | Weak | Every point followed by "however", every opinion softened, no stance a reader could disagree with. |

## 3. AI-leaning signals: structure

| Signal | Strength | What to look for |
| --- | --- | --- |
| One template for every section | Medium-strong | Each section: claim, example, lesson. Each paragraph about the same length. |
| Heading repeated in the first sentence | Medium | "## Pricing" then "Pricing is a crucial factor." |
| Stock section set | Medium | Introduction, Benefits, Challenges, Future outlook, Conclusion, on any topic. |
| Audience-sweep opener | Medium | "Whether you're a seasoned pro or just starting out..." |
| Scene-setting opener | Medium | "In today's fast-paced digital world..." |
| Run-up before the point | Weak-medium | "Here's the thing:", "Let's dive in.", "The part nobody talks about?" |
| One-line moral after a story | Weak-medium | "That's the power of community." after an anecdote. |

## 4. AI-leaning signals: sentences

| Signal | Strength | What to look for |
| --- | --- | --- |
| "Not X, but Y" against no one | Medium | "It's not just a tool. It's a movement." Repeated through the piece. |
| Trailing "-ing" significance clause | Medium | ", highlighting its importance", ", underscoring the need for", ", reflecting a broader trend". |
| Groups of three by habit | Weak-medium | "fast, simple, and secure" where only one quality is backed. |
| Even sentence length | Weak-medium | Most sentences 15 to 25 words, few short ones, few long ones. The script's coefficient of variation under about 0.35. |
| Repeated openings | Weak | Three or more sentences starting with the same two words. |
| Stacked hedges | Weak | "could potentially", "may arguably", "it can be said that". |
| "Serves as", "stands as", "boasts" for is/has | Weak-medium | "The museum serves as a hub and boasts three galleries." |

## 5. AI-leaning signals: words

Large corpus studies found sharp rises in **style words**, not topic words, after 2023. Kobak et al. (2025) measured them in PubMed abstracts: "delves" ran 28 times its expected rate in 2024, "underscores" 13.8 times, "showcasing" 10.7 times. Expert readers in Russell et al. (2025) named "testament", "crucial", "vibrant", "significantly", "delve", "showcase" and "demonstrating".

Count them per 1,000 words, and look for clusters:

- **Verbs:** delve, underscore, showcase, foster, leverage, harness, navigate (figurative), embark, elevate, empower, unlock, streamline, enhance, bolster, resonate.
- **Adjectives:** pivotal, crucial, intricate, vibrant, seamless, robust, comprehensive, meticulous, multifaceted, holistic, paramount, transformative, groundbreaking, nuanced, invaluable, enduring.
- **Nouns and phrases:** tapestry, testament, realm, landscape (figurative), beacon, cornerstone, journey (for anything), "plays a pivotal role", "in the realm of", "a rich tapestry of".
- **Connectors:** additionally, moreover, furthermore, notably, importantly, ultimately, overall, "it's worth noting", "it's important to note".

The list ages. Models change their favourite words, and people pick up the words they read. Treat a word list as a pointer to look closer, never as proof.

## 6. AI-leaning signals: formatting

| Signal | Strength | What to look for |
| --- | --- | --- |
| Bold label, colon, sentence on every bullet | Medium | "- **Speed:** The app is fast." |
| Title Case headings on a site that uses sentence case | Weak | "Unlocking The Power Of..." |
| Emoji on every heading or bullet | Weak-medium | "## 🚀 Getting Started" |
| Bold sprinkled on many phrases | Weak | Every key noun in bold. |
| Dashes as the universal joint | Weak | Several em dashes per paragraph, joining clauses that a comma or period would. |
| Curly quotes in a medium that would type straight ones | Weak | Curly quotes in a plain-text form or code comment. |

## 7. Human-leaning signals

| Signal | Strength | Notes |
| --- | --- | --- |
| Specific details that fit together | Strong | Prices, dates, places, quantities, names that are consistent and checkable. Check a few: models also invent specific-looking details. |
| First-hand experience with consequences | Strong | What happened, what it cost, what the writer would do differently. |
| A stance with something at stake | Medium | An opinion a reader could argue with, held for a stated reason. |
| Irregular rhythm | Medium | A two-word sentence next to a long one; paragraphs of very different sizes. |
| Asides, self-corrections, jokes that need context | Medium | "Well, three, if you count the one that caught fire." |
| Community-specific words | Medium | Local slang, trade jargon used naturally, in-jokes. |
| Slips in informal writing | Weak-medium | Typos, a repeated word, a missing apostrophe. Absent in edited writing; can be added by humanizer tools. |
| Contractions, "just", "actually", "honestly" | Weak | Humanizer tools add these on purpose. |

## 8. Signals that mislead

- **Second-language writing.** More limited vocabulary and simpler, more even sentences give lower "perplexity", which older detectors read as AI. In Liang et al. (2023), seven detectors flagged 61% of human TOEFL essays on average. Don't lower the band for even rhythm or plain vocabulary when the writer may be writing in a second language. (A 2026 study of Czech found no such bias in current detectors, so the effect depends on the language and the tool; for English, keep the caution.)
- **Formal and technical genres.** Abstracts, legal text, manuals, policies and templates are even and impersonal by design.
- **Very short text.** Under about 80 words there is too little to measure, and under 150 the rates and variation measures are noise. OpenAI's own retired classifier was "very unreliable" under 1,000 characters.
- **Predictable content.** A list of steps, a recipe, a definition: people and models produce the same text.
- **Writers who read a lot of AI text** pick up its words. "Delve" alone means nothing.
- **Grammar tools.** Grammarly-style rewrites and "improve my writing" features add AI-like polish to human drafts.

## 9. Mixed and AI-edited text

Most real cases are mixtures: a person's notes expanded by a model, a model draft edited by a person, or a human draft "polished" by a tool. Signs:

- one section reads very differently from the rest (detail and voice in the middle, stock framing at the start and end);
- personal facts wrapped in stock connectors and bolded bullet lists;
- the introduction and conclusion are generic while the body is specific.

Report this as "Possibly mixed or AI-edited" and say which parts read which way. Turnitin's own research found its wrongly flagged sentences cluster next to real AI text, at the joins, so be most careful at the boundaries.

## 10. Genre notes

- **Blog and SEO articles:** stock section sets, audience-sweep openers and keyword-stuffed headings were common before AI too. Weigh originality and first-hand detail most.
- **Cover letters and personal statements:** templates are common; look for specifics about the role and the person's own history.
- **Product reviews:** human reviews name the use, the problem, the time owned; AI reviews praise features in balanced lists.
- **Academic abstracts:** compare with the field's norms; formal style is expected. The excess-word lists come from this genre.
- **Social posts:** one-line paragraphs and hooks are platform style, not AI by themselves.
- **Email:** chatbot wrappers and Markdown asterisks are the clearest tells.
