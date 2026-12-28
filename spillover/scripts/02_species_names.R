###############################################################################
### 02_species_names.R - ONE TABLE OF SPECIES NAMES, ACROSS THE FOUR SOURCES
###
### Anne K Scharf
###
###   The four deliveries do not agree on what a bird is called, and they do not
###   disagree in the same way. The kernel folders mostly follow an older
###   checklist; the WNV table and the eBird layers follow eBird 2024; the
###   suitability maps are mixed - they file the gulls under the NEW names
###   (Ichthyaetus_audouinii, Chroicocephalus_ridibundus) and the little bittern
###   and the lesser spotted eagle under the OLD ones (Ixobrychus_minutus,
###   Aquila_pomarina). So "which spelling does THIS source use" has to be asked
###   per species and per source, and a script that asks it ad hoc gets it wrong
###   quietly: a species that exists in all four is dropped because one of them
###   spells it differently, and nothing says so.
###
###   This script asks it once. One row per species, keyed by the eBird 2024
###   accepted name (`species_ebird_2024`) and its stable species code, one
###   column per source,
###   holding the name AS THAT SOURCE SPELLS IT (empty if the source does not
###   have the species). Columns are ordered by how many species the source
###   carries, largest first:
###
###     viremia (1597) > abundance (1023) > hsm (489) > kernels (191)
###
###   Written 2026-12-26, after an external review found Clanga pomarina
###   (kernels, WNV table) and Aquila_pomarina (maps) going unmatched - a
###   species lost to a spelling, which is exactly what question 6.1 is
###   about. The hand-made 8-entry synonym list in 03_epi_parameters.R was built
###   kernels -> WNV table and was then applied to all four sources; it was
###   never checked against the maps or the eBird layers.
###
###   THE BACKBONE IS THE eBird 2024 TAXONOMY, not a list of ours.
###   spillover/data/abundance/eBird_taxonomy_v2024.xlsx carries 11 145 species
###   plus the subspecies, groups and forms, each with a SPECIES_CODE and, for
###   the non-species rows, REPORT_AS - the species the form belongs to. It
###   already covers almost everything: 1594 of 1597 viremia names, 1022 of 1023
###   abundance names, 460 of 489 map names and 180 of 191 kernel names match it
###   exactly. The species CODE, not the name, is this table's key, so a future
###   rename does not break the join.
###
###   HOW A NAME THAT IS NOT IN THE TAXONOMY IS RESOLVED. Six rules, in order,
###   and every row records WHICH one placed it (`<source>_rule`):
###
###     exact        the name is an accepted eBird 2024 species.
###     subspecies   the taxonomy has it as a subspecies or form of another
###                  species, and REPORT_AS says which. This is the authority
###                  for lumps: Acanthis hornemanni is now
###                  "Acanthis flammea hornemanni" -> Acanthis flammea; Anas
###                  carolinensis is "Anas crecca carolinensis" -> Anas crecca;
###                  Muscicapa tyrrhenica is a form of Muscicapa striata.
###     spelling     same genus, epithet within two characters: Microcarbo
###                  pygmeus -> pygmaeus, Phylloscopus sibillatrix -> sibilatrix,
###                  Gyps rueppellii -> rueppelli.
###     genus_move   a genus rename LEARNED from the species this script has
###                  already placed, then applied to the rest. Larus ridibundus
###                  -> Chroicocephalus ridibundus is unambiguous, so Larus ->
###                  Chroicocephalus is learned, and Larus genei follows. The
###                  rule only fires if the resulting name really exists in the
###                  taxonomy, so a genus that split several ways cannot drag a
###                  species into the wrong one.
###     epithet      exactly ONE species in the whole taxonomy carries that
###                  epithet, counting gender variants (-us/-a/-um, -i/-ii).
###                  Grus vipio -> Antigone vipio.
###     curated      none of the above: a judgement, written out one by one in
###                  `curated` below with its reason. These are assistant
###                  judgements and are flagged `review = TRUE` in the output.
###
###   WHY `epithet` DOES NOT FIRE ON MORE THAN ONE CANDIDATE, with the example
###   that made the rule: the kernel folder Neochen_jubata is the Orinoco goose.
###   Exactly one eBird species is called "<something> jubata" - Chenonetta
###   jubata, the Australian wood duck, a different bird on a different
###   continent. A bare unique-epithet rule would have merged them silently.
###   Counting the gender variant brings in Oressochen jubatus, which is what
###   the Orinoco goose is now called, the candidate set is no longer unique,
###   and the species falls through to `curated`, where it is written down with
###   its reason. Any rule that matches on the epithet alone is a guess; this
###   one is only allowed to guess when there is nothing to guess between.
###
###   WHAT THE TABLE DOES NOT DO. It does not say a species is usable - that is
###   05_start_pixels.R, which asks for a value at the pixel in the week. This
###   is only about names. A species can be in all four columns and still be
###   modelled nowhere.
###
###   LUMPS SHOW UP AS TWO NAMES IN ONE CELL. If a source carries two names that
###   eBird 2024 has since merged, the cell holds both, separated by " | ", and
###   `<source>_n_names` is 2. The maps do this for Acanthis flammea
###   (+ hornemanni). Downstream code must not assume one file per row there.
###
###   Input : spillover/data/abundance/eBird_taxonomy_v2024.xlsx   (the backbone)
###           spillover/data/kernels/Studies/{Genus_species}/
###           spillover/data/hsm_maps/{hsm_set}/{Genus_species}_{MM}.tif
###           spillover/data/abundance/Competence Species/Weekly/Geotiff_index_{year}_aligned/{Genus_species}/
###           spillover/data/abundance/Prevalenc Species/Weekly/ebird_index_average_reference_{year}/{Positive,Negative}/{Genus_species}/
###           spillover/data/estimated_WNV_infection_parameters/*.xlsx
###   Output: spillover/results/species_names/species_names.csv         the table
###           spillover/results/species_names/species_names_review.csv  the rows
###                   a person should check: everything not placed by `exact`
###           spillover/results/species_names/species_names_unresolved.csv
###                   names no rule could place (empty is the goal)
###
###   Options:
###     --hsm-set=2023         which map set to read the names of (2023 or 2025)
###     --abundance-year=2023  which eBird epoch to read the names of
###
###   HPC: no. Reads file and folder NAMES only, opens no raster, ~10 seconds.
###
### Run from the project folder (E4W/), before 03, 05 and 06:
###   Rscript spillover/scripts/02_species_names.R
###
### NOTE ON THE NUMBER: 02 because it is the second step of the pipeline. The
### 00_ files are sourced and never run; 01-06 are run, in that order. See
### scripts/README.md.
###############################################################################

