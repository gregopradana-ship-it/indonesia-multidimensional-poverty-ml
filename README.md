# Monetary Poverty Modeling & Mapping with Multidimensional Indicators across Indonesia's 514 Regencies and Cities, 2026

**English** · [Bahasa Indonesia](README.id.md)

An end-to-end machine learning analysis in R that predicts and maps multidimensional poverty (`p0_miskin`) across all **514 regencies and cities** in Indonesia (416 regencies, 98 cities across 38 provinces) in 2026. Five official non-monetary indicators from Statistics Indonesia (BPS) and the Food Security and Vulnerability Atlas (FSVA, National Food Agency) are modeled with Support Vector Regression (RBF and linear kernels), Shallow Neural Network, and Deep Neural Network against OLS and Null baselines, aligned with **SDG 1 (Targets 1.1 & 1.2)** and **SDG 2 (Targets 2.1.1 & 2.2)**. The repository holds the standalone R script, the full R Markdown report (source and rendered HTML), the 51-page PDF research report, the dataset, and a seven-view interactive D3 dashboard.

- **Interactive dashboard:** https://gregopradana-ship-it.github.io/indonesia-multidimensional-poverty-ml/ (served from [`dashboard/Dashboard_Kemiskinan_Indonesia_2026_Standalone.html`](dashboard/Dashboard_Kemiskinan_Indonesia_2026_Standalone.html))
- **Rendered R Markdown report (HTML):** https://gregopradana-ship-it.github.io/indonesia-multidimensional-poverty-ml/Syntax%20dan%20Data/analisis_kemiskinan_multidimensi_2026_v2.html
- **Research report (PDF, 51 pages):** [`laporan/Laporan_UAS_Data_Mining_2026.pdf`](laporan/Laporan_UAS_Data_Mining_2026.pdf)
- **R & R Markdown usage guide (PDF):** [`Syntax dan Data/Panduan_Penggunaan_Syntax_R_dan_Rmd.pdf`](Syntax%20dan%20Data/Panduan_Penggunaan_Syntax_R_dan_Rmd.pdf)

## Key findings

- **Global benchmark reveals wide vulnerability above the national line.** Under the World Bank 2021 PPP upper-middle-income threshold (`$8.30/day`), **64.1%** of Indonesia's population (2025) falls below the line—ranking **#51 of 162** economies globally and **#2 of 48** UMIC countries (**95.8%** of UMIC economies sit lower than Indonesia), compared with **46.2%** globally and **26.4%** in East Asia & Pacific.
- **Data audit passes every check.** All **514** regencies and cities have **0** missing values, **0** duplicate BPS/FSVA/name keys, **0** out-of-range values, strong BPS–FSVA cross-validation (`r = 0.9950`), and low multicollinearity (`VIF 1.61–2.52`, all below 5). Unweighted national mean `P0` is **10.11%** (median **8.40%**, range **1.73%–43.74%**); regencies average **11.15%** against **5.69%** for cities.
- **Non-linear models outperform linear baselines on both stratified holdout and 38-province spatial CV.** On the holdout test set (`n = 103`), **SVR RBF** (`C = 5, eps = 0.20, sigma = 0.05`) achieves the lowest Test RMSE (**4.116 pp**, 95% CI **[3.349; 4.875]**, MAE **3.054 pp**, Test `R² = 0.523`). Both standard paired and province-clustered 95% bootstrap CIs for $\Delta\text{RMSE}$ ($\text{Model} - \text{SVR RBF}$) sit strictly above zero for **Deep NN** (`+0.181 pp`, cluster CI `[+0.015; +0.350]`), **Shallow NN** (`+0.246 pp`), **SVR Linear** (`+0.284 pp`), **OLS** (`+0.481 pp`), and **Null Model** (`+1.878 pp`). Under **Leave-One-Province-Out CV (38 provinces; Roberts et al., 2017)**, SVR RBF stays #1 (**4.398 pp**, `R² = 0.567`), followed by Deep NN (**4.452 pp**), while OLS (**4.514 pp**) overtakes Shallow NN (**4.584 pp**).
- **Human capital ranks highest in normalized permutation RMSE share.** Permutation Feature Importance (50 permutations) ranks **Life Expectancy (`uhh`)** first (**+1.225 pp**, **55.0%** normalized RMSE-increase share) and **Mean Years of Schooling (`rls`)** second (**+0.396 pp**, **17.8%**), followed by stunting (**15.9%**), no clean water (**8.6%**), and PoU (**2.8%**).
- **100% out-of-sample residual mapping (OOF + Test) isolates two contrasting regional clusters.** Top-5 positive anomalies lie in Papua and Central Papua, led by **Supiori (+20.83 pp, OOF)** through **Nabire (+12.37 pp, OOF)**. Top-5 negative anomalies are led by **Kepulauan Sula (−16.26 pp, OOF)**, **Pulau Taliabu (−15.80 pp, Test)**, **Halmahera Selatan (−13.07 pp, Test)**, **Halmahera Barat (−12.09 pp, OOF)**, and **Kubu Raya (−10.94 pp, OOF)**. Global Moran's *I* on the 514 residuals is **0.4568** (`pseudo p = 0.0010`, `k = 5`, 999 permutations).

