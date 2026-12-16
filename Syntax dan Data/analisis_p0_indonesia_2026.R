# Analisis end-to-end kemiskinan multidimensi 514 kabupaten/kota Indonesia 2026.
# Seluruh tabel dicetak ke Console dan seluruh grafik tampil langsung di panel Plots RStudio.
# Cukup buka file ini langsung di RStudio lalu klik Source (tanpa .Rproj dan tanpa setwd()).

required_pkgs <- c("dplyr", "tidyr", "ggplot2", "scales", "kernlab", "nnet", "jsonlite")
missing_pkgs  <- required_pkgs[!vapply(required_pkgs, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing_pkgs) > 0) {
  stop("Paket belum terpasang: ", paste(missing_pkgs, collapse = ", "),
       ". Jalankan source('install_packages.R') sekali terlebih dahulu.")
}

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(ggplot2)
  library(scales)
  library(kernlab)
  library(nnet)
  library(jsonlite)
})

SEED_MAIN          <- 42L
NN_ENSEMBLE_SEEDS  <- c(43L, 44L, 45L, 46L, 47L)
DNN_ENSEMBLE_SEEDS <- c(43L, 44L, 45L)
target             <- "p0_miskin"
features           <- c("rls", "uhh", "stunting", "tanpa_air_bersih", "pou")

detect_base_dir <- function() {
  cmd_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(cmd_arg) > 0) {
    f <- gsub("~\\+~", " ", sub("^--file=", "", cmd_arg[1]))
    return(dirname(normalizePath(f, mustWork = FALSE)))
  }
  ofile <- tryCatch(sys.frame(1)$ofile, error = function(e) NULL)
  if (!is.null(ofile) && nzchar(ofile)) return(dirname(normalizePath(ofile, mustWork = FALSE)))
  if (requireNamespace("rstudioapi", quietly = TRUE) && rstudioapi::isAvailable()) {
    ctx <- tryCatch(rstudioapi::getSourceEditorContext()$path, error = function(e) "")
    if (!is.null(ctx) && nzchar(ctx)) return(dirname(normalizePath(ctx, mustWork = FALSE)))
  }
  getwd()
}
BASE_DIR <- detect_base_dir()

resolve_file <- function(candidates, required = TRUE) {
  pool <- unique(c(file.path(BASE_DIR, candidates), candidates))
  hit <- pool[file.exists(pool)]
  if (length(hit) > 0) return(hit[1])
  if (required) stop("Berkas tidak ditemukan di ", BASE_DIR, ": ", paste(candidates, collapse = " / "))
  NA_character_
}

show_section <- function(title) cat("\n---", title, "---\n")

df <- read.csv(
  resolve_file(c("dataset_kemiskinan_multidimensi_2026_clean.csv",
                 "data/processed/dataset_kemiskinan_multidimensi_2026_clean.csv")),
  stringsAsFactors = FALSE
)

# 1. Konteks global World Bank (2021 PPP)
wb_all    <- read.csv(resolve_file("data/processed/global_poverty_worldbank_all_countries.csv"), stringsAsFactors = FALSE)
wb_latest <- read.csv(resolve_file("data/processed/global_poverty_worldbank_latest.csv"), stringsAsFactors = FALSE)
wb_panel  <- read.csv(resolve_file("data/processed/global_poverty_worldbank_panel_2015_2025.csv"), stringsAsFactors = FALSE)

wb_ranked <- wb_all %>%
  filter(region != "Aggregates", is.finite(pov_830_umic)) %>%
  mutate(rank_global = min_rank(desc(pov_830_umic))) %>%
  arrange(rank_global)
wb_umic   <- wb_ranked %>% filter(grepl("Upper middle", income_level, ignore.case = TRUE)) %>% mutate(rank_umic = row_number())
idn_glob  <- wb_ranked %>% filter(iso3 == "IDN")
idn_umic  <- wb_umic %>% filter(iso3 == "IDN")
pct_lower <- mean(wb_umic$pov_830_umic < idn_umic$pov_830_umic) * 100

show_section("1. Konteks Global World Bank (2021 PPP)")
cat(sprintf("Indonesia UMIC ($8,30): %.1f%% (%s) | #%d/%d dunia | #%d/%d UMIC (%.1f%% lebih rendah)\n\n",
            idn_glob$pov_830_umic, idn_glob$year_umic, idn_glob$rank_global, nrow(wb_ranked),
            idn_umic$rank_umic, nrow(wb_umic), pct_lower))
print(wb_latest %>% select(country, group, year_umic, pov_830_umic, pov_420_lmic, pov_300_extreme, pov_national), row.names = FALSE)

p_global_bar <- wb_latest %>%
  mutate(
    label = paste0(country, " (", year_umic, ")"),
    kategori = case_when(
      iso3 == "IDN" ~ "Indonesia",
      iso3 %in% c("WLD", "EAS") ~ "Benchmark Global/Regional",
      TRUE ~ "Negara Pembanding"
    )
  ) %>%
  ggplot(aes(x = reorder(label, pov_830_umic), y = pov_830_umic, fill = kategori)) +
  geom_col(width = 0.72) +
  geom_text(aes(label = paste0(pov_830_umic, "%")), hjust = -0.15, size = 3.2) +
  coord_flip() +
  scale_y_continuous(limits = c(0, 92), labels = function(x) paste0(x, "%")) +
  scale_fill_manual(values = c("Indonesia" = "#B91C1C", "Benchmark Global/Regional" = "#1D4ED8", "Negara Pembanding" = "#94A3B8")) +
  labs(title = "Proporsi Penduduk di Bawah Ambang UMIC ($8,30/hari, 2021 PPP)", x = NULL, y = "Persentase (%)", fill = NULL) +
  theme_minimal(base_size = 11) + theme(legend.position = "bottom")
print(p_global_bar)

