# Accuracy and limits of AI-writing detection

What published research and the detector makers themselves say, so the report can state honestly how sure it is. Figures are as published; dates are when each was read (18 to 19 December 2026). Detectors change quickly, so recheck before quoting a number in a decision.

## Contents

1. The short version
2. What the studies found
3. What detector makers say about their own tools
4. Why detection is hard in principle
5. Watermarks
6. Using a result fairly

## 1. The short version

- The best commercial detectors are now accurate on long, unedited AI text in tested genres, with low false-positive rates in independent tests (Jabarian & Imas 2025).
- Accuracy falls on short text, edited or paraphrased text, unfamiliar models and genres, and mixed human-AI writing. Paraphrasing and "humanizer" tools defeat many detectors (RAID benchmark 2024; Sadasivan et al.; Russell et al. 2025).
- Some detectors have flagged second-language English writers far more often than native writers (Liang et al. 2023).
- People who use AI writing tools a lot, reading carefully, can be very accurate, and were more robust to humanizing than most detectors in one study (Russell et al. 2025). Ordinary readers are close to chance.
- Even a 1% false-positive rate means many wrongly flagged people at scale. So no result, from this skill or any tool, should be the only basis for a decision about a person.

## 2. What the studies found

| Study | What it tested | Key numbers |
| --- | --- | --- |
| Liang, Yuksekgonul, Mao, Wu, Zou. "GPT detectors are biased against non-native English writers", *Patterns*, 2023 | 7 detectors on 91 human TOEFL essays and 88 US 8th-grade essays | TOEFL essays: 61.3% average false-positive rate; all 7 detectors flagged 19.8%; at least one flagged 97.8%. US essays: near-perfect. Asking ChatGPT to enrich the TOEFL vocabulary cut false positives to 11.6%; asking it to rewrite AI essays in literary language cut detection to near zero. Authors advise against detectors in evaluative or educational settings. |
| Russell, Karpinska, Iyyer. "People who frequently use ChatGPT for writing tasks are accurate and robust detectors of AI-generated text", ACL 2025 | 300 non-fiction articles; human annotators vs automatic detectors; paraphrased and humanized AI text | Majority vote of 5 expert annotators: 99.3% true positives, 0% false positives, 1 error in 300. Non-experts near chance. On o1-Pro "humanized" text the expert majority stayed at 100%; GPTZero fell to 46.7%, Fast-DetectGPT 23.3%, Binoculars 6.7%; Pangram held at 90 to 97%. Limits: American English news and magazine writing; GPT-4o, Claude 3.5 Sonnet and o1-Pro only. |
| Jabarian, Imas. "Artificial Writing and Automated Detection", Chicago Booth / NBER working paper, 2025 | About 2,000 human passages in 6 genres plus AI versions from 4 models; GPTZero, Originality.ai, Pangram, open-source RoBERTa | Commercial tools: false positives under 1%. False negatives: GPTZero about 0 to 2%, Pangram 2 to 4%, Originality.ai 10 to 40% depending on the model. All lost accuracy under 50 words. RoBERTa sometimes near chance, "unsuitable for high-stakes applications". Proposes fixed false-positive caps and regular published audits. |
| Kobak, González-Márquez, Horvát, Lause. "Delving into LLM-assisted writing in biomedical publications through excess vocabulary", *Science Advances*, 2025 | Word frequencies in PubMed abstracts, 2010 to 2024 | At least 13.5% of 2024 abstracts showed LLM processing (lower bound). Excess words were style words: "delves" 28x expected, "underscores" 13.8x, "showcasing" 10.7x. A population-level measure, not a test for one text. |
| Dugan et al. "RAID: A Shared Benchmark for Robust Evaluation of Machine-Generated Text Detectors", ACL 2024 | 6 million+ generations, 11 models, 8 domains, 11 attacks, 12 detectors | Detectors were easily fooled by adversarial attacks, changes in sampling, repetition penalties and unseen models. |
| Sadasivan et al. "Can AI-Generated Text be Reliably Detected?", 2023 to 2025 | Recursive paraphrasing against watermark, zero-shot, neural and retrieval detectors | Paraphrasing cut detection sharply with little quality loss; watermarks can be spoofed to make human text look AI-written; the best possible detector is bounded by how different human and AI text really are. |
| El Attar et al. 2026 (arXiv 2606.04177) and Rallapalli et al., Findings of EMNLP 2026 | Interpretable style features across 30 and 11 models, many genres | Many proposed tells depend on genre and model; lexical richness held up best across both. Genre shapes style more than human-vs-AI does. Prompts to "sound human" didn't remove the stylistic differences. |
| Different Time, Different Language (EACL SRW 2026, arXiv 2602.05769) | Detectors on Czech native and non-native writing | No systematic bias against non-native Czech writers; current detectors didn't rely on perplexity. Bias depends on language and tool. |

## 3. What detector makers say about their own tools

- **OpenAI** released an AI text classifier in January 2023 and withdrew it on 20 July 2023 for its "low rate of accuracy". On its challenge set it caught 26% of AI text and wrongly flagged 9% of human text. It was "very unreliable" under 1,000 characters, worse outside English, and "extremely confident" and wrong on text unlike its training data. Highly predictable text, such as a list of prime numbers, can't be attributed at all.
- **Turnitin** reports a document-level false-positive rate under 1% for documents with 20% or more AI writing, and a sentence-level rate around 4%. About 54% of wrongly flagged sentences sit next to real AI writing. It says scores are a starting point for a conversation with the student, not a conclusion, and that there is no "right" score.
- **Vanderbilt University** turned off Turnitin's AI detector in August 2023. It noted that a 1% false-positive rate on its 75,000 papers a year would mean about 750 students wrongly flagged, that the method wasn't explained, and that detectors were reported to flag non-native writers more.
- **GPTZero** started with "perplexity" (how predictable each word is to a language model) and "burstiness" (how much that varies across a document). It says it moved to a deep-learning model in 2023 and that these statistics are now one of several indicators.

## 4. Why detection is hard in principle

- Models are trained to write like people, and people now write with and like models. The more alike the two distributions are, the lower the ceiling on any detector.
- Low "perplexity" means predictable text. Plain, careful, formal or second-language writing is predictable too.
- Paraphrasing, translation round-trips, humanizer tools and simple prompts ("write casually", "add a typo") move text across the line.
- Every new model has different habits. Word lists and trained detectors both go stale.

## 5. Watermarks

A watermark is a hidden statistical pattern a model provider adds while generating text. Only the provider's own detector can read it.

- **Google SynthID Text** is open source and returns "watermarked", "not watermarked" or "uncertain". Google says confidence drops when text is thoroughly rewritten or translated, the watermark is weaker on factual answers, and it is not designed to stop motivated adversaries.
- A missing watermark proves nothing: the text may come from a model that doesn't watermark, or it may have been rewritten.

## 6. Using a result fairly

When the result could affect a person, the report says:

1. this is a likelihood based on writing style, not proof;
2. the specific limits that apply here (length, genre, second-language writing, possible editing);
3. the fairer next step: ask for drafts, notes or document version history; compare with the person's earlier writing; ask them to talk through how they wrote it; check facts and sources for fabrication;
4. that institutions differ on what AI use is allowed, and the person's disclosure of AI help, if any, matters more than a score.

Never suggest a threshold at which someone should be penalised.