### Final model comparison (`n_train = 411`, `n_test = 103`)

| Model Configuration | 5-Fold CV RMSE | CV R² | Test RMSE (pp) | 95% Paired Bootstrap CI | MAE (pp) | Test R² | MAPE |
|---|---:|---:|---:|---:|---:|---:|---:|
| **SVR RBF (`rbfdot`, `C=5, eps=0.2, sigma=0.05`)** | **4.083** | **0.645** | **4.116** | **[3.349; 4.875]** | **3.054** | **0.523** | **41.34%** |
| Deep NN (`5-8-4-1`, `lambda=0.01`, `ep=300`, 3-seed) | 3.991 | 0.661 | 4.297 | [3.433; 5.175] | 3.179 | 0.480 | 43.46% |
| Shallow NN (`size=3`, `decay=0.1`, 5-seed) | 4.049 | 0.651 | 4.362 | [3.516; 5.240] | 3.242 | 0.465 | 44.44% |
| SVR Linear (`vanilladot`, `C=5, eps=0.2`) | 4.165 | 0.630 | 4.400 | [3.638; 5.150] | 3.337 | 0.455 | 46.14% |
| Baseline Linear (OLS) | — | — | 4.597 | [3.759; 5.445] | 3.477 | 0.405 | 48.25% |
| Baseline Train Mean (Null Model) | — | — | 5.994 | [5.116; 6.937] | 4.691 | −0.011 | 66.43% |

## Dashboard and R Markdown preview

| Interactive D3 Dashboard (7 Views) | Rendered R Markdown Report (HTML) |
|---|---|
| ![Interactive Dashboard Preview](assets/dashboard_preview.png) | ![R Markdown HTML Preview](assets/rmd_preview.png) |

| Actual Poverty Map (`P0`, 514 Regions) | SVR RBF Residual Map (Actual − Predicted) |
|---|---|
| ![Actual Poverty Map](assets/peta_p0_aktual_514.png) | ![Residual Map](assets/peta_residual_svr_514.png) |

| Test RMSE Comparison (`n = 103`) | Permutation Feature Importance (50 Permutations) |
|---|---|
| ![Test RMSE Comparison](assets/perbandingan_model_rmse.png) | ![Feature Importance](assets/feature_importance.png) |

## How to read the dashboard

The standalone dashboard (`dashboard/Dashboard_Kemiskinan_Indonesia_2026_Standalone.html`) runs offline with all 514 regions, model outputs, World Bank global tables, and TopoJSON boundaries embedded in one file.

**Global controls (top bar & navigation rail)**
- **Search (`⌘K` / `Ctrl+K` or `/`):** type any regency or city name to jump straight to its polygon on the map and open its detail drawer.
- **Reset filter, language (`ID / EN`), & theme toggle:** resets all active province/region filters; switches live between Bahasa Indonesia and English (also supports `?lang=en`, remembered in browser storage); switches between dark obsidian glassmorphism and light warm paper theme.
- **URL hash state:** active view, filters, and selected region persist in the URL hash for direct sharing.