p_global_trend <- wb_panel %>%
  filter(!is.na(pov_830_umic)) %>%
  ggplot(aes(x = year, y = pov_830_umic, color = country, group = country)) +
  geom_line(linewidth = 0.9) + geom_point(size = 1.8) +
  scale_y_continuous(limits = c(0, 88), labels = function(x) paste0(x, "%")) +
  labs(title = "Tren Kemiskinan Ambang UMIC ($8,30/hari, 2021 PPP) 2015-2025", x = "Tahun", y = "Proporsi < $8,30 (%)", color = NULL) +
  theme_minimal(base_size = 11) + theme(legend.position = "bottom")
print(p_global_trend)

# 2. Audit kualitas data, pencilan IQR, deskriptif, korelasi, dan VIF
show_section("2. Audit Kualitas Data & Validasi Silang BPS vs FSVA")
stopifnot(nrow(df) == 514L)
n_missing <- sum(is.na(df[, c(target, features)]))
dup_bps   <- sum(duplicated(df$kode_bps))
dup_fsva  <- sum(duplicated(df$kode_fsva))
dup_nama  <- sum(duplicated(paste(df$provinsi, df$kab_kota, sep = " - ")))
out_range <- sum(sapply(df[, c("p0_miskin", "stunting", "tanpa_air_bersih", "pou")], function(v) sum(v < 0 | v > 100))) +
  sum(df$rls <= 0 | df$rls > 20) + sum(df$uhh < 40 | df$uhh > 90)
stopifnot(n_missing == 0L, dup_bps == 0L, dup_fsva == 0L, dup_nama == 0L, out_range == 0L)

master_path <- resolve_file("data/processed/master_bps_fsva_2026_full.csv", required = FALSE)
cross_val_r <- NA_real_
if (!is.na(master_path)) {
  df_master <- read.csv(master_path, stringsAsFactors = FALSE)
  if ("fsva_miskin" %in% names(df_master)) cross_val_r <- cor(df_master$p0_miskin, df_master$fsva_miskin, use = "complete.obs")
}
cat(sprintf("Observasi: %d | Missing: %d | Duplikat: 0 | Luar rentang: 0 | Korelasi BPS-FSVA: %.4f\n",
            nrow(df), n_missing, cross_val_r))

# Pencilan 1,5 x IQR dipertahankan karena merepresentasikan kantong kemiskinan ekstrem riil, bukan galat entri
audit_iqr <- do.call(rbind, lapply(c(target, features), function(v) {
  x <- df[[v]]; q <- quantile(x, c(0.25, 0.75)); iqr <- q[2] - q[1]
  lo <- q[1] - 1.5 * iqr; hi <- q[2] + 1.5 * iqr
  data.frame(variabel = v, batas_bawah = round(lo, 2), batas_atas = round(hi, 2),
             pencilan_bawah = sum(x < lo), pencilan_atas = sum(x > hi),
             total = sum(x < lo | x > hi), stringsAsFactors = FALSE)
}))
cat("\nAudit Pencilan (1,5 x IQR):\n")
print(audit_iqr, row.names = FALSE)

vif_vals <- sapply(features, function(col) {
  f <- as.formula(paste(col, "~", paste(setdiff(features, col), collapse = " + ")))
  1 / (1 - summary(lm(f, data = df))$r.squared)
})
desc_tbl <- do.call(rbind, lapply(c(target, features), function(v) {
  x <- df[[v]]
  data.frame(variabel = v, mean = round(mean(x), 2), sd = round(sd(x), 2),
             min = round(min(x), 2), q1 = round(as.numeric(quantile(x, 0.25)), 2),
             median = round(median(x), 2), q3 = round(as.numeric(quantile(x, 0.75)), 2),
             max = round(max(x), 2), skew = round(mean(((x - mean(x)) / sd(x))^3), 2),
             r_p0 = round(cor(x, df[[target]]), 3),
             vif = ifelse(v %in% features, round(vif_vals[v], 2), NA_real_), stringsAsFactors = FALSE)
}))
show_section("3. Statistik Deskriptif, Korelasi, VIF, & Ketimpangan Wilayah")
print(desc_tbl, row.names = FALSE)

cor_mat <- round(cor(df[, c(target, features)]), 3)
cat("\nMatriks Korelasi Pearson (6x6):\n")
print(cor_mat)

cat("\nKontras Kabupaten vs Kota:\n")
print(as.data.frame(df %>% group_by(tipe) %>% summarise(n = n(), mean_p0 = round(mean(p0_miskin), 2), median_p0 = round(median(p0_miskin), 2), .groups = "drop")), row.names = FALSE)

cat("\nTop 5 Provinsi dengan Rentang Ketimpangan P0 Terlebar:\n")
rekap_prov <- df %>% group_by(provinsi) %>% summarise(
  n = n(), mean_p0 = round(mean(p0_miskin), 2), min_p0 = round(min(p0_miskin), 2),
  max_p0 = round(max(p0_miskin), 2), rentang_pp = round(max(p0_miskin) - min(p0_miskin), 2), .groups = "drop"
) %>% arrange(desc(rentang_pp))
print(as.data.frame(head(rekap_prov, 5)), row.names = FALSE)

var_labels <- c(p0_miskin = "P0 Miskin (%)", rls = "Lama Sekolah (thn)", uhh = "Harapan Hidup (thn)",
                stunting = "Stunting (%)", tanpa_air_bersih = "Tanpa Air Bersih (%)", pou = "PoU (%)")

p_hist <- df %>%
  select(all_of(c(target, features))) %>%
  pivot_longer(everything(), names_to = "var", values_to = "val") %>%
  mutate(var = factor(var_labels[var], levels = unname(var_labels))) %>%
  ggplot(aes(x = val)) +
  geom_histogram(bins = 24, fill = "#1E3A5F", color = "white", linewidth = 0.2) +
  facet_wrap(~var, scales = "free", ncol = 3) +
  labs(title = "Sebaran Histogram Enam Variabel Kemiskinan Multidimensi (n = 514)", x = "Nilai", y = "Jumlah Kab/Kota") +
  theme_minimal(base_size = 10)
print(p_hist)

