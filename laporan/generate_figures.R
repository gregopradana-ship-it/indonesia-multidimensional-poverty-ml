suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(ggplot2)
  library(sf)
})

base_dir <- "/Users/phos/Documents/Semester 5/Data Mining/UAS"
out_dir  <- file.path(base_dir, "laporan/gambar")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# Load verified datasets
df       <- read.csv(file.path(base_dir, "dataset_kemiskinan_multidimensi_2026_clean.csv"), stringsAsFactors = FALSE)
pred_df  <- read.csv(file.path(base_dir, "hasil_prediksi_model.csv"), stringsAsFactors = FALSE)
wb_lat   <- read.csv(file.path(base_dir, "data/processed/global_poverty_worldbank_latest.csv"), stringsAsFactors = FALSE)
wb_pan   <- read.csv(file.path(base_dir, "data/processed/global_poverty_worldbank_panel_2015_2025.csv"), stringsAsFactors = FALSE)

# Harmonize codes
df$kode_fsva      <- sprintf("%06d", as.integer(df$kode_fsva))
pred_df$kode_fsva <- sprintf("%06d", as.integer(pred_df$kode_fsva))

# Merge full analytical frame
full_df <- pred_df %>%
  mutate(
    residual_svr = p0_miskin - pred_svr,
    kawasan = factor(kawasan, levels = c("Maluku-Papua", "Nusa Tenggara", "Sulawesi", "Sumatera", "Jawa-Bali", "Kalimantan"))
  )

# Compute & print exact summary statistics for LaTeX tables
skew_fn <- function(x) { m <- mean(x); mean((x - m)^3) / mean((x - m)^2)^1.5 }
core_vars <- c("p0_miskin", "rls", "uhh", "stunting", "tanpa_air_bersih", "pou")
var_labels <- c(
  p0_miskin = "P0 Miskin (%)",
  rls = "Lama Sekolah (thn)",
  uhh = "Harapan Hidup (thn)",
  stunting = "Stunting (%)",
  tanpa_air_bersih = "Tanpa Air Bersih (%)",
  pou = "PoU (%)"
)

# VIF calculation
x_vars <- core_vars[-1]
vif_vals <- sapply(x_vars, function(v) {
  others <- setdiff(x_vars, v)
  f <- as.formula(paste(v, "~", paste(others, collapse = " + ")))
  r2 <- summary(lm(f, data = df))$r.squared
  1 / (1 - r2)
})

desc_tbl <- do.call(rbind, lapply(core_vars, function(v) {
  x <- df[[v]]
  q1 <- quantile(x, 0.25)
  q3 <- quantile(x, 0.75)
  iqr <- q3 - q1
  n_out <- sum(x < q1 - 1.5 * iqr | x > q3 + 1.5 * iqr)
  tibble(
    variabel = v,
    mean = mean(x), sd = sd(x), min = min(x), q1 = as.numeric(q1),
    median = median(x), q3 = as.numeric(q3), max = max(x),
    skew = skew_fn(x), cv = 100 * sd(x) / mean(x),
    r_p0 = cor(x, df$p0_miskin),
    vif = if (v == "p0_miskin") NA_real_ else vif_vals[[v]],
    n_outlier = n_out
  )
}))
write.csv(desc_tbl, file.path(base_dir, "laporan/stat_deskriptif_vif.csv"), row.names = FALSE)

# Split summary by kawasan
split_tbl <- full_df %>%
  group_by(kawasan) %>%
  summarise(
    total = n(),
    train_n = sum(split == "Train"),
    test_n  = sum(split == "Test"),
    train_mean = mean(p0_miskin[split == "Train"]),
    test_mean  = mean(p0_miskin[split == "Test"]),
    .groups = "drop"
  )
write.csv(split_tbl, file.path(base_dir, "laporan/split_kawasan.csv"), row.names = FALSE)

# Clean academic white theme matching reference report
theme_acad <- theme_minimal(base_size = 10) +
  theme(
    plot.background = element_rect(fill = "white", color = NA),
    panel.background = element_rect(fill = "white", color = NA),
    panel.grid.minor = element_blank(),
    panel.grid.major = element_line(color = "#E5E7EB", linewidth = 0.35),
    axis.title = element_text(color = "#1F2937", face = "bold", size = 9.5),
    axis.text = element_text(color = "#374151", size = 8.5),
    strip.text = element_text(face = "bold", color = "#111827", size = 9),
    legend.position = "bottom",
    legend.title = element_text(face = "bold", size = 8.5),
    legend.text = element_text(size = 8.5)
  )