suppressPackageStartupMessages({
  library(data.table)
  library(readxl)
})

source(file.path("spillover", "scripts", "00_settings.R"))

.args <- commandArgs(trailingOnly = TRUE)
.arg  <- function(name, default) {
  hit <- grep(sprintf("^--%s=", name), .args, value = TRUE)
  if (length(hit)) sub(sprintf("^--%s=", name), "", hit[length(hit)]) else default
}
hsm_set        <- .arg("hsm-set", hsm_set)
abundance_year <- as.integer(.arg("abundance-year", abundance_year))

out_dir  <- file.path("spillover", "results", "species_names")
tax_file <- file.path("spillover", "data", "abundance", "eBird_taxonomy_v2024.xlsx")
ab_dir   <- file.path("spillover", "data", "abundance")
comp_dir <- file.path(ab_dir, "Competence Species", "Weekly",
                      sprintf("Geotiff_index_%d_aligned", abundance_year))
prev_dir <- file.path(ab_dir, "Prevalenc Species", "Weekly",
                      sprintf("ebird_index_average_reference_%d", abundance_year))

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

#-------------------------------------------------------------------------------
# The four name lists, each exactly as its own source spells it
#-------------------------------------------------------------------------------
un <- function(x) gsub("_", " ", x)
dirs_of <- function(p) if (dir.exists(p))
  list.dirs(p, full.names = FALSE, recursive = FALSE) else character(0)

ker_tag <- dirs_of(file.path(kernel_dir, "Studies"))
if (!length(ker_tag)) stop("no kernel species folders under ", kernel_dir)

hsm_files <- list.files(file.path(hsm_dir, hsm_set), pattern = "\\.tif$")
if (!length(hsm_files)) stop("no suitability maps in ", file.path(hsm_dir, hsm_set))
hsm_tag <- unique(sub("_[0-9]{2}\\.tif$", "", hsm_files))

comp_tag <- dirs_of(comp_dir)
prev <- rbindlist(lapply(c("Positive", "Negative"), function(s)
  if (!length(dirs_of(file.path(prev_dir, s)))) NULL else
    data.table(tag = dirs_of(file.path(prev_dir, s)), sign = s)))
if (!length(comp_tag) && !nrow(prev)) stop("no abundance folders under ", ab_dir)