cor_df <- as.data.frame(as.table(cor_mat))
names(cor_df) <- c("v1", "v2", "r")
cor_df$v1 <- factor(var_labels[as.character(cor_df$v1)], levels = rev(unname(var_labels)))
cor_df$v2 <- factor(var_labels[as.character(cor_df$v2)], levels = unname(var_labels))
p_heat <- ggplot(cor_df, aes(x = v2, y = v1, fill = r)) +
  geom_tile(color = "white", linewidth = 0.6) +
  geom_text(aes(label = sprintf("%.2f", r)), size = 3.2) +
  scale_fill_gradient2(low = "#1D4E89", mid = "#F8FAFC", high = "#B91C1C", midpoint = 0, limits = c(-1, 1)) +
  labs(title = "Heatmap Korelasi Pearson Enam Variabel Inti", x = NULL, y = NULL, fill = "r") +
  theme_minimal(base_size = 10) + theme(axis.text.x = element_text(angle = 30, hjust = 1))
print(p_heat)

p_box <- df %>%
  mutate(kawasan = reorder(kawasan, p0_miskin, FUN = median)) %>%
  ggplot(aes(x = kawasan, y = p0_miskin, fill = tipe)) +
  geom_boxplot(outlier.size = 1.2, alpha = 0.85) + coord_flip() +
  scale_fill_manual(values = c("Kabupaten" = "#1E3A5F", "Kota" = "#0D9488")) +
  labs(title = "Sebaran P0 Menurut Enam Kawasan dan Tipe Wilayah", x = NULL, y = "P0 Miskin (%)", fill = "Tipe") +
  theme_minimal(base_size = 10) + theme(legend.position = "bottom")
print(p_box)

p_scat <- df %>%
  select(p0_miskin, kawasan, all_of(features)) %>%
  pivot_longer(all_of(features), names_to = "var", values_to = "x") %>%
  mutate(var = factor(var_labels[var], levels = unname(var_labels[features]))) %>%
  ggplot(aes(x = x, y = p0_miskin, color = kawasan)) +
  geom_point(alpha = 0.65, size = 1.4) +
  geom_smooth(aes(group = 1), method = "lm", se = FALSE, color = "#991B1B", linetype = "dashed", linewidth = 0.7) +
  facet_wrap(~var, scales = "free_x", ncol = 3) +
  labs(title = "Hubungan Lima Indikator Multidimensi terhadap P0 (n = 514)", x = "Nilai Indikator", y = "P0 Miskin (%)", color = "Kawasan") +
  theme_minimal(base_size = 10) + theme(legend.position = "bottom")
print(p_scat)

# 3. Split berstrata 6 kawasan 80:20 dan 5-Fold Stratified CV
set.seed(SEED_MAIN)
train_idx <- unlist(lapply(split(seq_len(nrow(df)), df$kawasan), function(idx) {
  sample(idx, size = round(0.8 * length(idx)))
}))
train_df <- df[train_idx, ]
test_df  <- df[-train_idx, ]
stopifnot(nrow(train_df) == 411L, nrow(test_df) == 103L)

show_section("4. Pembagian Data Berstrata 80:20 (411 Latih, 103 Uji)")
split_kawasan <- df %>%
  mutate(partisi = ifelse(seq_len(nrow(df)) %in% train_idx, "latih", "uji")) %>%
  group_by(kawasan, partisi) %>%
  summarise(n = n(), mean_p0 = round(mean(p0_miskin), 2), .groups = "drop") %>%
  pivot_wider(names_from = partisi, values_from = c(n, mean_p0)) %>%
  mutate(total = n_latih + n_uji) %>% arrange(desc(total))
print(as.data.frame(split_kawasan), row.names = FALSE)

set.seed(SEED_MAIN)
fold_id <- integer(nrow(train_df))
for (idx in split(seq_len(nrow(train_df)), train_df$kawasan)) {
  fold_id[idx] <- sample(rep(1:5, length.out = length(idx)))
}

# Parameter mean dan SD selalu dihitung hanya dari partisi latih untuk mencegah kebocoran data
scale_pair <- function(x_tr, x_te) {
  mu <- colMeans(x_tr); sd <- apply(x_tr, 2, sd)
  list(tr = as.matrix(scale(x_tr, center = mu, scale = sd)),
       te = as.matrix(scale(x_te, center = mu, scale = sd)), mu = mu, sd = sd)
}

calc_metrics <- function(y_true, y_pred) {
  err <- y_true - y_pred
  c(RMSE = sqrt(mean(err^2)), MAE = mean(abs(err)),
    R2 = 1 - sum(err^2) / sum((y_true - mean(y_true))^2),
    MAPE = mean(abs(err / y_true)) * 100)
}

fit_predict_nn <- function(x_tr, y_tr, x_te, size, decay, seeds = NN_ENSEMBLE_SEEDS) {
  y_max <- max(y_tr)
  rowMeans(sapply(seeds, function(s) {
    set.seed(s)
    m <- nnet(x = x_tr, y = y_tr / y_max, size = size, decay = decay, linout = TRUE, trace = FALSE, maxit = 500)
    as.numeric(predict(m, x_te)) * y_max
  }))
}

