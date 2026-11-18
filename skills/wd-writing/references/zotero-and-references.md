# Zotero and references

Use this workflow for manuscripts, SI, cover letters, responses, appeals, and editorial correspondence. Citation integrity and scientific support are separate acceptance criteria.

## 1. Decide what each document needs

- Record `required`, `preserve existing`, or `not applicable` for citations in every output.
- Do not add literature or a reference list to an otherwise uncited cover letter merely to satisfy this gate. A response can also be citation-free when its answers require no external literature.
- When a response makes a literature-based claim, verify and cite its source. Keep response citations distinct from manuscript page/line references and manuscript reference numbers.
- Record the journal, article type, document format, available template, reference limits, and known citation instructions. Follow current author instructions and the user's explicit constraints.
- If the journal is unknown, preserve the existing style or use a clearly labeled provisional style. Do not claim final journal compliance.
- Check whether main text, Methods, figure legends, tables, and SI share numbering or require separate lists. Do not assume a continuous sequence.
- Identify existing native citation fields, ordinary text citations, bibliography, and citation-related comments before editing. Save a separate working copy.

## 2. Discover capabilities and identify records

- Discover available Zotero plugins, connectors, local helpers, or supported document integrations. Inspect their actual capabilities; do not assume a tool named `cite` inserts native Word fields.
- A connected document tool may not support Zotero operations. Inspect the intended document session and available operations before using it; do not open unrelated user documents.
- If a required connection needs user authentication, explain that specific missing connection. Continue independent writing and evidence work while it is unavailable.
- Do not hardcode a machine-specific plugin path, library ID, collection, or application version into reusable instructions.
- Start with read-only discovery and identity checks. Writing a manuscript does not automatically authorize importing, moving, merging, deleting, or broadly correcting library records.
- When the user has already authorized an exact library operation and destination, carry it out without repeating the permission question. Ask only for a genuinely missing destination or decision that changes the operation.
- Record the personal/group library identity, collection identity when relevant, item key, and item URI. A collection is organizational membership; an item key alone does not identify its library.
- Keep the Zotero item key separate from the exported BibTeX/BibLaTeX citation key. Read the actual export; never guess a citation key from an author name or substitute an item key.