# the prevalence layers are named by eBird species CODE, not by the folder name
# ({code}_abundance_median_{date}_index_avg.tif), so the code is picked up here:
# 05 and anything else reading that delivery needs it to build a path at all.
# An empty prevalence delivery comes back from rbindlist(NULL, NULL) as a
# data.table with NO COLUMNS, and `sign[i]` below would then fail with
# "object 'sign' not found" instead of the clear message this script is written
# to give (2026-12-27). The guard above only stops when BOTH deliveries are
# empty, so this case is reachable: an --abundance-year= with competence folders
# only, or the folder typo "Prevalenc Species" being fixed.
if (!nrow(prev)) {
  warning("no prevalence folders under ", prev_dir,
          " - the crosswalk is built from the competence delivery alone")
  prev <- data.table(tag = character(), sign = character(), code = character())
} else {
  prev[, code := vapply(seq_len(.N), function(i) {
    f <- list.files(file.path(prev_dir, sign[i], tag[i]), pattern = "\\.tif$")
    if (!length(f)) NA_character_ else sub("_abundance_median_.*", "", f[1])
  }, character(1))]
}

epi_src <- as.data.table(read_excel(epi_source_file))
if (!"species" %in% names(epi_src)) stop(epi_source_file, " has no `species` column")

src <- list(
  viremia   = unique(epi_src$species),
  abundance = unique(c(un(comp_tag), un(prev$tag))),
  hsm       = un(hsm_tag),
  kernels   = un(ker_tag))
src <- src[order(-lengths(src))]          # largest source first, as asked
cat(sprintf("names per source: %s\n",
            paste(sprintf("%s %d", names(src), lengths(src)), collapse = " | ")))

#-------------------------------------------------------------------------------
# The backbone: eBird 2024
#-------------------------------------------------------------------------------
if (!file.exists(tax_file)) stop("the eBird taxonomy is missing: ", tax_file)
tx <- as.data.table(read_excel(tax_file))
tax <- tx[CATEGORY == "species", .(code = SPECIES_CODE, sci = SCI_NAME)]
# the non-species rows (subspecies, groups, forms) and the species they belong to
sub <- tx[CATEGORY != "species" & !is.na(REPORT_AS), .(sci = SCI_NAME, code = REPORT_AS)]
sub <- sub[code %in% tax$code]
cat(sprintf("eBird 2024: %d species, %d subspecies/forms with a parent\n",
            nrow(tax), nrow(sub)))

gen <- function(x) sub("\\s.*$", "", x)
epi_of <- function(x) sub("^\\S+\\s+", "", x)
# gender endings differ between genera (jubata / jubatus, rueppellii /
# rueppelli), so the epithet is also kept as a stem
stem <- function(x) sub("(us|um|a|is|e|ii|i|ae)$", "", epi_of(x))
tax[, `:=`(g = gen(sci), e = epi_of(sci), s = stem(sci))]

#-------------------------------------------------------------------------------
# Names no rule can place, each with its reason. ASSISTANT JUDGEMENTS: every one
# is flagged review = TRUE in the output, and none of them is a guess between
# candidates - they are genus moves and spelling changes of eBird 2024 that the
# learned rules cannot reach because no other species of that genus is in our
# data to learn from.
#-------------------------------------------------------------------------------
curated <- c(
  "Bubulcus ibis"            = "Ardea ibis",            # Bubulcus merged into Ardea
  "Calandrella rufescens"    = "Alaudala rufescens",    # lesser short-toed lark
  "Charadrius dubius"        = "Thinornis dubius",      # Charadrius split; dubius to Thinornis
  "Erythropygia galactotes"  = "Cercotrichas galactotes",
  "Ixobrychus minutus"       = "Botaurus minutus",      # Ixobrychus merged into Botaurus
  "Parus montanus"           = "Poecile montanus",
  "Porzana parva"            = "Zapornia parva",        # Porzana split; both ours to Zapornia
  "Porzana pusilla"          = "Zapornia pusilla",
  "Accipiter gularis"        = "Tachyspiza gularis",    # Accipiter split several ways
  "Neochen jubata"           = "Oressochen jubatus",    # NOT Chenonetta jubata - see the header
  "Phalcoboenus australis"   = "Daptrius australis",
  "Hesperiphona vespertina"  = "Coccothraustes vespertinus",
  "Gallus gallus domesticus" = "Gallus gallus")         # the WNV table's only trinomial

#-------------------------------------------------------------------------------
# Resolving a name to an eBird species code
#-------------------------------------------------------------------------------
all_names <- sort(unique(unlist(src, use.names = FALSE)))
res <- data.table(name = all_names, code = NA_character_, rule = NA_character_,
                  note = NA_character_)