save_fig <- function(p, name, w = 8, h = 4.6) {
  ggsave(file.path(out_dir, name), p, width = w, height = h, dpi = 300, bg = "white")
}

# 1. Global UMIC $8.30 Comparison Bar
wb_bar <- wb_lat %>%
  filter(!is.na(pov_830_umic)) %>%
  mutate(
    grup = case_when(
      iso3 == "IDN" ~ "Indonesia",
      iso3 %in% c("WLD", "EAS") ~ "Benchmark Global/Regional",
      TRUE ~ "Negara Pembanding"
    ),
    label_y = paste0(country, " (", year_umic, ")")
  ) %>%
  arrange(pov_830_umic) %>%
  mutate(label_y = factor(label_y, levels = label_y))

p1 <- ggplot(wb_bar, aes(pov_830_umic, label_y, fill = grup)) +
  geom_col(width = 0.72) +
  geom_text(aes(label = sprintf("%.1f%%", pov_830_umic)), hjust = -0.15, size = 3, fontface = "bold", color = "#1F2937") +
  scale_fill_manual(values = c(
    "Indonesia" = "#C83E37",
    "Benchmark Global/Regional" = "#1D4ED8",
    "Negara Pembanding" = "#94A3B8"
  )) +
  scale_x_continuous(limits = c(0, 92), labels = function(x) paste0(x, "%")) +
  labs(x = "Proporsi penduduk di bawah ambang UMIC ($8,30/hari, 2021 PPP)", y = NULL, fill = NULL) +
  theme_acad
save_fig(p1, "01_global_umic_bar.png", 8, 4.8)

# 2. Global Trend 2015-2025
trend_isos <- c("IDN", "WLD", "EAS", "VNM", "CHN", "THA", "MYS")
wb_tr <- wb_pan %>%
  filter(iso3 %in% trend_isos, !is.na(pov_830_umic), year >= 2015, year <= 2025) %>%
  mutate(
    negara = recode(iso3,
      IDN = "Indonesia", WLD = "Dunia", EAS = "Asia Timur & Pasifik",
      VNM = "Vietnam", CHN = "China", THA = "Thailand", MYS = "Malaysia"
    ),
    is_idn = iso3 == "IDN"
  )

p2 <- ggplot(wb_tr, aes(year, pov_830_umic, color = negara, linewidth = is_idn)) +
  geom_line(alpha = 0.92) +
  geom_point(size = 1.9) +
  scale_linewidth_manual(values = c(`TRUE` = 1.35, `FALSE` = 0.75), guide = "none") +
  scale_color_manual(values = c(
    "Indonesia" = "#C83E37", "Dunia" = "#1D4ED8", "Asia Timur & Pasifik" = "#0D9488",
    "Vietnam" = "#D97706", "China" = "#7C3AED", "Thailand" = "#475569", "Malaysia" = "#16A34A"
  )) +
  scale_x_continuous(breaks = seq(2015, 2025, 2)) +
  scale_y_continuous(labels = function(x) paste0(x, "%")) +
  labs(x = "Tahun", y = "Proporsi penduduk < $8,30/hari (%)", color = NULL) +
  theme_acad
save_fig(p2, "02_global_trend_2015_2025.png", 8, 4.4)

# 3. Histogram 6 Variabel
df_long <- df %>%
  select(all_of(core_vars)) %>%
  pivot_longer(everything(), names_to = "var", values_to = "val") %>%
  mutate(var_lbl = factor(var_labels[var], levels = unname(var_labels)))

p3 <- ggplot(df_long, aes(val)) +
  geom_histogram(bins = 20, fill = "#2B5B84", color = "white", linewidth = 0.25) +
  facet_wrap(~ var_lbl, scales = "free", ncol = 3) +
  labs(x = "Nilai indikator", y = "Jumlah kabupaten/kota") +
  theme_acad
save_fig(p3, "03_distribusi_6_variabel.png", 8.5, 4.8)

# 4. Heatmap Korelasi Pearson
cmat <- cor(df[, core_vars])
c_df <- as.data.frame(as.table(cmat)) %>%
  rename(Var1 = Var1, Var2 = Var2, r = Freq) %>%
  mutate(
    V1 = factor(var_labels[as.character(Var1)], levels = rev(unname(var_labels))),
    V2 = factor(var_labels[as.character(Var2)], levels = unname(var_labels))
  )