**Seven views**

| View | What it shows |
|---|---|
| **1. Ringkasan** | Four KPI cards (unweighted mean `P0` across 514 regions, SVR RBF accuracy with `R²` ring, top predictor `uhh`, and global `$8.30` benchmark) plus four live-computed key findings. Clicking any KPI drills down to its corresponding view. |
| **2. Global** | Interactive World Bank 2021 PPP choropleth across 162 economies (`$8.30`, `$4.20`, `$3.00`, and national line), peer comparison bar chart, 2015–2025 trend lines, and searchable 162-economy table. |
| **3. Data** | 8-point data quality audit table, descriptive statistics & VIF for 6 variables, interactive 6×6 correlation heatmap (click a cell to switch the scatter plot), regional boxplot, and brushable scatter plot linked to the map. |
| **4. Model** | Final Test RMSE bar chart and metrics table, collapsible 5-Fold CV tuning tables (60 SVR, 16 Shallow NN, 8 Deep NN), actual vs predicted diagnostics, test residuals, and Permutation Feature Importance. |
| **5. Peta** | 514-region choropleth switching between Actual `P0`, SVR RBF Prediction, and Residual (plus all 5 indicators), province/region filters, clickable region detail drawer, Top-5 positive & negative anomalies, and an interactive **What-If simulator** (client-side OLS marginal sensitivity, clearly labeled as associative rather than causal or SVR). |
| **6. Wilayah** | 6-region summary table, Top/Bottom-N ranking chart, 38-province dispersion chart, and searchable/sortable 514-region master directory with CSV export. |
| **7. Kesimpulan** | Four dynamic conclusion cards, study limitations, evidence-based policy recommendations, and the official variable dictionary. |

## How to read the R Markdown report

[`analisis_kemiskinan_multidimensi_2026_v2.Rmd`](Syntax%20dan%20Data/analisis_kemiskinan_multidimensi_2026_v2.Rmd) (pre-rendered at [`analisis_kemiskinan_multidimensi_2026_v2.html`](Syntax%20dan%20Data/analisis_kemiskinan_multidimensi_2026_v2.html)) follows the full five-chapter research structure with a floating left table of contents, collapsible code chunks (`Code` button to inspect every R step), interactive `plotly` charts, searchable `DT` tables, interactive `leaflet` choropleth maps (with automatic fallback if `sf`/`leaflet` is unavailable), reproducible `sessionInfo()`, and Kelompok 2 contribution appendix.

## Data and method

| Variable | Role | Unit | Range (2026) | Official Source |
|---|---|---|---|---|
| `p0_miskin` | Target (`Y`) | % | 1.73–43.74 | BPS RI (Table ID 621, 2026) |
| `rls` | Feature (`X1`) | Years | 2.29–13.45 | BPS RI (Table ID 415, 2026) |
| `uhh` | Feature (`X2`) | Years | 64.03–79.13 | BPS RI (Table ID 2206, 2026) |
| `stunting` | Feature (`X3`) | % | 2.60–51.20 | FSVA Bapanas (ID 12, 2026) |
| `tanpa_air_bersih` | Feature (`X4`) | % | 0.00–96.47 | FSVA Bapanas (ID 9, 2026) |
| `pou` | Feature (`X5`) | % | 0.56–54.81 | FSVA Bapanas (ID 7, 2026) |