set_code <- function(i, .code, .rule, .note = NA_character_) {
  # the arguments are dotted on purpose: inside res[i, `:=`(code = code)] the
  # right-hand `code` would resolve to the COLUMN, and every row would be set
  # to the NA it already holds.
  if (!length(i)) return(invisible(NULL))
  res[i, `:=`(code = .code, rule = .rule, note = .note)]
  invisible(NULL)
}

# 1. exact -------------------------------------------------------------------
i <- match(res$name, tax$sci)
set_code(i = which(!is.na(i)), .code = tax$code[i[!is.na(i)]], .rule = "exact")

# 2. subspecies / form, through REPORT_AS ------------------------------------
# "Anas carolinensis" is not a species, but "Anas crecca carolinensis" is a
# subspecies of one: same genus, and the name's epithet is one of the later
# words (which may themselves be a "this/that" group).
sub[, g := gen(sci)]
sub[, tail_words := lapply(strsplit(sub("^\\S+\\s+", "", sci), "[ /]"), unique)]
for (k in which(is.na(res$code))) {
  cand <- sub[g == gen(res$name[k]) &
              vapply(tail_words, function(w) epi_of(res$name[k]) %in% w, logical(1))]
  if (nrow(cand) >= 1 && uniqueN(cand$code) == 1)
    set_code(i = k, .code = cand$code[1], .rule = "subspecies", .note = paste("eBird:", cand$sci[1]))
}

# 3. same genus, epithet within two characters -------------------------------
for (k in which(is.na(res$code))) {
  cand <- tax[g == gen(res$name[k])]
  if (!nrow(cand)) next
  d <- as.vector(adist(epi_of(res$name[k]), cand$e))
  if (min(d) <= 2 && sum(d == min(d)) == 1)
    set_code(i = k, .code = cand$code[which.min(d)], .rule = "spelling",
             .note = paste("eBird:", cand$sci[which.min(d)]))
}

# 4 and 5, to a fixed point --------------------------------------------------
# Each pass learns the genus renames implied by what is already placed, applies
# them, then places whatever has a single candidate on the epithet. A newly
# placed species can teach a rename, so the two run until nothing moves.
repeat {
  before <- sum(is.na(res$code))

  # learn: source genus -> eBird genus, from names already placed under a
  # different genus. A genus that has gone two ways teaches both, and the lookup
  # below simply tries each.
  # `rule` cannot be "curated" here - the curated names are applied AFTER this
  # loop - so the condition is belt and braces: it documents that a curated
  # judgement must never teach a genus move, and stays true if the order changes
  done <- res[!is.na(code) & rule != "curated"]
  done <- merge(done, tax[, .(code, sci, g)], by = "code", sort = FALSE)
  moves <- unique(done[gen(name) != g, .(from = gen(name), to = g)])

  for (k in which(is.na(res$code))) {
    to <- moves[from == gen(res$name[k]), to]
    if (!length(to)) next
    hit <- tax[g %in% to & e == epi_of(res$name[k])]
    if (nrow(hit) == 1)
      set_code(i = k, .code = hit$code, .rule = "genus_move",
               .note = sprintf("%s -> %s, learned", gen(res$name[k]), hit$g))
  }

  # one candidate in the whole taxonomy, counting gender variants
  for (k in which(is.na(res$code))) {
    hit <- tax[e == epi_of(res$name[k]) | s == stem(res$name[k])]
    if (nrow(hit) == 1)
      set_code(i = k, .code = hit$code, .rule = "epithet", .note = paste("eBird:", hit$sci))
  }

  if (sum(is.na(res$code)) == before) break
}

# 6. curated ------------------------------------------------------------------
for (k in which(is.na(res$code))) {
  tgt <- unname(curated[res$name[k]])
  if (is.na(tgt)) next
  hit <- tax[sci == tgt]
  if (!nrow(hit)) stop("the curated target is not an eBird 2024 species: ",
                       res$name[k], " -> ", tgt)
  set_code(i = k, .code = hit$code, .rule = "curated", .note = paste("eBird:", tgt))
}

unresolved <- res[is.na(code)]
if (nrow(unresolved))
  cat(sprintf("\nUNRESOLVED (%d) - add them to `curated` with a reason:\n  %s\n",
              nrow(unresolved), paste(unresolved$name, collapse = "\n  ")))
cat("\nhow the names were placed:\n")
print(res[, .N, by = rule][order(-N)])

