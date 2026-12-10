# Indonesia Multidimensional Poverty ML (2026)

End-to-end machine learning modeling and regional mapping of multidimensional poverty (`p0_miskin`) across all **514 regencies and cities** in Indonesia (2026), aligned with **SDG 1 (Targets 1.1 & 1.2)** and **SDG 2 (Targets 2.1.1 & 2.2)**.

- **Live Interactive Dashboard:** https://gregopradana-ship-it.github.io/indonesia-multidimensional-poverty-ml/
- **Full Research Report (PDF):** [`laporan/Laporan_UAS_Data_Mining_2026.pdf`](laporan/Laporan_UAS_Data_Mining_2026.pdf)
- **R & Rmd Usage Guide (PDF):** [`Syntax dan Data/Panduan_Penggunaan_Syntax_R_dan_Rmd.pdf`](Syntax%20dan%20Data/Panduan_Penggunaan_Syntax_R_dan_Rmd.pdf)

---

## Key Results

All models were evaluated on a **region-stratified 80:20 split** (`n_train = 411`, `n_test = 103`) with **5-Fold Stratified Cross-Validation** and strict in-fold z-score scaling (zero data leakage), using 5 official indicators from **BPS (2026)** and **FSVA Bapanas (2026)** (`rls`, `uhh`, `stunting`, `tanpa_air_bersih`, `pou`):

| Model Configuration | 5-Fold CV RMSE | Test RMSE (pp) | 95% Paired Bootstrap CI | MAE (pp) | Test R² |
|---|---:|---:|---:|---:|---:|
| **SVR RBF (`C=5, eps=0.2, sigma=0.05`)** | **4.083** | **4.116** | **[3.349; 4.875]** | **3.054** | **0.523** |
| Deep NN (`5-8-4-1, lambda=0.01, ep=300, 3-seed`) | 3.991 | 4.297 | [3.433; 5.175] | 3.179 | 0.480 |
| Shallow NN (`size=3, decay=0.1, 5-seed`) | 4.049 | 4.362 | [3.516; 5.240] | 3.242 | 0.465 |
| SVR Linear (`C=5, eps=0.2`) | 4.165 | 4.400 | [3.638; 5.150] | 3.337 | 0.455 |
| Baseline Linear (OLS) | — | 4.597 | [3.759; 5.445] | 3.477 | 0.405 |
| Baseline Mean (Null Model) | — | 5.994 | [5.116; 6.937] | 4.691 | -0.011 |

- **Statistical Comparison:** One-sided paired Wilcoxon tests show SVR RBF significantly outperforms OLS (`p = 0.00049`), Shallow NN (`p = 0.00483`), and SVR Linear (`p = 0.0111`), while performing comparably to Deep NN (`p = 0.0657`; overlapping 95% CIs).
- **Top Predictors (Permutation Feature Importance, 50 permutations):** Life Expectancy (`uhh`, `+1.225 pp`, `55.0%` share) and Mean Years of Schooling (`rls`, `+0.396 pp`, `17.8%` share) account for `72.8%` of predictive importance.
- **Residual Mapping & Spatial Diagnostic:** Largest positive anomaly in Supiori, Papua (`+20.08 pp`); largest negative anomaly in Pulau Taliabu, North Maluku (`-15.80 pp`). Global Moran's *I* on residuals = `0.4568` (`pseudo p = 0.0010`, `k = 5`, 999 permutations).
- **Global Context (World Bank 2021 PPP):** At the `$8.30/day` UMIC threshold, Indonesia stands at `64.1%` (2025), ranking `#51/162` globally and `#2/48` among UMIC economies (`95.8%` lower than Indonesia).

---

## Repository Structure

```text
.
├── index.html                                         # GitHub Pages entry (opens dashboard)
├── dashboard/
│   └── Dashboard_Kemiskinan_Indonesia_2026_Standalone.html  # 7-view interactive offline dashboard (D3 + TopoJSON)
├── laporan/
│   ├── Laporan_UAS_Data_Mining_2026.pdf               # Full 47-page research report
│   ├── Laporan_UAS_Data_Mining_2026.tex               # LaTeX source
│   └── gambar/                                        # Report figures & generator script
└── Syntax dan Data/
    ├── analisis_kemiskinan_SVR_NN.R                   # Self-locating end-to-end R script (Console + 12 Plots)
    ├── analisis_kemiskinan_multidimensi_2026_v2.Rmd   # Full interactive R Markdown notebook
    ├── analisis_kemiskinan_multidimensi_2026_v2.html  # Pre-rendered HTML report
    ├── Panduan_Penggunaan_Syntax_R_dan_Rmd.pdf        # Step-by-step usage & troubleshooting guide
    ├── install_packages.R                             # One-time CRAN package installer
    ├── dataset_kemiskinan_multidimensi_2026_clean.csv # Clean 514-region dataset (0 missing, 0 duplicates)
    ├── data/                                          # Raw TopoJSON map & processed World Bank / BPS-FSVA files
    └── scripts/                                       # Pre-R Python data acquisition scripts
```

---

## Quickstart (Reproduce in R)

No `.Rproj` file or `setwd()` is required.

1. Clone or download this repository and open `Syntax dan Data/install_packages.R` in RStudio, then click **Source** once to install required CRAN packages.
2. Open `Syntax dan Data/analisis_kemiskinan_SVR_NN.R` in RStudio and click **Source** (or run from terminal):
   ```bash
   Rscript "Syntax dan Data/analisis_kemiskinan_SVR_NN.R"
   ```
   The script automatically detects its own folder, prints all 10 analysis sections to Console, and renders 12 plots directly to RStudio's Plots pane without writing extra CSV files.
3. To re-render the full interactive notebook, open `Syntax dan Data/analisis_kemiskinan_multidimensi_2026_v2.Rmd` in RStudio and click **Knit**.

---

## Authors

**Kelompok 2** — Data Mining (Class C), B.Sc. in Statistics, FMIPA Universitas Padjadjaran (Lecturer: Sinta Septi Pangastuti, S.Si., M.Stat):
Zhafran Fakhry Sani · Aulia Khoirunnisa · Anggun Vriska Damayanti · Gregorius Adiyatma Pradana · Chelsea Violeta Hernathan · Kevin Pranandika Saputra Sejati · Siti Khalilah.
