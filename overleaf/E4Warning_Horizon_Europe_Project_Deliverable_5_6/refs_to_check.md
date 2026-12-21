# References cited in main.tex that cannot be verified — TO CHECK

Checked 2026-12-17 against `/srv/aiwork/reference/zotero`.
`main.tex` uses 79 distinct cite keys; `biblio.bib` holds 86 entries.
**70 of the 79 cited works have a PDF in the library and can be checked.**
The nine below cannot, and are flagged here.

I could not write the flags into `biblio.bib` itself — the file belongs to
`ascharf` and is read-only for this account. Section 3 gives the exact comment
lines to paste, or `chmod` the file and I will insert them.

---

## 1. Cited publications with no PDF in the library (4)

These support substantive statements in the text and have not been read.
Either add the PDF, or soften/remove the claim that rests on them.

| key | work | DOI |
|---|---|---|
| `guisanHabitatSuitabilityDistribution2017` | Guisan, Thuiller & Zimmermann 2017, *Habitat Suitability and Distribution Models* (book) | `10.1017/9781139028271` |
| `levineSupersuppressionReservoirCompetency2016` | Levine et al. 2016, Supersuppression: reservoir competency and timing of mosquito host shifts | `10.4269/ajtmh.15-0809` |
| `vaidyanathanGeographicVariationVector2007` | Vaidyanathan et al. 2007, Geographic variation in vector competence for WNV in *Culex pipiens* complex | `10.1089/vbz.2006.0589` |
| `tiawsirisupVectorCompetenceAedes2008` | Tiawsirisup et al. 2008, Vector competence of *Aedes vexans* for WNV | `10.1603/0022-2585(2008)45[452:VCOAVD]2.0.CO;2` |

The Guisan book is a textbook and a page reference would be enough; the other
three are the WNV vector-competence citations in the competence section, written
by the partners, so the check belongs with whoever wrote that text.

## 2. Cited web and grey sources with no retrievable copy (5)

Expected to have no PDF, but each still needs a URL and an access date before
submission, and one has an inconsistency.

| key | source | what to check |
|---|---|---|
| `e4warning_ga` | European Commission 2022, Grant Agreement 101086640 | confirm the reference form; add access date |
| `e4warning2023` | E4Warning project website | confirm URL; add access date |
| `e4warning2025wetland` | climate-health.eu post, wetlands across Europe | confirm URL; add access date |
| `ecdc2024` | given as ECDC, *EU topic – mosquito-borne diseases* | **author is ECDC but the URL points to `e4warning.eu/eu-topic/`** — resolve which one is meant |
| `eywa2024` | EYWA early-warning system | confirm URL; add access date |

## 3. Comment lines to paste into `biblio.bib`

One `%` line directly above each entry. BibTeX ignores them, so nothing in the
compiled PDF changes.

```
% TO CHECK - cited in main.tex, no PDF in the Zotero library (book). Verify the page/chapter the claim rests on.
@book{guisanHabitatSuitabilityDistribution2017,

% TO CHECK - cited in main.tex, no PDF in the Zotero library. The statement it supports has not been checked against the paper.
@article{levineSupersuppressionReservoirCompetency2016,

% TO CHECK - cited in main.tex, no PDF in the Zotero library. The statement it supports has not been checked against the paper.
@article{vaidyanathanGeographicVariationVector2007,

% TO CHECK - cited in main.tex, no PDF in the Zotero library. The statement it supports has not been checked against the paper.
@article{tiawsirisupVectorCompetenceAedes2008,

% TO CHECK - cited in main.tex, grey source, not in the Zotero library. Confirm the grant-agreement reference and add an access date.
@misc{e4warning_ga,

% TO CHECK - cited in main.tex, web source, no retrievable copy. Confirm URL and add an access date.
@misc{e4warning2023,

% TO CHECK - cited in main.tex, web source (climate-health.eu post), no PDF. Confirm URL and add an access date.
@misc{e4warning2025wetland,

% TO CHECK - cited in main.tex, web source. Author given as ECDC but the URL points to e4warning.eu/eu-topic/ - resolve this mismatch and add an access date.
@misc{ecdc2024,

% TO CHECK - cited in main.tex, web source, no retrievable copy. Confirm URL and add an access date.
@misc{eywa2024,
```

## 4. Not flagged, for the record

- **Felsenstein 1985** and **Meyer et al. 2014** have no DOI (JSTOR), but both are
  in the library with a PDF and are checkable. They are also not cited in the
  current `main.tex`.
- Seven further entries sit in `biblio.bib` uncited: Araújo & New 2007, Felsenstein
  1985, Jetz et al. 2012, McTavish et al. 2025, Meyer et al. 2014, Pepin et al. 2021,
  Saucedo et al. 2022. All have PDFs; they are unused, not unverifiable.
- The DOIs `10.4269/ajtmh.2009.80.268` (Hamer et al. 2009) and `10.1098/rstb.2013.0561`
  (Paz 2015) are **not** in `biblio.bib` — they come from my own request list and
  are still without PDFs. `dois_still_missing.md` section 3 listed them as bib
  entries; that was wrong, and this file supersedes it.