# Deep NN matriks murni (Xavier uniform, tanh, L2, full-batch Adam) mengikuti Modul Praktikum 6
fit_dnn <- function(x_tr, y_tr, hidden = c(8L, 4L), lambda = 0.01, epochs = 300L, lr = 0.01, seed = 42L) {
  x <- as.matrix(x_tr); my <- mean(y_tr); sy <- sd(y_tr)
  y <- matrix((y_tr - my) / sy, ncol = 1)
  dims <- c(ncol(x), as.integer(hidden), 1L); L <- length(dims) - 1L; n <- nrow(x)
  set.seed(seed)
  W <- lapply(seq_len(L), function(l) {
    lim <- sqrt(6 / (dims[l] + dims[l + 1]))
    matrix(runif(dims[l] * dims[l + 1], -lim, lim), dims[l], dims[l + 1])
  })
  b <- lapply(seq_len(L), function(l) matrix(0, 1, dims[l + 1]))
  mW <- vW <- lapply(W, function(z) z * 0); mb <- vb <- lapply(b, function(z) z * 0)
  b1 <- 0.9; b2 <- 0.999; eps <- 1e-8
  for (tt in seq_len(epochs)) {
    A <- vector("list", L + 1L); A[[1]] <- x
    for (l in seq_len(L)) {
      z <- sweep(A[[l]] %*% W[[l]], 2, as.numeric(b[[l]]), "+")
      A[[l + 1L]] <- if (l < L) tanh(z) else z
    }
    delta <- 2 * (A[[L + 1L]] - y) / n
    gW <- gb <- vector("list", L)
    for (l in rev(seq_len(L))) {
      gW[[l]] <- crossprod(A[[l]], delta) + 2 * lambda * W[[l]]
      gb[[l]] <- matrix(colSums(delta), nrow = 1)
      if (l > 1L) delta <- (delta %*% t(W[[l]])) * (1 - A[[l]]^2)
    }
    for (l in seq_len(L)) {
      mW[[l]] <- b1 * mW[[l]] + (1 - b1) * gW[[l]]; vW[[l]] <- b2 * vW[[l]] + (1 - b2) * gW[[l]]^2
      mb[[l]] <- b1 * mb[[l]] + (1 - b1) * gb[[l]]; vb[[l]] <- b2 * vb[[l]] + (1 - b2) * gb[[l]]^2
      W[[l]]  <- W[[l]] - lr * (mW[[l]] / (1 - b1^tt)) / (sqrt(vW[[l]] / (1 - b2^tt)) + eps)
      b[[l]]  <- b[[l]] - lr * (mb[[l]] / (1 - b1^tt)) / (sqrt(vb[[l]] / (1 - b2^tt)) + eps)
    }
  }
  list(W = W, b = b, my = my, sy = sy)
}

pred_dnn <- function(obj, x_te) {
  a <- as.matrix(x_te)
  for (l in seq_along(obj$W)) {
    a <- sweep(a %*% obj$W[[l]], 2, as.numeric(obj$b[[l]]), "+")
    if (l < length(obj$W)) a <- tanh(a)
  }
  as.numeric(a) * obj$sy + obj$my
}

fit_predict_dnn <- function(x_tr, y_tr, x_te, hidden, lambda, epochs, seeds = DNN_ENSEMBLE_SEEDS) {
  rowMeans(sapply(seeds, function(s) pred_dnn(fit_dnn(x_tr, y_tr, hidden, lambda, epochs, 0.01, s), x_te)))
}

# 4. Hyperparameter tuning 5-Fold Stratified CV dan uji batas grid SVR
eval_svr_oof <- function(kernel, C, eps, sigma = NA_real_) {
  oof <- numeric(nrow(train_df))
  for (f in 1:5) {
    tr_i <- which(fold_id != f); va_i <- which(fold_id == f)
    sc <- scale_pair(train_df[tr_i, features], train_df[va_i, features])
    kp <- if (kernel == "rbfdot") list(sigma = sigma) else list()
    set.seed(SEED_MAIN)
    mod <- suppressMessages(ksvm(x = sc$tr, y = train_df[[target]][tr_i], type = "eps-svr",
                                 kernel = kernel, kpar = kp, C = C, epsilon = eps, scaled = FALSE))
    oof[va_i] <- as.numeric(predict(mod, sc$te))
  }
  oof
}

svr_grid <- bind_rows(
  expand.grid(kernel = "rbfdot", C = c(1, 5, 10, 25), eps = c(0.05, 0.1, 0.2), sigma = c(0.05, 0.1, 0.2, 0.5), stringsAsFactors = FALSE),
  expand.grid(kernel = "vanilladot", C = c(1, 5, 10, 25), eps = c(0.05, 0.1, 0.2), sigma = NA_real_, stringsAsFactors = FALSE)
)
svr_cv <- do.call(rbind, lapply(seq_len(nrow(svr_grid)), function(i) {
  oof <- eval_svr_oof(svr_grid$kernel[i], svr_grid$C[i], svr_grid$eps[i], svr_grid$sigma[i])
  cbind(svr_grid[i, ], as.data.frame(t(calc_metrics(train_df[[target]], oof))))
})) %>% arrange(RMSE)
best_svr_rbf <- svr_cv %>% filter(kernel == "rbfdot") %>% slice(1)
best_svr_lin <- svr_cv %>% filter(kernel == "vanilladot") %>% slice(1)

# Pengecekan di luar tepi grid SVR karena sigma optimal (0,05) berada di batas bawah grid awal
boundary_grid <- data.frame(C = 5, eps = c(0.20, 0.20, 0.20, 0.30), sigma = c(0.05, 0.02, 0.01, 0.05))
boundary_res <- do.call(rbind, lapply(seq_len(nrow(boundary_grid)), function(i) {
  oof <- eval_svr_oof("rbfdot", boundary_grid$C[i], boundary_grid$eps[i], boundary_grid$sigma[i])
  cbind(boundary_grid[i, ], oof_rmse = round(calc_metrics(train_df[[target]], oof)["RMSE"], 3))
}))

nn_grid <- expand.grid(size = c(3, 5, 8, 12), decay = c(0.01, 0.05, 0.1, 0.5))
nn_cv <- do.call(rbind, lapply(seq_len(nrow(nn_grid)), function(i) {
  oof <- numeric(nrow(train_df))
  for (f in 1:5) {
    tr_i <- which(fold_id != f); va_i <- which(fold_id == f)
    sc <- scale_pair(train_df[tr_i, features], train_df[va_i, features])
    oof[va_i] <- fit_predict_nn(sc$tr, train_df[[target]][tr_i], sc$te, nn_grid$size[i], nn_grid$decay[i])
  }
  cbind(nn_grid[i, ], as.data.frame(t(calc_metrics(train_df[[target]], oof))))
})) %>% arrange(RMSE)
best_nn <- nn_cv %>% slice(1)