Zotero exposes library-scoped item identifiers through its API; the local API reads the local database. Read support does not imply a writable endpoint or Word integration. [Zotero API documentation](https://www.zotero.org/support/dev/web_api/v3/basics)

## 3. Audit identity, metadata, and scientific support

Maintain a citation map with these fields, scaled to the task:

| Field | Required information |
|---|---|
| Claim | Stable claim ID, exact wording, scope/model, document and location |
| Identity | Title, authors, year/version, DOI or other persistent identifier |
| Zotero mapping | Library, collection if relevant, item key/URI; exported citation key if used |
| Evidence | Full text examined or unavailable; supporting page/section/figure; support judgment |
| Document action | Preserve, insert, relocate, remove, or query; style and insertion location |
| Status | Metadata issue, author question, document verification state |

- Verify identity and metadata separately from scientific support. A matching DOI or a successfully formatted citation does not prove that the source supports a sentence.
- Check authors and order, title, year/version, journal, volume, issue where required, pages or article number, DOI, item type, and journal abbreviation.
- Handle preprints, datasets, software, books, and chapters with appropriate fields. Do not turn every source into a journal article. [Zotero item types and fields](https://www.zotero.org/support/kb/item_types_and_fields)
- Classify support as direct, partial, background, contradictory/limiting, or unverified. Note the experimental system, endpoint, comparison, and limitations relevant to the claim.
- Do not present a review as the original experimental source. Do not infer exact quantitative evidence from metadata, an abstract, or a partly matched figure.
- When identity is not unique, preserve an explicit author query and list candidates. Never invent a replacement reference.
- Check DOI-normalized duplicates and corroborate title/author/year. A preprint, version of record, correction, and retraction notice must not be silently collapsed.
- Zotero duplicate detection is a candidate aid within a library. When merging is authorized, use its merge mechanism rather than deleting an apparent duplicate; verify retained metadata and associations. [Zotero duplicate detection](https://www.zotero.org/support/duplicate_detection)
- For import or library correction, verify the authorized destination and intended records first. After a timeout, read back the destination before retrying; the original operation may have succeeded.
- After an authorized import, check actual item identities, destination membership, duplicates, and attachment status if attachments were in scope. Distinguish a bibliographic record from an available full text.

## 4. Word: preserve and verify native Zotero integration

Use native Add/Edit Citation and Add/Edit Bibliography for linked citations and the generated reference list. Select the style in Document Preferences, then use Refresh after relevant edits. Direct edits to generated bibliography text can be overwritten. Unlink removes automatic updating and is irreversible. [Official Word plugin instructions](https://www.zotero.org/support/word_processor_plugin_usage)

Apply this acceptance sequence to the named working copy:

1. Inspect existing citations and preserve native fields and their metadata during prose edits.
2. Insert or edit verified records through an actually supported native integration; set locators and affixes through citation controls where available.
3. Select the intended document style and language; check journal abbreviations and main/SI rules against the target instructions.
4. Refresh through Zotero, then cross-check in-text citations, repeated references, numbering, and the bibliography.
5. Save and reopen; confirm representative citations remain editable through Zotero and point to the intended records. Report inaccessible or orphaned links explicitly.
6. Inspect the rendered document for placement, superscripts/brackets, punctuation, line breaks, and reference-list layout.

- Do not unlink the editable master. Unlink only in a separately named final copy when explicitly required by the user or submission instructions; retain and verify the linked master.
- Do not replace whole paragraphs containing citation fields merely to change ordinary text. Preserve their structure, citation payloads, and adjacent content.
- Do not fabricate `ADDIN ZOTERO_ITEM` strings and claim successful Zotero insertion. Field-like XML, visible numbering, ordinary Word field updates, and native Zotero Refresh are different checks.
- WPS displaying a reference correctly does not establish that the Word Zotero plugin can refresh it.
- If available, run the read-only [DOCX citation structure audit](../scripts/audit_docx_citations.py) before and after edits. This can inspect stored structures; it cannot test native Refresh, library linkage, citation support, or journal compliance.
- Do not claim native validation from a script's success alone. If the native action was not executed, report `existing fields preserved; native Refresh not tested` where accurate.

## 5. TeX and Markdown

For TeX, use the actual exported `.bib` keys and the journal's required BibTeX/BibLaTeX workflow. Check key collisions and stale records, compile using the intended backend, inspect missing-citation warnings, and review the rendered bibliography. Preserve the source-to-Zotero map.

For Markdown, use `[@exported_key]`, verified bibliography data, and an explicitly selected CSL style. Run citation processing, check unresolved keys and rendered references, and inspect the output. Pandoc `--citeproc` formats supplied bibliography data; a missing style can invoke its default. [Pandoc citation rendering](https://pandoc.org/MANUAL.html#citation-rendering)

- Treat a DOCX produced by ordinary citeproc rendering as formatted static output unless a separate native Zotero integration was executed and verified.
- Inspect helper behavior before running it. Some helpers support only TeX/Markdown insertion and export; their names do not establish Word functionality.
- Operate on versioned or staged copies. Verify the exact insertion marker and occurrence count before mutation; do not accidentally append a citation at the end of a manuscript.
- Check `.bib` key collisions against identifiers/content, not key presence alone. A helper that skips an existing key may leave stale metadata or silently select the wrong record.
- Check whether a helper updates the bibliography before validating the text marker. Verify both files after success or partial failure; do not assume the operation is atomic.

## 6. Style and bibliography checks

- Record the CSL title/ID or file, locale, and any deliberate deviation. A journal-specific style may inherit a shared parent. Verify the actual rendered result against current instructions. [Zotero citation styles](https://www.zotero.org/support/styles)
- Use the selected processor/style for name handling, punctuation, sorting, citation collapse, and bibliography layout instead of manually approximating a whole list. [CSL specification](https://docs.citationstyles.org/en/stable/specification.html)
- Cross-check citations against the bibliography in both directions; report uncited entries only when not intentionally required, and identify citations lacking entries.
- Check citation order after moving prose, duplicate bibliography entries, merged citation groups, numbering gaps, author-date disambiguation, and SI/response numbering separately.
- Inspect metadata and style when a reference looks wrong; do not repair only its rendered appearance while leaving a contradictory source record.
- RIS/BibTeX import is record transfer, not native Word insertion. Quick Copy or RTF/HTML bibliography output supplies formatted text; do not label it dynamically linked. [Zotero bibliography methods](https://www.zotero.org/support/creating_bibliographies)

## 7. Honest fallback and delivery status

When native Word integration is unavailable, complete the authorized writing and evidence work. Deliver an explicitly labeled static review copy with accurate formatted citations where possible, a citation insertion map, and suitable exchange data when useful. Preserve existing fields when feasible and state the untested part.

Use visible draft markers for unresolved needs, such as `[CITATION REQUIRED: claim C014; source identity pending]`. Keep unresolved author questions in the review package. Do not claim submission readiness while required references or required native insertion remain unresolved.

Report scientific verification and document functionality on separate axes:

| Document status | Minimum evidence and permitted claim |
|---|---|
| N/A | Artifact-specific decision shows no citations needed; no invented bibliography |
| D0 — planned | Citation needs/gaps identified; insertion not claimed |
| D1 — mapped | Identities and keys mapped; exchange data prepared if needed; document insertion not verified |
| D2 — rendered | Citations and bibliography rendered, cross-checked, and visually reviewed; static output or preserved-but-unrefreshed fields explicitly identified |
| D3 — native verified | Native Zotero insertion/Refresh succeeded in the named application/file; saved/reopened; editability, intended links, bibliography, and rendered output checked |

Evidence status remains per claim/source: identity, metadata, full-text availability, and support judgment. D3 does not prove scientific support. A well-supported reference may still be in a D1/D2 document.

In the handoff, name the file and style, actual native actions performed, unresolved identities or claims, missing full texts, and any remaining manual step. Report verified counts where available; distinguish zero from not checked. Never promote intended actions or assumed connectivity to completed checks.