#-------------------------------------------------------------------------------
# The table: one row per species, one column per source
#-------------------------------------------------------------------------------
# the accepted name of the species this row's name resolved to. It is called
# species_ebird_2024 and not `species` so that nobody has to ask where it comes
# from: it is the eBird 2024 SCI_NAME of the species carrying `code`, and for
# two of the 1992 rows it is a name NO delivery of ours uses (the kernel folders
# Charadrius_montanus = Anarhynchus montanus, Neochen_jubata = Oressochen
# jubatus). It is a KEY, not a label of any one source: to build a file path,
# take the column of the source being read.
res <- merge(res, tax[, .(code, species_ebird_2024 = sci)], by = "code",
             all.x = TRUE, sort = FALSE)

per_source <- function(nm) {
  d <- merge(data.table(name = src[[nm]]), res, by = "name", sort = FALSE)
  d <- d[!is.na(code)]
  d[, .(name  = paste(sort(name), collapse = " | "),
        n     = .N,
        rule  = paste(unique(rule), collapse = " | "),
        note  = paste(unique(note[!is.na(note)]), collapse = " | ")), by = code]
}

tab <- NULL
for (nm in names(src)) {
  d <- per_source(nm)
  setnames(d, c("name", "n", "rule", "note"),
           paste0(nm, c("_name", "_n_names", "_rule", "_note")))
  tab <- if (is.null(tab)) d else merge(tab, d, by = "code", all = TRUE)
}

tab <- merge(tab, res[, .(code, species_ebird_2024)], by = "code", all.x = TRUE)
tab <- unique(tab)

# the two things a person needs to open a file, beside the name
# A species can sit in BOTH the Positive and the Negative folder of the
# prevalence delivery (the two are not exclusive on disk), so the signs are
# collapsed into one cell rather than splitting the species over two rows.
pv_tab <- prev[!is.na(code), .(prevalence_group = paste(sort(unique(sign)), collapse = " | ")),
               by = code]
cat(sprintf("prevalence delivery: %d species, %d of them in both Positive and Negative\n",
            nrow(pv_tab), sum(grepl("\\|", pv_tab$prevalence_group))))
tab <- merge(tab, pv_tab, by = "code", all.x = TRUE)
comp_set <- res[name %in% un(comp_tag), unique(code)]
tab[, abundance_set := fifelse(code %in% comp_set & !is.na(prevalence_group), "both",
                       fifelse(code %in% comp_set, "competence",
                       fifelse(!is.na(prevalence_group), "prevalence", NA_character_)))]

nm_cols <- paste0(names(src), "_name")
tab[, n_sources := rowSums(!is.na(.SD)), .SDcols = nm_cols]
tab[, all_four  := n_sources == length(src)]
# does every source that has this species spell it the same way?
tab[, one_spelling := {
  v <- unlist(mget(nm_cols)); v <- v[!is.na(v)]
  uniqueN(v) == 1 }, by = code]
tab[, review := apply(.SD, 1, function(r) any(!is.na(r) & r != "exact")),
    .SDcols = paste0(names(src), "_rule")]

setcolorder(tab, c("species_ebird_2024", "code", nm_cols, "n_sources", "all_four",
                   "one_spelling", "abundance_set", "prevalence_group",
                   paste0(names(src), "_n_names"),
                   paste0(names(src), "_rule"), paste0(names(src), "_note"),
                   "review"))
setorderv(tab, c(nm_cols[1], "species_ebird_2024"), na.last = TRUE)

fwrite(tab, file.path(out_dir, "species_names.csv"))
fwrite(tab[review == TRUE], file.path(out_dir, "species_names_review.csv"))
fwrite(unresolved[, .(name)], file.path(out_dir, "species_names_unresolved.csv"))

#-------------------------------------------------------------------------------
# What it found
#-------------------------------------------------------------------------------
cat(sprintf("\n%d species in all, %d in all four sources\n",
            nrow(tab), sum(tab$all_four)))
cat(sprintf("%d species are spelled differently by at least two sources\n",
            sum(!tab$one_spelling)))
cat(sprintf("%d rows rest on something other than an exact eBird match (review file)\n",
            sum(tab$review)))
for (nm in names(src))
  cat(sprintf("  %-10s %4d names -> %4d species\n", nm, length(src[[nm]]),
              sum(!is.na(tab[[paste0(nm, "_name")]]))))

cat("\nthe species whose kernel name differs from another source's:\n")
print(tab[!is.na(kernels_name) & one_spelling == FALSE,
          c("species_ebird_2024", nm_cols), with = FALSE])

cat(sprintf("\nwritten to %s:\n  species_names.csv\n  species_names_review.csv\n  species_names_unresolved.csv\n",
            out_dir))