dnn_archs <- list("5-8-4-1" = c(8L, 4L), "5-8-4-2-1" = c(8L, 4L, 2L))
dnn_grid  <- expand.grid(arch = names(dnn_archs), lambda = c(0.001, 0.01), epochs = c(300L, 600L), stringsAsFactors = FALSE)
dnn_cv <- do.call(rbind, lapply(seq_len(nrow(dnn_grid)), function(i) {
  oof <- numeric(nrow(train_df))
  for (f in 1:5) {
    tr_i <- which(fold_id != f); va_i <- which(fold_id == f)
    sc <- scale_pair(train_df[tr_i, features], train_df[va_i, features])
    oof[va_i] <- fit_predict_dnn(sc$tr, train_df[[target]][tr_i], sc$te,
                                 dnn_archs[[dnn_grid$arch[i]]], dnn_grid$lambda[i], dnn_grid$epochs[i])
  }
  cbind(dnn_grid[i, ], as.data.frame(t(calc_metrics(train_df[[target]], oof))))
})) %>% arrange(RMSE)
best_dnn <- dnn_cv %>% slice(1)

# Stabilitas per lipatan (mean of fold RMSE berbeda tipis dari pooled OOF karena ketaksamaan Jensen)
oof_best_svr <- eval_svr_oof("rbfdot", best_svr_rbf$C, best_svr_rbf$eps, best_svr_rbf$sigma)
oof_best_nn  <- numeric(nrow(train_df))
oof_best_dnn <- numeric(nrow(train_df))
for (f in 1:5) {
  tr_i <- which(fold_id != f); va_i <- which(fold_id == f)
  sc <- scale_pair(train_df[tr_i, features], train_df[va_i, features])
  oof_best_nn[va_i]  <- fit_predict_nn(sc$tr, train_df[[target]][tr_i], sc$te, best_nn$size, best_nn$decay)
  oof_best_dnn[va_i] <- fit_predict_dnn(sc$tr, train_df[[target]][tr_i], sc$te,
                                        dnn_archs[[best_dnn$arch]], best_dnn$lambda, best_dnn$epochs)
}
cv_folds_tbl <- do.call(rbind, lapply(1:5, function(f) {
  idx <- which(fold_id == f); yv <- train_df[[target]][idx]
  m_s <- calc_metrics(yv, oof_best_svr[idx]); m_n <- calc_metrics(yv, oof_best_nn[idx]); m_d <- calc_metrics(yv, oof_best_dnn[idx])
  data.frame(fold = f, n_val = length(idx),
             svr_rmse = round(m_s["RMSE"], 3), svr_r2 = round(m_s["R2"], 3),
             nn_rmse = round(m_n["RMSE"], 3), nn_r2 = round(m_n["R2"], 3),
             dnn_rmse = round(m_d["RMSE"], 3), dnn_r2 = round(m_d["R2"], 3))
}))

show_section("5. Hasil Tuning 5-Fold CV, Stabilitas Lipatan, & Uji Batas Grid SVR")
cat("Top 6 SVR (dari 60 kombinasi):\n")
print(head(svr_cv %>% mutate(across(c(RMSE, MAE, R2), ~round(., 3))), 6), row.names = FALSE)
cat("\nUji Batas Grid SVR:\n")
print(boundary_res, row.names = FALSE)
cat("\nTop 3 Shallow NN (dari 16 kombinasi):\n")
print(head(nn_cv %>% mutate(across(c(RMSE, MAE, R2), ~round(., 3))), 3), row.names = FALSE)
cat("\nTop 4 Deep NN (dari 8 kombinasi):\n")
print(head(dnn_cv %>% mutate(across(c(RMSE, MAE, R2), ~round(., 3))), 4), row.names = FALSE)
cat("\nStabilitas 5 Lipatan CV:\n")
print(cv_folds_tbl, row.names = FALSE)

# 5. Evaluasi final 6 konfigurasi model pada data uji (n = 103), Bootstrap CI, & Wilcoxon
sc_all <- scale_pair(train_df[, features], test_df[, features])
y_tr   <- train_df[[target]]; y_te <- test_df[[target]]

set.seed(SEED_MAIN)
mod_svr_rbf <- suppressMessages(ksvm(x = sc_all$tr, y = y_tr, type = "eps-svr", kernel = "rbfdot",
                                     kpar = list(sigma = best_svr_rbf$sigma), C = best_svr_rbf$C,
                                     epsilon = best_svr_rbf$eps, scaled = FALSE))
set.seed(SEED_MAIN)
mod_svr_lin <- suppressMessages(ksvm(x = sc_all$tr, y = y_tr, type = "eps-svr", kernel = "vanilladot",
                                     C = best_svr_lin$C, epsilon = best_svr_lin$eps, scaled = FALSE))
mod_ols <- lm(p0_miskin ~ rls + uhh + stunting + tanpa_air_bersih + pou, data = train_df)

preds_test <- list(
  "SVR RBF"    = as.numeric(predict(mod_svr_rbf, sc_all$te)),
  "Deep NN"    = fit_predict_dnn(sc_all$tr, y_tr, sc_all$te, dnn_archs[[best_dnn$arch]], best_dnn$lambda, best_dnn$epochs),
  "Shallow NN" = fit_predict_nn(sc_all$tr, y_tr, sc_all$te, best_nn$size, best_nn$decay),
  "SVR Linear" = as.numeric(predict(mod_svr_lin, sc_all$te)),
  "OLS"        = as.numeric(predict(mod_ols, newdata = test_df)),
  "Null Model" = rep(mean(y_tr), length(y_te))
)
cv_ref_rmse <- c(best_svr_rbf$RMSE, best_dnn$RMSE, best_nn$RMSE, best_svr_lin$RMSE, NA, NA)
cv_ref_r2   <- c(best_svr_rbf$R2,   best_dnn$R2,   best_nn$R2,   best_svr_lin$R2,   NA, NA)

