# Methods review: pseudo-absences (07b) and model fitting (09)

2026-10-26. Question: are the way 07b creates pseudo-absences and the way 09 fits the
models appropriate for these data, i.e. opportunistic GBIF bird records (presence-only,
strong observer bias), 1 km, one model per species and calendar month, ~524 species?

Short answer: the overall approach (target-group background + an ensemble of
presence-background models) is appropriate and widely used. Several details, however,
go against current recommendations, and some of them matter a lot for the quality of
the maps and the quality score per species.

## 07b — pseudo-absences

What 07b does: per species and month, draws background points from all bird records of
the same month (target-group background, TGB), removes points within 3 km of the
species' records, thins to one point per 2 km cell, and keeps 10 × the number of records.

### Appropriate

- **Target-group background** is the standard way to correct observer bias in
  presence-only data: the background carries the same spatial bias as the records, so
  the bias cancels (Phillips et al. 2009). In a test on 58 hoverfly species it was the
  best of the bias corrections, though it can overcompensate where the target group is
  very dense, so maps should be checked visually (Barber et al. 2022).
- **Same-month background**: observer effort in Europe changes strongly over the year,
  so matching the month matches the bias that the records of that month carry.
- **Thinning the background at 2 km** is consistent with thinning the presences at 2 km
  (03b): both are then at the level of "sampled cells".

### Not in line with recommendations