p4 <- ggplot(c_df, aes(V2, V1, fill = r)) +
  geom_tile(color = "white", linewidth = 0.8) +
  geom_text(aes(label = sprintf("%.2f", r), color = abs(r) > 0.48), size = 3.2, fontface = "bold") +
  scale_color_manual(values = c(`TRUE` = "white", `FALSE` = "#111827"), guide = "none") +
  scale_fill_gradient2(low = "#1D6F8A", mid = "#F8FAFC", high = "#C84B31", midpoint = 0, limits = c(-1, 1)) +
  labs(x = NULL, y = NULL, fill = "Korelasi Pearson (r)") +
  theme_acad +
  theme(axis.text.x = element_text(angle = 25, hjust = 1), panel.grid = element_blank())
save_fig(p4, "04_korelasi_heatmap.png", 7.2, 5.2)

# 5. Boxplot P0 per Kawasan & Tipe
full_df$kawasan_rev <- factor(full_df$kawasan, levels = rev(levels(full_df$kawasan)))
p5 <- ggplot(full_df, aes(p0_miskin, kawasan_rev, fill = tipe)) +
  geom_boxplot(alpha = 0.85, outlier.size = 1.4, linewidth = 0.45) +
  scale_fill_manual(values = c("Kabupaten" = "#2B5B84", "Kota" = "#14B8A6")) +
  scale_x_continuous(labels = function(x) paste0(x, "%")) +
  labs(x = "Persentase penduduk miskin P0 (%)", y = NULL, fill = "Tipe wilayah") +
  theme_acad
save_fig(p5, "05_boxplot_kawasan_tipe.png", 8, 4.5)

# 6. Scatter 5 Indikator vs P0
sc_long <- full_df %>%
  select(p0_miskin, kawasan, all_of(x_vars)) %>%
  pivot_longer(all_of(x_vars), names_to = "var", values_to = "xval") %>%
  mutate(
    r_txt = sapply(var, function(v) sprintf("%s (r = %.3f)", var_labels[v], cor(df[[v]], df$p0_miskin))),
    var_fac = factor(r_txt, levels = sapply(x_vars, function(v) sprintf("%s (r = %.3f)", var_labels[v], cor(df[[v]], df$p0_miskin))))
  )

p6 <- ggplot(sc_long, aes(xval, p0_miskin)) +
  geom_point(aes(color = kawasan), alpha = 0.65, size = 1.35) +
  geom_smooth(method = "lm", se = FALSE, color = "#B91C1C", linetype = "dashed", linewidth = 0.8) +
  facet_wrap(~ var_fac, scales = "free_x", ncol = 3) +
  scale_color_brewer(palette = "Dark2") +
  coord_cartesian(ylim = c(0, 46)) +
  labs(x = "Nilai indikator prediktor", y = "P0 Miskin (%)", color = "Kawasan") +
  theme_acad
save_fig(p6, "06_scatter_5_indikator.png", 8.8, 5.2)

# 7. Perbandingan 5 Model (Test RMSE)
eval5 <- tibble(
  model = c("SVR RBF\n(Terbaik)", "Deep NN\n(5-8-4-1)", "Shallow NN\n(size=3)", "Baseline Linear\n(OLS)", "Null Model\n(Rata-rata Latih)"),
  rmse  = c(4.116, 4.297, 4.362, 4.597, 5.994),
  mae   = c(3.054, 3.179, 3.242, 3.477, 4.691),
  r2    = c(0.523, 0.480, 0.465, 0.405, -0.011),
  grp   = c("Terbaik", "Non-linear", "Non-linear", "Baseline", "Baseline")
) %>%
  mutate(model = factor(model, levels = rev(model)))

p7 <- ggplot(eval5, aes(rmse, model, fill = grp)) +
  geom_col(width = 0.62) +
  geom_text(aes(label = sprintf("%.3f pp (R² = %.3f)", rmse, r2)), hjust = -0.08, size = 3.1, fontface = "bold", color = "#1F2937") +
  scale_fill_manual(values = c("Terbaik" = "#D97706", "Non-linear" = "#0D9488", "Baseline" = "#94A3B8")) +
  scale_x_continuous(limits = c(0, 7.8)) +
  labs(x = "Test RMSE pada data uji berstrata, n = 103 (pp; lebih kecil lebih baik)", y = NULL, fill = NULL) +
  theme_acad
save_fig(p7, "07_perbandingan_model_rmse.png", 8, 4.2)

# 8. Aktual vs Prediksi (Test) & Residual (Test) side by side using facet
test_df <- full_df %>% filter(split == "Test")
p8a <- ggplot(test_df, aes(p0_miskin, pred_svr, color = kawasan)) +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed", color = "#B91C1C", linewidth = 0.8) +
  geom_point(size = 2.1, alpha = 0.85) +
  scale_color_brewer(palette = "Dark2") +
  coord_cartesian(xlim = c(0, 45), ylim = c(0, 45)) +
  labs(x = "P0 Aktual (%)", y = "Prediksi SVR RBF (%)", color = "Kawasan") +
  theme_acad