set.seed(SEED_MAIN)
boot_idx <- replicate(1000, sample(seq_along(y_te), replace = TRUE))
ae_svr <- abs(y_te - preds_test[["SVR RBF"]])
eval_tbl <- do.call(rbind, lapply(seq_along(preds_test), function(i) {
  nm <- names(preds_test)[i]; pr <- preds_test[[i]]; m <- calc_metrics(y_te, pr)
  bs <- apply(boot_idx, 2, function(j) sqrt(mean((y_te[j] - pr[j])^2)))
  ci <- as.numeric(quantile(bs, c(0.025, 0.975)))
  wp <- if (nm == "SVR RBF") NA_real_ else wilcox.test(ae_svr, abs(y_te - pr), paired = TRUE, alternative = "less")$p.value
  data.frame(model = nm, cv_rmse = round(cv_ref_rmse[i], 3), cv_r2 = round(cv_ref_r2[i], 3),
             test_rmse = round(m["RMSE"], 3), ci95_low = round(ci[1], 3), ci95_high = round(ci[2], 3),
             test_mae = round(m["MAE"], 3), test_r2 = round(m["R2"], 3), test_mape = round(m["MAPE"], 2),
             wilcoxon_p = ifelse(is.na(wp), NA_real_, round(wp, 5)),
             out_of_0_100 = sum(pr < 0 | pr > 100), stringsAsFactors = FALSE)
})) %>% arrange(test_rmse)

stopifnot(eval_tbl$model[1] == "SVR RBF", eval_tbl$out_of_0_100[1] == 0L)

# Interval kepercayaan 95% untuk selisih RMSE (model - SVR RBF): paired & cluster provinsi (B = 1000)
set.seed(SEED_MAIN)
prov_u <- unique(test_df$provinsi)
prov_rows <- split(seq_len(nrow(test_df)), test_df$provinsi)
boot_prov_idx <- lapply(seq_len(1000), function(b) unlist(prov_rows[sample(prov_u, length(prov_u), replace = TRUE)], use.names = FALSE))
pr_svr_te <- preds_test[["SVR RBF"]]
diff_rmse_tbl <- do.call(rbind, lapply(names(preds_test)[-1], function(nm) {
  pr <- preds_test[[nm]]
  d_obs <- sqrt(mean((y_te - pr)^2)) - sqrt(mean((y_te - pr_svr_te)^2))
  d_pair <- apply(boot_idx, 2, function(j) sqrt(mean((y_te[j] - pr[j])^2)) - sqrt(mean((y_te[j] - pr_svr_te[j])^2)))
  d_clus <- vapply(boot_prov_idx, function(j) sqrt(mean((y_te[j] - pr[j])^2)) - sqrt(mean((y_te[j] - pr_svr_te[j])^2)), numeric(1))
  q_p <- as.numeric(quantile(d_pair, c(0.025, 0.975)))
  q_c <- as.numeric(quantile(d_clus, c(0.025, 0.975)))
  data.frame(pembanding = nm, delta_rmse = round(d_obs, 3),
             paired_ci_lo = round(q_p[1], 3), paired_ci_hi = round(q_p[2], 3),
             cluster_ci_lo = round(q_c[1], 3), cluster_ci_hi = round(q_c[2], 3),
             stringsAsFactors = FALSE)
}))

# Validasi silang blok spasial: Leave-One-Province-Out CV (38 provinsi, Roberts et al., 2017)
provs_all <- unique(df$provinsi)
lopo_preds <- setNames(replicate(6, numeric(nrow(df)), simplify = FALSE), names(preds_test))
for (pv in provs_all) {
  tr_i <- which(df$provinsi != pv); va_i <- which(df$provinsi == pv)
  sc_p <- scale_pair(df[tr_i, features], df[va_i, features])
  y_p_tr <- df[[target]][tr_i]
  set.seed(SEED_MAIN)
  m_rbf <- suppressMessages(ksvm(x = sc_p$tr, y = y_p_tr, type = "eps-svr", kernel = "rbfdot",
                                 kpar = list(sigma = best_svr_rbf$sigma), C = best_svr_rbf$C,
                                 epsilon = best_svr_rbf$eps, scaled = FALSE))
  set.seed(SEED_MAIN)
  m_lin <- suppressMessages(ksvm(x = sc_p$tr, y = y_p_tr, type = "eps-svr", kernel = "vanilladot",
                                 C = best_svr_lin$C, epsilon = best_svr_lin$eps, scaled = FALSE))
  m_ols_p <- lm(p0_miskin ~ rls + uhh + stunting + tanpa_air_bersih + pou, data = df[tr_i, ])
  lopo_preds[["SVR RBF"]][va_i]    <- as.numeric(predict(m_rbf, sc_p$te))
  lopo_preds[["Deep NN"]][va_i]    <- fit_predict_dnn(sc_p$tr, y_p_tr, sc_p$te, dnn_archs[[best_dnn$arch]], best_dnn$lambda, best_dnn$epochs)
  lopo_preds[["Shallow NN"]][va_i] <- fit_predict_nn(sc_p$tr, y_p_tr, sc_p$te, best_nn$size, best_nn$decay)
  lopo_preds[["SVR Linear"]][va_i] <- as.numeric(predict(m_lin, sc_p$te))
  lopo_preds[["OLS"]][va_i]        <- as.numeric(predict(m_ols_p, newdata = df[va_i, ]))
  lopo_preds[["Null Model"]][va_i] <- rep(mean(y_p_tr), length(va_i))
}
lopo_tbl <- do.call(rbind, lapply(names(lopo_preds), function(nm) {
  m <- calc_metrics(df[[target]], lopo_preds[[nm]])
  data.frame(model = nm, lopo_rmse = round(m["RMSE"], 3), lopo_mae = round(m["MAE"], 3),
             lopo_r2 = round(m["R2"], 3), stringsAsFactors = FALSE)
})) %>% arrange(lopo_rmse)