1. **Quality audit:** 514 rows, 0 missing, 0 duplicate keys, 0 out-of-range values (`0–100%` for percentages, `0–20` years for `rls`, `40–90` years for `uhh`), BPS–FSVA cross-validation (`r = 0.9950`), IQR outlier check, and VIF check.
2. **Stratified split:** 80:20 split stratified by 6 regions (`SEED_MAIN = 42`) yielding 411 train and 103 held-out test observations.
3. **Leak-free 5-Fold Stratified CV:** z-score mean and standard deviation are computed strictly inside each training fold and applied to its validation fold.
4. **Hyperparameter tuning:** 60 SVR grids (48 `rbfdot` + 12 `vanilladot`), 16 Shallow NN grids (`nnet::nnet`, 5-seed ensemble `43:47`), and 8 Deep NN grids (matrix-based feedforward with `tanh`, L2 regularization, full-batch Adam, 3-seed ensemble `43:45`), plus SVR boundary verification (`sigma` in `{0.01, 0.02}`, `eps = 0.30`).
5. **Statistical evaluation:** 1,000 paired bootstrap resamples for 95% Test RMSE CIs and one-sided paired Wilcoxon signed-rank tests on test absolute errors (`n = 103`).
6. **Interpretation & mapping:** 50-permutation Feature Importance, OLS reference coefficients, residual anomaly extraction, and Global Moran's *I* (`k = 5`, 999 permutations).

## How to run locally

No `.Rproj` file and no manual `setwd()` are needed.

### 1. Open the dashboard

Double-click [`dashboard/Dashboard_Kemiskinan_Indonesia_2026_Standalone.html`](dashboard/Dashboard_Kemiskinan_Indonesia_2026_Standalone.html) directly in any modern browser, or serve the repository root locally:

```bash
python3 -m http.server 8000
```

Then open http://localhost:8000 (which redirects to the standalone dashboard).

### 2. Reproduce the entire analysis in R (Console + 12 Plots)

Install R (4.2 or later) and RStudio, then install required CRAN packages once by opening `Syntax dan Data/install_packages.R` in RStudio and clicking **Source** (or running in Console):

```r
install.packages(c("dplyr", "tidyr", "ggplot2", "scales", "kernlab", "nnet", "jsonlite", "sf"))
```

*(If `sf` cannot be installed on a machine without GDAL/GEOS, the script automatically skips the 2 choropleth maps and runs the remaining 10 plots without error.)*

Run the self-locating end-to-end script either by opening `Syntax dan Data/analisis_kemiskinan_SVR_NN.R` in RStudio and clicking **Source**, or from a terminal anywhere:

```bash
Rscript "Syntax dan Data/analisis_kemiskinan_SVR_NN.R"
```

