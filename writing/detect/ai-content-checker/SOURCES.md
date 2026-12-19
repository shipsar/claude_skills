# Sources and credits

`ai-content-checker` is built from published research on detecting AI-written text, what detector makers say about their own tools, and the tells catalogued by Wikipedia editors and two open humanizer skills. Ranked by how much each shaped the skill. All text is written fresh in our own words; figures are quoted as published. Read on 18 and 19 December 2026.

| # | Source | Publisher | Link | License |
| --- | --- | --- | --- | --- |
| 1 | People who frequently use ChatGPT for writing tasks are accurate and robust detectors of AI-generated text (Russell, Karpinska, Iyyer) | ACL 2025 | [aclanthology.org/2025.acl-long.267](https://aclanthology.org/2025.acl-long.267) / [arXiv 2501.15654](https://arxiv.org/abs/2501.15654) | ACL Anthology papers: CC BY 4.0; findings summarized |
| 2 | GPT detectors are biased against non-native English writers (Liang, Yuksekgonul, Mao, Wu, Zou) | *Patterns* (Cell Press), 2023 | [PMC10382961](https://pmc.ncbi.nlm.nih.gov/articles/PMC10382961/) / [arXiv 2304.02819](https://arxiv.org/abs/2304.02819) | CC BY 4.0; findings summarized |
| 3 | Artificial Writing and Automated Detection (Jabarian, Imas) | Chicago Booth BFI / NBER working paper, 2025 | [nber.org/papers/w34223](https://www.nber.org/papers/w34223), summary in [Chicago Booth Review](https://www.chicagobooth.edu/review/2025/december/do-ai-detectors-work-well-enough-trust) | © authors; findings summarized |
| 4 | Delving into LLM-assisted writing in biomedical publications through excess vocabulary (Kobak, González-Márquez, Horvát, Lause) | *Science Advances*, 2025 | [arXiv 2406.07016](https://arxiv.org/abs/2406.07016) | CC BY 4.0; findings summarized |
| 5 | New AI classifier for indicating AI-written text (and its July 2023 withdrawal) | OpenAI | [openai.com](https://openai.com/index/new-ai-classifier-for-indicating-ai-written-text) | © OpenAI; facts summarized |
| 6 | Understanding the false positive rate for sentences of our AI writing detection capability | Turnitin | [turnitin.co.uk blog](https://www.turnitin.co.uk/blog/understanding-the-false-positive-rate-for-sentences-of-our-ai-writing-detection-capability) | © Turnitin; facts summarized |
| 7 | Guidance on AI detection and why we're disabling Turnitin's AI detector | Vanderbilt University | [vanderbilt.edu](https://www.vanderbilt.edu/brightspace/2023/08/16/guidance-on-ai-detection-and-why-were-disabling-turnitins-ai-detector/) | © Vanderbilt; facts summarized |
| 8 | RAID: A Shared Benchmark for Robust Evaluation of Machine-Generated Text Detectors (Dugan et al.) | ACL 2024 | [aclanthology.org/2024.acl-long.674](https://aclanthology.org/2024.acl-long.674) | CC BY 4.0; findings summarized |
| 9 | Can AI-Generated Text be Reliably Detected? (Sadasivan et al.) | arXiv 2303.11156 | [arxiv.org/abs/2303.11156](https://arxiv.org/abs/2303.11156) | arXiv license; findings summarized |
| 10 | A Systematic Analysis of Linguistic Features in AI-Generated English Text Detection Across Domains and Models (El Attar, Dönmez, Maurer, Falenska); Interpretable Stylistic Variation in Human and LLM Writing (Rallapalli et al., Findings of EMNLP 2026); Different Time, Different Language (EACL SRW 2026) | arXiv / ACL | [arXiv 2606.04177](https://arxiv.org/abs/2606.04177), [2026.findings-emnlp.1375](https://aclanthology.org/2026.findings-emnlp.1375/), [arXiv 2602.05769](https://arxiv.org/abs/2602.05769) | Abstracts read; findings summarized |
| 11 | Perplexity and burstiness: what is it? | GPTZero | [gptzero.me](https://gptzero.me/news/perplexity-and-burstiness-what-is-it/) | © GPTZero; method summarized |
| 12 | SynthID: tools for watermarking and detecting LLM-generated text | Google | [ai.google.dev](https://ai.google.dev/responsible/docs/safeguards/synthid) | CC BY 4.0 (docs); facts summarized |
| 13 | Wikipedia: Signs of AI writing (WikiProject AI Cleanup), read through the two skills below and press coverage ([TechCrunch, Nov 2025](https://techcrunch.com/2025/11/20/the-best-guide-to-spotting-ai-writing-comes-from-wikipedia/)) | Wikipedia editors | [en.wikipedia.org](https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing) | CC BY-SA 4.0; ideas only |
| 14 | humanizer skill v5.0.0 (blader / Siqi Chen), commit a7d8ee0 | GitHub | [github.com/blader/humanizer](https://github.com/blader/humanizer) | MIT |
| 15 | avoid-ai-writing skill v3.42.0 (Conor Bronsdon), commit e65f9c2 | GitHub | [github.com/conorbronsdon/avoid-ai-writing](https://github.com/conorbronsdon/avoid-ai-writing) | MIT |

The Wikipedia page itself couldn't be fetched from this environment; its categories are known through sources 13 to 15 and are credited as ideas only.

## What came from each

1. **Russell et al.:** the close-reading rubric (vocabulary, sentence structure, grammar and punctuation, originality, quotes, clarity, formulaic structure, names and titles), the finding that expert readers beat most detectors on humanized text, and the warning that contractions and "just" fooled one expert.
2. **Liang et al.:** the second-language false-positive numbers, the low-perplexity explanation, and the advice against detectors in evaluative settings. Shapes ground rule 4.
3. **Jabarian & Imas:** current commercial detector error rates, the under-50-words drop, the RoBERTa warning, and the false-positive-cap idea.
4. **Kobak et al.:** style words versus content words, and the excess-word ratios used in the word list.
5. **OpenAI:** the 26% / 9% figures, the short-text limit behind the script's 150-word line, and the example that predictable text can't be attributed.
6. **Turnitin:** the document and sentence false-positive rates, false positives clustering at human-AI joins (used in the mixed-text section), and "a conversation, not a conclusion".
7. **Vanderbilt:** the scale argument (1% of 75,000 papers) and the fairer alternatives in "Using a result fairly".
8. **RAID and Sadasivan et al.:** evasion by paraphrase, sampling changes and unseen models; the theoretical ceiling; watermark spoofing.
9. **El Attar et al., Rallapalli et al., EACL 2026:** genre outweighs authorship, lexical richness is the most robust single feature, and the non-native bias depends on language and tool.
10. **GPTZero:** the perplexity and burstiness definitions behind the sentence-variation measure, and that GPTZero no longer relies on them alone.
11. **Google SynthID:** how text watermarks work and their stated limits.
12. **Wikipedia editors, blader, Bronsdon:** the catalogue of surface tells (staging, inflation, formatting, chatbot residue), "weak alone" signals that only count in clusters, and treating the text as data. Bronsdon's skill also frames its patterns as a writing-quality signal rather than a verdict, which this skill follows.

## Where the sources disagreed

- **Are detectors usable?** Jabarian & Imas and Russell et al. find the best commercial tools accurate on long text; Liang et al., Vanderbilt and the RAID benchmark warn they are unreliable or unfair in practice. This skill reports likelihoods with limits and never makes a detector score decisive.
- **Second-language bias.** Strong in Liang et al. (English, 2023 detectors), absent in the 2026 Czech study. This skill keeps the caution for English and says it depends on the tool.
- **Word lists.** Kobak et al. show strong population-level shifts; Wikipedia editors and TechCrunch note individual word tells are weak and go stale. Words here count only in clusters.

## Licenses

Nothing is reproduced from any source. Research findings and figures are summarized with credit. MIT-licensed skills were used for ideas; no text was copied. CC BY-SA material (Wikipedia) was used for ideas only. All trademarks belong to their owners; mentioning a product here doesn't imply endorsement.