show_section("6. Evaluasi Final 6 Konfigurasi Model (Data Uji n = 103) & LOPO-CV 38 Provinsi")
print(eval_tbl, row.names = FALSE)
cat("\n95% Bootstrap CI Selisih RMSE (Model - SVR RBF; positif = SVR RBF lebih rendah):\n")
print(diff_rmse_tbl, row.names = FALSE)
cat("\nValidasi Silang Blok Spasial (Leave-One-Province-Out CV, 38 Provinsi, n = 514):\n")
print(lopo_tbl, row.names = FALSE)

# Interval Prediksi 90% Split Conformal (dikalibrasi murni pada residual OOF latih n = 411)
abs_oof_svr <- abs(y_tr - oof_best_svr)
q90_conf <- as.numeric(quantile(abs_oof_svr, probs = ceiling((length(abs_oof_svr) + 1) * 0.90) / length(abs_oof_svr), type = 1))
cov90_test <- mean(abs(y_te - preds_test[["SVR RBF"]]) <= q90_conf) * 100
cat(sprintf("\nInterval Prediksi 90%% Split Conformal SVR RBF: +/- %.3f pp (cakupan empiris uji n = 103: %.1f%%)\n", q90_conf, cov90_test))

p_eval <- eval_tbl %>%
  mutate(grup = ifelse(model == "SVR RBF", "Terendah", ifelse(model %in% c("OLS", "Null Model", "SVR Linear"), "Linear/Baseline", "Non-linear"))) %>%
  ggplot(aes(x = reorder(model, -test_rmse), y = test_rmse, fill = grup)) +
  geom_col(width = 0.65) +
  geom_errorbar(aes(ymin = ci95_low, ymax = ci95_high), width = 0.2, color = "#334155") +
  geom_text(aes(label = sprintf("%.3f pp (R2=%.3f)", test_rmse, test_r2)), hjust = -0.1, size = 3.1) +
  coord_flip() + scale_y_continuous(limits = c(0, 8.2)) +
  scale_fill_manual(values = c("Terendah" = "#C2410C", "Non-linear" = "#0F766E", "Linear/Baseline" = "#64748B")) +
  labs(title = "Perbandingan Test RMSE Enam Model + 95% Bootstrap CI (n = 103)", x = NULL, y = "Test RMSE (pp)", fill = NULL) +
  theme_minimal(base_size = 11) + theme(legend.position = "bottom")
print(p_eval)

diag_df <- test_df %>% mutate(pred = preds_test[["SVR RBF"]], res = p0_miskin - pred)
p_avp <- ggplot(diag_df, aes(x = p0_miskin, y = pred, color = kawasan)) +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed", color = "#475569") +
  geom_point(size = 2, alpha = 0.85) +
  labs(title = "Aktual vs Prediksi SVR RBF pada Data Uji (n = 103)", x = "P0 Aktual (%)", y = "Prediksi SVR RBF (%)", color = "Kawasan") +
  theme_minimal(base_size = 10) + theme(legend.position = "bottom")
print(p_avp)

p_res <- ggplot(diag_df, aes(x = pred, y = res, color = res > 0)) +
  geom_hline(yintercept = 0, color = "#B45309", linewidth = 0.7) +
  geom_point(size = 2, alpha = 0.85) +
  scale_color_manual(values = c("FALSE" = "#0F766E", "TRUE" = "#B91C1C"), labels = c("Aktual < Prediksi", "Aktual > Prediksi")) +
  labs(title = "Sebaran Residual SVR RBF terhadap Prediksi (Data Uji n = 103)", x = "Prediksi SVR RBF (%)", y = "Residual: Aktual - Prediksi (pp)", color = NULL) +
  theme_minimal(base_size = 10) + theme(legend.position = "bottom")
print(p_res)

# 6. Permutation Feature Importance (50 permutasi pada data uji SVR RBF)
set.seed(SEED_MAIN)
rmse_base <- sqrt(mean((y_te - preds_test[["SVR RBF"]])^2))
imp_delta <- sapply(features, function(v) {
  mean(replicate(50, {
    xp <- sc_all$te; xp[, v] <- sample(xp[, v])
    sqrt(mean((y_te - as.numeric(predict(mod_svr_rbf, xp)))^2))
  })) - rmse_base
})
imp_tbl <- data.frame(
  indikator = features, rmse_acak = round(rmse_base + imp_delta, 3),
  delta_rmse = round(imp_delta, 3), pangsa_pct = round(100 * imp_delta / sum(imp_delta), 1),
  r_p0 = round(sapply(features, function(v) cor(df[[v]], df[[target]])), 3),
  beta_ols = round(as.numeric(coef(mod_ols)[features]), 3), stringsAsFactors = FALSE
) %>% arrange(desc(delta_rmse))

show_section("7. Permutation Feature Importance (50 Permutasi) & Koefisien OLS")
print(imp_tbl, row.names = FALSE)

p_imp <- imp_tbl %>%
  mutate(label = var_labels[indikator]) %>%
  ggplot(aes(x = reorder(label, delta_rmse), y = delta_rmse, fill = delta_rmse == max(delta_rmse))) +
  geom_col(width = 0.65, show.legend = FALSE) +
  geom_text(aes(label = sprintf("+%.3f pp (%.1f%%)", delta_rmse, pangsa_pct)), hjust = -0.1, size = 3.2) +
  coord_flip() + scale_y_continuous(limits = c(0, max(imp_tbl$delta_rmse) * 1.35)) +
  scale_fill_manual(values = c("FALSE" = "#1E3A5F", "TRUE" = "#C2410C")) +
  labs(title = "Permutation Feature Importance pada SVR RBF (50 Permutasi)", x = NULL, y = "Kenaikan Test RMSE (pp)") +
  theme_minimal(base_size = 11)
print(p_imp)

# 7. Residual 514 wilayah (penuh & 100% out-of-sample OOF+Uji), rekap 6 kawasan, & Top-5 anomali
X_all_sc <- as.matrix(scale(df[, features], center = sc_all$mu, scale = sc_all$sd))
pred_oos_vec <- numeric(nrow(df))
pred_oos_vec[train_idx]  <- oof_best_svr
pred_oos_vec[-train_idx] <- preds_test[["SVR RBF"]]