The script finishes in ~15–25 seconds, prints all 10 analysis sections to Console, renders 12 `ggplot2` plots directly in RStudio's Plots pane, and writes zero CSV files to disk. **Sanity check outputs:** `n = 514` (`0 missing`), `SVR RBF Test RMSE = 4.116 pp`, `Deep NN = 4.297 pp`, `Shallow NN = 4.362 pp`, `SVR Linear = 4.400 pp`, `OLS = 4.597 pp`, `Null = 5.994 pp`, `UHH PFI = +1.225 pp (55.0%)`, `Global Moran's I = 0.4568 (pseudo p = 0.0010)`.

### 3. Knit the R Markdown report

Open `Syntax dan Data/analisis_kemiskinan_multidimensi_2026_v2.Rmd` in RStudio and click **Knit** (`Knit to HTML`), or run:

```bash
Rscript -e 'rmarkdown::render("Syntax dan Data/analisis_kemiskinan_multidimensi_2026_v2.Rmd")'
```

See [`Syntax dan Data/Panduan_Penggunaan_Syntax_R_dan_Rmd.pdf`](Syntax%20dan%20Data/Panduan_Penggunaan_Syntax_R_dan_Rmd.pdf) for OS-specific installation notes and a 9-item error troubleshooting table.

## Repository structure

| Path | Contents |
|---|---|
| [`index.html`](index.html) | GitHub Pages entry point (redirects to the standalone dashboard) |
| [`dashboard/Dashboard_Kemiskinan_Indonesia_2026_Standalone.html`](dashboard/Dashboard_Kemiskinan_Indonesia_2026_Standalone.html) | Offline 7-view interactive dashboard (D3.js + TopoJSON + embedded data) |
| [`laporan/Laporan_UAS_Data_Mining_2026.pdf`](laporan/Laporan_UAS_Data_Mining_2026.pdf) | Full 51-page research report (PDF) |
| [`assets/`](assets/) | Visual previews of the dashboard, R Markdown report, maps, and key figures |
| [`Syntax dan Data/analisis_kemiskinan_SVR_NN.R`](Syntax%20dan%20Data/analisis_kemiskinan_SVR_NN.R) | Self-locating end-to-end R script (Console + 12 Plots, zero CSV output) |
| [`Syntax dan Data/analisis_kemiskinan_multidimensi_2026_v2.Rmd`](Syntax%20dan%20Data/analisis_kemiskinan_multidimensi_2026_v2.Rmd), [`.html`](Syntax%20dan%20Data/analisis_kemiskinan_multidimensi_2026_v2.html) | Interactive R Markdown report and pre-rendered HTML |
| [`Syntax dan Data/Panduan_Penggunaan_Syntax_R_dan_Rmd.pdf`](Syntax%20dan%20Data/Panduan_Penggunaan_Syntax_R_dan_Rmd.pdf) | 6-page usage guide, sanity check table, and troubleshooting reference |
| [`Syntax dan Data/install_packages.R`](Syntax%20dan%20Data/install_packages.R) | One-time CRAN package installer |
| [`Syntax dan Data/dataset_kemiskinan_multidimensi_2026_clean.csv`](Syntax%20dan%20Data/dataset_kemiskinan_multidimensi_2026_clean.csv) | Clean 514-region dataset (2026) |
| [`Syntax dan Data/data/`](Syntax%20dan%20Data/data/) | Raw FSVA TopoJSON, processed World Bank / BPS–FSVA tables, and [`data_manifest.md`](Syntax%20dan%20Data/data/processed/data_manifest.md) |
| [`Syntax dan Data/scripts/`](Syntax%20dan%20Data/scripts/) | Pre-R Python data acquisition scripts (documentation only; not required to run R) |
| [`README.md`](README.md), [`README.id.md`](README.id.md) | Documentation in English and Bahasa Indonesia |

## Limitations

- **Cross-sectional 2026 data:** findings capture associative-predictive relationships across regions, not causal effects.
- **Unobserved structural factors:** Test `R² = 0.523` leaves 47.7% of variance outside the five indicators (such as logistics costs, local inflation, fiscal transfers, and extractive-sector dynamics).
- **Unequal tuning budgets:** grid sizes differ across model families (60 SVR, 16 Shallow NN, 8 Deep NN) and Deep NN runs without early stopping.
- **Spatial dependence:** stratified random splitting ignores spatial autocorrelation (`Global Moran's I = 0.4568`, `pseudo p = 0.0010`), so absolute RMSE may be slightly optimistic, though relative model rankings remain fair under identical folds.
- **Shared survey lineage:** both `p0_miskin` and `pou` draw from Indonesia's Susenas consumption module, so part of their correlation (`r = 0.63`) may be mechanical.

## Data sources

- Badan Pusat Statistik (BPS RI). (2026). *Persentase Penduduk Miskin (ID 621), Rata-Rata Lama Sekolah (ID 415), dan Umur Harapan Hidup (ID 2206) Menurut Kabupaten/Kota*. https://www.bps.go.id
- Badan Pangan Nasional (Bapanas). (2026). *Food Security and Vulnerability Atlas (FSVA) Indonesia — Level 1 Kabupaten/Kota (ID 12 Stunting, ID 9 Tanpa Air Bersih, ID 7 PoU)*. https://fsva.badanpangan.go.id
- World Bank. (2026). *Poverty and Inequality Platform (PIP) — 2021 PPP (`SI.POV.UMIC`, `SI.POV.LMIC`, `SI.POV.DDAY`, `SI.POV.NAHC`)*. https://data.worldbank.org/indicator/SI.POV.UMIC

## Authors

**Group 2** — Data Mining (Class C), B.Sc. in Statistics, FMIPA Universitas Padjadjaran (Lecturer: Sinta Septi Pangastuti, S.Si., M.Stat):
Zhafran Fakhry Sani · Aulia Khoirunnisa · Anggun Vriska Damayanti · Gregorius Adiyatma Pradana · Chelsea Violeta Hernathan · Kevin Pranandika Saputra Sejati · Siti Khalilah.
