# ==============================================================================
# Instalasi Paket R — UAS Data Mining 2026 (Portabel Windows / macOS / Linux)
# Jalankan sekali di Console RStudio: source("install_packages.R")
# ==============================================================================

required_pkgs <- c(
  "dplyr", "tidyr", "ggplot2", "scales",
  "kernlab", "nnet", "plotly", "DT",
  "knitr", "jsonlite", "htmltools", "rmarkdown",
  "sf", "leaflet"
)

missing_pkgs <- required_pkgs[!vapply(required_pkgs, requireNamespace, logical(1), quietly = TRUE)]

if (length(missing_pkgs) == 0) {
  message("Semua ", length(required_pkgs), " paket R sudah terpasang. Anda dapat langsung menjalankan Knit.")
} else {
  message("Menginstal paket yang belum tersedia: ", paste(missing_pkgs, collapse = ", "))
  install.packages(
    missing_pkgs,
    dependencies = TRUE,
    repos = "https://cloud.r-project.org"
  )
  message("Instalasi selesai. Buka analisis_kemiskinan_multidimensi_2026_v2.Rmd lalu klik Knit.")
}