1. **Too few background points for small species.** The background must sample the
   environments of the whole region (Valavi et al. 2021, 2022; they used 50,000 points;
   Barbet-Massin et al. 2012 recommend ~10,000 for GLM/GAM, with presences and
   background weighted equally). 07b uses 10 × the number of records: a species with
   30 records in a month gets only 300 background points for the whole of Europe, so
   most environments are not represented and the fitted responses depend on chance.
   Recommendation: a fixed, large number per month (e.g. 20,000–50,000 TGB points,
   identical for all species), with equal total weight of presences and background
   (biomod2's prevalence = 0.5 does this already).
2. **Removing background within 3 km of presences** belongs to the "pseudo-absence"
   way of thinking (points that are probably absences), not to presence-background
   models, where the background is a sample of the available landscape including the
   places the species uses (Phillips et al. 2009; Valavi et al. 2022). With a
   target-group background it also partly undoes the bias correction: the background is
   removed exactly in the well-surveyed places where the species occurs. (This is my
   reasoning from the method's logic; I found no study testing this specific step.)
   Recommendation: drop it (pa_min_dist_km = 0).

### Minor / acceptable

- Excluding the focal species' own records from the target group: a common variant.
- Years of the background points drawn from the years of the records: keeps the
  temporal distribution of presences and background equal.
- Target group = all birds: broad; TGB works best when the group shares the focal
  species' sampling (Barber et al. 2022). A narrower group (e.g. by recording scheme
  or habitat guild) is possible but not a priority.

## 09 — model fitting

What 09 does: per species and month, PCA (components with eigenvalue > 1), random 80/20
split into training and test data, biomod2 with GAM, GBM, GLM, MAXNET, RF (biomod2's
preset "bigboss" parameters), 10 random cross-validation runs, then an ensemble of the
single runs whose validation TSS ≥ 0.6 (lowered to 0.4), weighted by TSS.

### Appropriate

- Presence-background models with an ensemble of several algorithms are standard
  (Araújo & New 2007; Thuiller et al. 2009). MaxEnt/maxnet and boosted regression
  trees (GBM) are consistently among the best methods for presence-only data
  (Valavi et al. 2022).
- Equal total weight of presences and background (biomod2's prevalence = 0.5).
- Separate models per calendar month are a reasonable way to capture seasonal
  habitat use of migratory and partially migratory birds.

### Not in line with recommendations

1. **Random forest with default settings and 10:1 imbalance.** RF performs poorly with
   presence-background data unless the imbalance is handled, e.g. by down-sampling the
   background in each tree; down-sampled RF was the second-best method of the
   benchmark and "substantially outperformed other random forest implementations"
   (Valavi et al. 2021, 2022). biomod2 (≥ 4.2-6, installed: 4.3.4.7) has this as model
   "RFd". Recommendation: replace RF by RFd.
2. **The ensemble is built from hand-picked cross-validation runs.** Selecting the best
   of ~50 single runs by their validation TSS rewards chance (in the test, months 7 and
   9 kept a single run with validation TSS 0.44 and 0.81 that scored TSS 0 on the
   independent test data). The benchmark found that biomod ensembles with default
   parameters performed no better than single moderate models, while an ensemble of
   tuned models was the best method (Valavi et al. 2022; see also Hao et al. 2019).
   Recommendation: choose whole algorithms by their mean cross-validation performance
   and build the ensemble from their models fitted to all training data.
3. **Random cross-validation and random test split.** Records close in space are
   correlated, so random splits overestimate model quality (Roberts et al. 2017).
   Recommendation: spatial block cross-validation (biomod2 CV.strategy = "block") and a
   spatially separate test set. This matters for 12, whose quality score per species
   uses the test-data metrics.
4. **TSS (and Kappa) as the quality score.** With pseudo-absences/background instead of
   real absences, TSS is not a reliable measure of discrimination (Leroy et al. 2018);
   for presence-only data the continuous Boyce index is the recommended reliability
   measure. Recommendation: add the Boyce index (biomod2 metric "BOYCE") and use it,
   together with AUC (ranking), for the quality score; keep TSS only as a secondary
   measure.
5. **No tuning.** biomod2's "bigboss" settings are fixed presets. Tuning matters
   (Valavi et al. 2022), but is expensive for ~524 species × 12 months. A compromise:
   tune only maxnet regularisation and GBM (number of trees / learning rate), or tune
   on a subset of species and use those settings for all.
6. **PCA keeping components with eigenvalue > 1** discards a large part of the
   variation (in the test: 1 of 2 components) and makes responses hard to interpret.
   Tree methods and maxnet cope with correlated predictors; for GLM/GAM, removing one
   of each pair with |r| > 0.7 is the usual alternative (Dormann et al. 2013).
   Recommendation: keep components up to ~95 % of the variance, or replace the PCA by a
   correlation filter.

## A stronger alternative for later

Many European bird records in GBIF come from eBird. eBird "complete checklists" give
real non-detections; using them with effort covariates (duration, distance, observers,
time of day) improved distribution models more than any other processing step
(Johnston et al. 2021). This would change the data source (eBird Basic Dataset, its
own download agreement) and the model type (presence–absence), so it is a project
decision, not a fix.

## Suggested order

1. 07b: fixed large background per month; drop the 3 km removal.
2. 09: RFd instead of RF; ensemble from whole algorithms; spatial block CV + spatial
   test set; Boyce index in the evaluation; PCA to ~95 % variance.
3. Together with the bugs from the 09 audit (TSS 0.40 step skipped, constant variable
   crashes the PCA, months absent from Europe still fitted, disk use).
4. Later: tuning (maxnet, GBM); possibly eBird complete checklists.

## Implemented (2026-10-26)

Decision: stay with GBIF data (the eBird option is described in the header of 07b).
Applied: 07b fixed background of pa_n_background = 20,000 per species & month (thinned
at 2 km, no removal near records); 09 RFd instead of RF, spatial blocks of 100 km for
the test data (20 % of blocks) and 5 cross-validation folds, PCA to 95 % variance,
constant variables dropped per month, algorithms selected & weighted by mean CV Boyce
index (>= 0.5, a project choice to revisit after the first results), ensemble of their
models fitted on all training data, Boyce index added to the metrics (KAPPA dropped),
months absent from Europe (04a) not fitted, unused single-model files deleted.
Not done: tuning (maxnet, GBM).

## References

- Araújo, M.B. & New, M. (2007) Ensemble forecasting of species distributions. Trends Ecol. Evol. 22: 42–47.
- Barber, R.A. et al. (2022) Target-group backgrounds prove effective at correcting sampling bias in Maxent models. Divers. Distrib. 28: 128–141.
- Barbet-Massin, M., Jiguet, F., Albert, C.H. & Thuiller, W. (2012) Selecting pseudo-absences for species distribution models: how, where and how many? Methods Ecol. Evol. 3: 327–338.
- Dormann, C.F. et al. (2013) Collinearity: a review of methods to deal with it and a simulation study evaluating their performance. Ecography 36: 27–46.
- Hao, T., Elith, J., Guillera-Arroita, G. & Lahoz-Monfort, J.J. (2019) A review of evidence about use and performance of species distribution modelling ensembles like BIOMOD. Divers. Distrib. 25: 839–852.
- Johnston, A. et al. (2021) Analytical guidelines to increase the value of community science data: an example using eBird data to estimate species distributions. Divers. Distrib. 27: 1265–1277.
- Leroy, B. et al. (2018) Without quality presence–absence data, discrimination metrics such as TSS can be misleading measures of model performance. J. Biogeogr. 45: 1994–2002.
- Phillips, S.J. et al. (2009) Sample selection bias and presence-only distribution models: implications for background and pseudo-absence data. Ecol. Appl. 19: 181–197.
- Roberts, D.R. et al. (2017) Cross-validation strategies for data with temporal, spatial, hierarchical, or phylogenetic structure. Ecography 40: 913–929.
- Thuiller, W., Lafourcade, B., Engler, R. & Araújo, M.B. (2009) BIOMOD – a platform for ensemble forecasting of species distributions. Ecography 32: 369–373.
- Valavi, R., Elith, J., Lahoz-Monfort, J.J. & Guillera-Arroita, G. (2021) Modelling species presence-only data with random forests. Ecography 44: 1731–1742.
- Valavi, R., Guillera-Arroita, G., Lahoz-Monfort, J.J. & Elith, J. (2022) Predictive performance of presence-only species distribution models: a benchmark study with reproducible code. Ecol. Monogr. 92: e01486.