save_fig(p8a, "08a_aktual_vs_prediksi_svr.png", 6.5, 4.6)

p8b <- ggplot(test_df, aes(pred_svr, residual_svr, color = residual_svr >= 0)) +
  geom_hline(yintercept = 0, color = "#D97706", linewidth = 0.85) +
  geom_point(size = 2.1, alpha = 0.85) +
  scale_color_manual(values = c(`TRUE` = "#C84B31", `FALSE` = "#0D9488"),
                     labels = c(`TRUE` = "Residual positif (aktual > prediksi)", `FALSE` = "Residual negatif (aktual < prediksi)")) +
  labs(x = "Prediksi SVR RBF (%)", y = "Residual: Aktual - Prediksi (pp)", color = NULL) +
  theme_acad
save_fig(p8b, "08b_residual_uji_svr.png", 6.5, 4.6)

# 9. Permutation Feature Importance
imp_df <- tibble(
  label = c("Umur Harapan Hidup (UHH)", "Rata-rata Lama Sekolah (RLS)", "Prevalensi Balita Stunting", "RT Tanpa Akses Air Bersih", "Ketidakcukupan Pangan (PoU)"),
  delta = c(1.225, 0.396, 0.355, 0.192, 0.062),
  share = c(55.0, 17.8, 15.9, 8.6, 2.8)
) %>%
  mutate(label = factor(label, levels = rev(label)), top1 = delta == max(delta))

p9 <- ggplot(imp_df, aes(delta, label, fill = top1)) +
  geom_col(width = 0.62) +
  geom_text(aes(label = sprintf("+%.3f pp (%.1f%%)", delta, share)), hjust = -0.08, size = 3.1, fontface = "bold", color = "#1F2937") +
  scale_fill_manual(values = c(`TRUE` = "#D97706", `FALSE` = "#2B5B84"), guide = "none") +
  scale_x_continuous(limits = c(0, 1.62)) +
  labs(x = "Kenaikan Test RMSE rata-rata atas 50 permutasi (pp)", y = NULL) +
  theme_acad
save_fig(p9, "09_feature_importance.png", 8, 3.8)

# 10 & 11. Peta Choropleth 514 Kab/Kota (P0 Aktual & Residual SVR)
geo <- st_read(file.path(base_dir, "data/raw/fsva_map_2026_level1.json"), quiet = TRUE)
id_col <- intersect(c("kode_fsva", "region_code", "id", "ID", "KODE"), names(geo))[1]
if (!is.null(id_col)) {
  geo$kode_fsva <- sprintf("%06d", as.integer(geo[[id_col]]))
  map_df <- geo %>% left_join(full_df, by = "kode_fsva")

  p10 <- ggplot(map_df) +
    geom_sf(aes(fill = p0_miskin), color = "white", linewidth = 0.06) +
    scale_fill_viridis_c(option = "magma", direction = -1, name = "P0 Aktual (%)", na.value = "#E5E7EB") +
    coord_sf(xlim = c(94.5, 141.5), ylim = c(-11.2, 6.2), expand = FALSE) +
    labs(x = "Bujur", y = "Lintang") +
    theme_bw(base_size = 9) +
    theme(legend.position = "bottom", legend.key.width = unit(1.6, "cm"), panel.grid = element_line(color = "#F1F5F9"))
  save_fig(p10, "10_peta_p0_aktual_514.png", 9.5, 4.4)

  p11 <- ggplot(map_df) +
    geom_sf(aes(fill = residual_svr), color = "white", linewidth = 0.06) +
    scale_fill_gradient2(low = "#0F766E", mid = "#F8FAFC", high = "#B91C1C", midpoint = 0,
                         limits = c(-16, 20), name = "Residual SVR (pp)") +
    coord_sf(xlim = c(94.5, 141.5), ylim = c(-11.2, 6.2), expand = FALSE) +
    labs(x = "Bujur", y = "Lintang") +
    theme_bw(base_size = 9) +
    theme(legend.position = "bottom", legend.key.width = unit(1.6, "cm"), panel.grid = element_line(color = "#F1F5F9"))
  save_fig(p11, "11_peta_residual_svr_514.png", 9.5, 4.4)
  cat("Maps generated cleanly! Joined rows:", sum(!is.na(map_df$p0_miskin)), "/ 514\n")
} else {
  cat("WARNING: id column not found in TopoJSON; columns:", paste(names(geo), collapse = ", "), "\n")
}
cat("DONE generating all figures & summary CSVs!\n")