df_out <- df %>% mutate(
  partisi      = ifelse(seq_len(nrow(df)) %in% train_idx, "Latih (OOF)", "Uji"),
  pred_svr_rbf = round(as.numeric(predict(mod_svr_rbf, X_all_sc)), 3),
  residual_svr = round(p0_miskin - pred_svr_rbf, 3),
  pred_oos     = round(pred_oos_vec, 3),
  residual_oos = round(p0_miskin - pred_oos_vec, 3)
)
rekap_kawasan <- df_out %>% group_by(kawasan) %>% summarise(
  n = n(), mean_p0 = round(mean(p0_miskin), 2), median_p0 = round(median(p0_miskin), 2),
  mean_pred = round(mean(pred_svr_rbf), 2), mean_res = round(mean(residual_svr), 2),
  mean_uhh = round(mean(uhh), 2), mean_rls = round(mean(rls), 2),
  mean_stunt = round(mean(stunting), 2), .groups = "drop"
) %>% arrange(desc(mean_p0))

top10_anomali_oos <- bind_rows(
  df_out %>% arrange(desc(residual_oos)) %>% slice(1:5) %>% mutate(kelompok = "Positif (lebih miskin)"),
  df_out %>% arrange(residual_oos) %>% slice(1:5) %>% mutate(kelompok = "Negatif (lebih tahan)")
) %>% select(kelompok, kab_kota, provinsi, partisi, p0_miskin, pred_oos, residual_oos)

show_section("8. Rekap 6 Kawasan & Top-5 Anomali Positif / Negatif (100% Out-of-Sample: OOF + Uji)")
print(as.data.frame(rekap_kawasan), row.names = FALSE)
cat("\nTop-10 Anomali Residual SVR RBF (100% Out-of-Sample: Latih OOF + Uji):\n")
print(as.data.frame(top10_anomali_oos), row.names = FALSE)

# Uji Global Moran's I (k = 5 tetangga terdekat centroid agar wilayah kepulauan tetap memiliki tetangga)
topo_path <- resolve_file("data/raw/fsva_map_2026_level1.json", required = FALSE)
if (!is.na(topo_path)) {
  raw_topo <- fromJSON(topo_path, simplifyVector = FALSE)
  topo <- raw_topo$vector
  sx <- topo$transform$scale[[1]]; sy <- topo$transform$scale[[2]]
  tx <- topo$transform$translate[[1]]; ty <- topo$transform$translate[[2]]
  arcs_xy <- lapply(topo$arcs, function(arc) {
    dx <- vapply(arc, `[[`, numeric(1), 1); dy <- vapply(arc, `[[`, numeric(1), 2)
    cbind(cumsum(dx) * sx + tx, cumsum(dy) * sy + ty)
  })
  collect_pts <- function(node) {
    if (is.numeric(node) && length(node) == 1L) return(arcs_xy[[if (node < 0) -node else node + 1L]])
    do.call(rbind, lapply(node, collect_pts))
  }
  geoms <- topo$objects[[1]]$geometries
  cent_map <- setNames(lapply(geoms, function(g) colMeans(collect_pts(g$arcs))),
                       vapply(geoms, function(g) as.character(g$properties$code), character(1)))
  coords <- do.call(rbind, cent_map[as.character(df_out$kode_fsva)])
  n <- nrow(coords); k <- 5L
  dmat <- as.matrix(dist(coords)); diag(dmat) <- Inf
  nbrs <- t(apply(dmat, 1, function(r) order(r)[seq_len(k)]))
  z <- df_out$residual_svr - mean(df_out$residual_svr)
  moran_fn <- function(zv) sum(zv * rowMeans(matrix(zv[nbrs], nrow = n, ncol = k))) / sum(zv^2)
  I_obs <- moran_fn(z)
  set.seed(SEED_MAIN)
  p_moran <- (sum(replicate(999, moran_fn(sample(z))) >= I_obs) + 1) / 1000
  show_section("9. Uji Autokorelasi Spasial Residual (Global Moran's I)")
  cat(sprintf("Global Moran's I (k = 5, 999 permutasi, n = 514): I = %.4f (pseudo p = %.4f)\n", I_obs, p_moran))

  # Plot peta 514 kab/kota langsung di panel Plots jika paket sf terpasang
  if (requireNamespace("sf", quietly = TRUE)) {
    tmp_topo <- tempfile(fileext = ".json")
    write_json(topo, tmp_topo, auto_unbox = TRUE)
    sf_ind <- tryCatch(sf::st_read(tmp_topo, quiet = TRUE), error = function(e) NULL)
    unlink(tmp_topo)
    if (!is.null(sf_ind) && "code" %in% names(sf_ind)) {
      sf_join <- sf_ind %>% mutate(kode_fsva = as.character(code)) %>%
        left_join(df_out %>% mutate(kode_fsva = as.character(kode_fsva)), by = "kode_fsva")
      p_map_p0 <- ggplot(sf_join) +
        geom_sf(aes(fill = p0_miskin), color = NA) +
        scale_fill_viridis_c(option = "magma", direction = -1, name = "P0 (%)") +
        labs(title = "Peta Persentase Penduduk Miskin Aktual (P0) 514 Kab/Kota (2026)") +
        theme_minimal(base_size = 10) + theme(legend.position = "bottom")
      print(p_map_p0)

      p_map_res <- ggplot(sf_join) +
        geom_sf(aes(fill = residual_svr), color = NA) +
        scale_fill_gradient2(low = "#0F766E", mid = "#F8FAFC", high = "#B91C1C", midpoint = 0, name = "Residual (pp)") +
        labs(title = "Peta Residual SVR RBF (Aktual - Prediksi) 514 Kab/Kota (2026)") +
        theme_minimal(base_size = 10) + theme(legend.position = "bottom")
      print(p_map_res)
    }
  } else {
    cat("Catatan: pasang paket 'sf' bila ingin menampilkan 2 peta choropleth 514 kab/kota di Plots.\n")
  }
}

show_section("10. Informasi Sesi R (Reproduksibilitas)")
print(sessionInfo())
