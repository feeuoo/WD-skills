---
name: wd-writing
description: Write, revise, and polish high-level English scientific manuscripts, outlines, abstracts, titles, Methods, figure legends, and supplementary information; prepare journal cover letters, point-by-point reviewer responses, and resubmission packages. Use for manuscript restructuring, Chinese-to-English scientific drafting, journal adaptation, evidence and citation audits, and Word tracked revisions. Consider Zotero citation insertion and journal-formatted bibliographies in every writing task, preserving native fields and distinguishing verified live citations from static text.
---

# WD writing

Turn verified research evidence into clear scientific arguments and usable submission documents. Work from the user's material, preserve scientific meaning, and expose unresolved author decisions. This skill supports high-level English research writing across journals; journal prestige is not an evidence criterion.

## Start with the intended deliverable

1. Identify the requested mode: outline, draft, structural revision, language polishing, translation, formatting, cover letter, response, or complete submission package. A request for review alone does not authorize changing the manuscript.
2. Read all supplied material relevant to the task before substantive rewriting. For a whole-manuscript task, cover the full main text, SI, figures, tables, references, and decision letter. For a targeted edit, read its context and linked evidence without silently expanding scope.
3. Inventory exact input versions and create separate outputs. Check real file type, tables, captions, text boxes, embedded images, and review markup; text extraction alone may miss substantive content. Record unreadable or absent sources.
4. Identify journal, article type, author instructions, template, requested edit depth, output format, and citation state. Consult the current official instructions when a journal is named; a supplied template governs its intended formatting scope. Surface an unresolved template/instruction conflict.
5. Continue work already authorized, using the agreed edit mode and separate reversible outputs. Ask only for missing decisions that affect the result; ask about clean/tracked delivery only if the difference matters and no prior agreement resolves it. Otherwise state a conservative assumption and continue independent work. With no journal, preserve the current format or label a provisional style; do not claim journal compliance.
6. For substantial tasks, persist a short plan, evidence notes, and author queries outside the deliverables. Use stable claim, figure, reference, and query IDs when they help coordinate a large revision.

Write the scientific artifact in polished English unless requested otherwise. Explain changes in the user's preferred language. Deliver the requested work before optional advice.

## Choose the route

| Task | Read and apply |
|---|---|
| Outline, new draft, article architecture, abstract, figures, Methods | [Manuscript playbook](references/manuscript-playbook.md) |
| Restructure, polish, translate, preserve Word content, tracked revisions | [Revision and polishing](references/revision-and-polishing.md) |
| Cover letter, reviewer response, appeal, resubmission | [Submission correspondence](references/submission-correspondence.md) |
| Whole-package audit, disputed claims, or source-data figure preparation/review | [Evidence and figure review](references/evidence-and-figure-review.md), only the applicable section |
| Every writing task, including citation-free correspondence | [Zotero and references](references/zotero-and-references.md) |
| Before delivery, proportional to scope | [Quality gates](references/quality-gates.md) |
| Source provenance and deliberately rejected legacy advice | [Sources and adaptation](references/sources-and-adaptation.md) |

Use installed `nature-writing`, `nature-polishing`, `nature-citation`, and Zotero tools where they add useful capabilities. These are optional integrations, not required dependencies. This package contains its own core procedures. Resolve conflicting generic advice using the user's constraints, verified evidence, and current target-journal requirements.

## Establish the scientific argument before prose

- State one central question, the evidence-supported answer, and the precise advance over the closest relevant work.
- Build a compact map: question → claim → experiment/data → figure/table → limitation → literature support. Keep observed results, interpretation, hypothesis, and planned work distinct.
- Use an outline and figure sequence to test whether each conclusion has evidence. Prefer a coherent scientific story to the chronological history of experiments.
- Preserve numerical values, units, sample identities, denominators, controls, biological versus technical replicates, statistical tests, uncertainty, and direction of effects. Flag contradictions; never silently repair scientific data.
- Do not elevate association to causation, feasibility to validation, a specific model to broad applicability, or a literature result to the user's completed experiment.
- Reassess novelty when closer prior work appears. Do not rescue a weak claim merely by strengthening adjectives or excluding relevant journals.
- Ask for missing evidence or narrow the claim. Do not invent results, experimental details, citations, author approvals, ethics statements, or completed revisions.

## Draft and revise at the right depth

- Treat formatting-only, copyediting, structural revision, and scientific critique as different scopes. Preserve exact wording when the task is formatting.
- Organize paragraphs around a specific claim and its evidence or implication. Make logical transitions explicit; remove redundancy and vague evaluative language.
- Prefer concrete subjects and verbs, accurate terminology, and economical sentences. Vary length naturally. Use active/passive voice and first person according to clarity, discipline, and journal practice.
- Let the journal and article type determine title, abstract, section structure, length, and reference limits. Do not impose a universal Nature format, fixed sentence length, or blanket ban on “we”.
- Preserve all substantive SI detail unless removal is authorized. Maintain main/SI figure and table callouts, panel labels, legends, author information, and abbreviations as linked parts of the package.
- For requested tracked revisions, produce genuine revision markup and verify the final visible text in a copy. Colored text or a comparison table alone is not Track Changes.

## Mandatory citation decision

For **each** output, record `required`, `preserve existing`, or `not applicable` and explain only exceptions that matter. Do not force literature into an uncited cover letter.

1. Verify each source's identity **and** its support for the associated claim. Prefer the original relevant evidence; label abstract-only or unavailable full text. Never invent a uniquely unmatched reference.
2. Establish the intended Zotero library/collection and item identities before any authorized library operation. Keep Zotero item keys separate from exported citation keys. Inspect available tools before assuming Word insertion is supported.
3. For Word, preserve existing native Zotero fields and use a supported native integration for insertion, bibliography generation, style selection, and Refresh. Keep the editable master linked.
4. For TeX/Markdown, use verified exported keys and the intended bibliography processor/style, then compile/render and inspect the result.
5. Cross-check in-text citations and bibliography in both directions; verify order, duplicates, metadata, style, and main/SI/response rules.
6. Report scientific support separately from document status: `D0` planned, `D1` identities/keys mapped, `D2` rendered and checked with static or unrefreshed-field status explicit, `D3` native operations and saved/reopened checks verified, or `N/A`. A structural audit alone does not establish D2. TeX/Markdown compilation is reported separately, not called Word D3.

RIS/BibTeX import, visible reference numbers, XML field strings, and a bibliography alone do not prove native Zotero insertion or Refresh. If integration is unavailable, complete the writing with a labeled review copy, a citation map, and explicit remaining native steps.

An optional read-only structure check is available:

```text
python <skill-directory>/scripts/audit_docx_citations.py manuscript.docx --output citation-audit.json
```

It does not establish source support, journal compliance, or native Refresh. Use a Python interpreter available on the host; never install unrelated tools merely to run an optional check.

## Deliver and stop at the agreed scope

Deliver the requested artifact, a concise location-specific change/query record for substantial revisions, and citation status. Include separate main/SI/correspondence files when requested; use unambiguous versioned names.

Report input and output paths, changed and untouched files, actual checks, and unresolved author decisions. Distinguish an author-review package from a verified submission-ready package. Do not claim software actions or journal checks that were not performed. Recheck affected content after repairs; stop once the agreed quality gates pass rather than continuing cosmetic rewrites.
