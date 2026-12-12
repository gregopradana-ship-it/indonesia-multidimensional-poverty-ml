# Pemodelan dan Pemetaan Kemiskinan Moneter dengan Indikator Multidimensi di 514 Kabupaten/Kota Indonesia, 2026

[English](README.md) · **Bahasa Indonesia**

Analisis *machine learning* menyeluruh (*end-to-end*) di R untuk memprediksi dan memetakan kemiskinan multidimensi (`p0_miskin`) pada seluruh **514 kabupaten/kota** di Indonesia (416 kabupaten dan 98 kota di 38 provinsi) tahun 2026. Lima indikator non-moneter resmi dari Badan Pusat Statistik (BPS) dan *Food Security and Vulnerability Atlas* (FSVA, Badan Pangan Nasional) dimodelkan menggunakan *Support Vector Regression* (kernel RBF dan linear), *Shallow Neural Network*, dan *Deep Neural Network* terhadap *baseline* OLS dan *Null Model*, selaras dengan **SDG 1 (Target 1.1 & 1.2)** serta **SDG 2 (Target 2.1.1 & 2.2)**. Repositori ini memuat skrip R mandiri, laporan R Markdown lengkap (sumber dan HTML), laporan penelitian PDF 51 halaman, dataset bersih, dan dashboard interaktif tujuh tampilan berbasis D3.

- **Dashboard interaktif:** https://gregopradana-ship-it.github.io/indonesia-multidimensional-poverty-ml/ (disajikan dari [`dashboard/Dashboard_Kemiskinan_Indonesia_2026_Standalone.html`](dashboard/Dashboard_Kemiskinan_Indonesia_2026_Standalone.html))
- **Laporan R Markdown (HTML daring):** https://gregopradana-ship-it.github.io/indonesia-multidimensional-poverty-ml/Syntax%20dan%20Data/analisis_kemiskinan_multidimensi_2026_v2.html
- **Laporan penelitian lengkap (PDF, 51 halaman):** [`laporan/Laporan_UAS_Data_Mining_2026.pdf`](laporan/Laporan_UAS_Data_Mining_2026.pdf)
- **Panduan penggunaan Syntax R & Rmd (PDF):** [`Syntax dan Data/Panduan_Penggunaan_Syntax_R_dan_Rmd.pdf`](Syntax%20dan%20Data/Panduan_Penggunaan_Syntax_R_dan_Rmd.pdf)

## Temuan utama

- **Konteks global menunjukkan kerentanan luas di atas garis nasional.** Pada ambang *upper-middle-income* World Bank 2021 PPP (`$8,30/hari`), **64,1%** penduduk Indonesia (2025) berada di bawah ambang tersebut—peringkat **#51 dari 162** ekonomi dunia dan **#2 dari 48** negara UMIC (**95,8%** negara UMIC lebih rendah dari Indonesia), dibandingkan rata-rata dunia **46,2%** dan Asia Timur–Pasifik **26,4%**.
- **Audit kualitas data lolos seluruh pemeriksaan.** Seluruh **514** kabupaten/kota memiliki **0** nilai hilang, **0** duplikasi kunci BPS/FSVA/nama, **0** nilai di luar rentang logis, validasi silang BPS–FSVA kuat (`r = 0,9950`), dan multikolinearitas rendah (`VIF 1,61–2,52`, seluruhnya di bawah 5). Rata-rata tak berbobot `P0` nasional sebesar **10,11%** (median **8,40%**, rentang **1,73%–43,74%**); rata-rata kabupaten (**11,15%**) hampir dua kali lipat kota (**5,69%**).
- **Model non-linear unggul pada data uji berstrata maupun LOPO-CV 38 provinsi.** Pada data uji berstrata (`n = 103`), **SVR RBF** (`C = 5, eps = 0,20, sigma = 0,05`) mencatat Test RMSE terendah (**4,116 pp**, 95% CI **[3,349; 4,875]**, MAE **3,054 pp**, Test `R² = 0,523`). Baik 95% *paired* maupun *province-clustered bootstrap CI* untuk selisih RMSE ($\text{Model} - \text{SVR RBF}$) seluruhnya berada di atas nol terhadap **Deep NN** (`+0,181 pp`, *cluster CI* `[+0,015; +0,350]`), **Shallow NN** (`+0,246 pp`), **SVR Linear** (`+0,284 pp`), **OLS** (`+0,481 pp`), dan **Null Model** (`+1,878 pp`). Pada uji transfer antarprovinsi **Leave-One-Province-Out CV (38 provinsi; Roberts dkk., 2017)**, SVR RBF tetap #1 (**4,398 pp**, `R² = 0,567`), diikuti Deep NN (**4,452 pp**), sedangkan OLS (**4,514 pp**) melampaui Shallow NN (**4,584 pp**).
- **Modal manusia menempati dua urutan teratas pangsa kenaikan RMSE permutasi.** *Permutation Feature Importance* (50 permutasi) menempatkan **Umur Harapan Hidup (`uhh`)** di urutan pertama (**+1,225 pp**, pangsa ternormalisasi **55,0%**) dan **Rata-rata Lama Sekolah (`rls`)** kedua (**+0,396 pp**, **17,8%**), diikuti *stunting* (**15,9%**), tanpa air bersih (**8,6%**), dan PoU (**2,8%**).
- **Pemetaan residual 100% *out-of-sample* (OOF + Uji) mengungkap dua gugus kontras.** Lima anomali positif terbesar berada di Papua dan Papua Tengah, dipimpin **Supiori (+20,83 pp, OOF)** hingga **Nabire (+12,37 pp, OOF)**. Lima anomali negatif terbesar dipimpin **Kepulauan Sula (−16,26 pp, OOF)**, **Pulau Taliabu (−15,80 pp, Uji)**, **Halmahera Selatan (−13,07 pp, Uji)**, **Halmahera Barat (−12,09 pp, OOF)**, dan **Kubu Raya (−10,94 pp, OOF)**. Uji Global Moran's *I* atas 514 residual menghasilkan **I = 0,4568** (`pseudo p = 0,0010`, `k = 5`, 999 permutasi).

### Perbandingan akhir enam konfigurasi model (`n_train = 411`, `n_test = 103`)

| Model dan Konfigurasi | CV RMSE | CV R² | Test RMSE (pp) | 95% Paired Bootstrap CI | MAE (pp) | Test R² | MAPE |
|---|---:|---:|---:|---:|---:|---:|---:|
| **SVR RBF (`rbfdot`, `C=5, eps=0,2, sigma=0,05`)** | **4,083** | **0,645** | **4,116** | **[3,349; 4,875]** | **3,054** | **0,523** | **41,34%** |
| Deep NN (`5-8-4-1`, `lambda=0,01`, `ep=300`, 3-seed) | 3,991 | 0,661 | 4,297 | [3,433; 5,175] | 3,179 | 0,480 | 43,46% |
| Shallow NN (`size=3`, `decay=0,1`, 5-seed) | 4,049 | 0,651 | 4,362 | [3,516; 5,240] | 3,242 | 0,465 | 44,44% |
| SVR Linear (`vanilladot`, `C=5, eps=0,2`) | 4,165 | 0,630 | 4,400 | [3,638; 5,150] | 3,337 | 0,455 | 46,14% |
| Baseline Linear (OLS) | — | — | 4,597 | [3,759; 5,445] | 3,477 | 0,405 | 48,25% |
| Baseline Rata-rata Latih (Null Model) | — | — | 5,994 | [5,116; 6,937] | 4,691 | −0,011 | 66,43% |

## Tinjauan tampilan Dashboard dan R Markdown

| Dashboard Interaktif D3 (7 Tampilan) | Laporan R Markdown Terender (HTML) |
|---|---|
| ![Pratinjau Dashboard Interaktif](assets/dashboard_preview.png) | ![Pratinjau R Markdown HTML](assets/rmd_preview.png) |

| Peta Kemiskinan Aktual (`P0`, 514 Wilayah) | Peta Residual SVR RBF (Aktual − Prediksi) |
|---|---|
| ![Peta P0 Aktual](assets/peta_p0_aktual_514.png) | ![Peta Residual SVR](assets/peta_residual_svr_514.png) |

| Perbandingan Test RMSE (`n = 103`) | Permutation Feature Importance (50 Permutasi) |
|---|---|
| ![Perbandingan Test RMSE](assets/perbandingan_model_rmse.png) | ![Feature Importance](assets/feature_importance.png) |

## Cara membaca dashboard

Dashboard mandiri (`dashboard/Dashboard_Kemiskinan_Indonesia_2026_Standalone.html`) berjalan 100% *offline* dengan seluruh data 514 wilayah, hasil model, tabel World Bank, dan poligon TopoJSON tertanam dalam satu berkas HTML.

**Kontrol global (bilah atas & rail navigasi)**
- **Pencarian (`⌘K` / `Ctrl+K` atau `/`):** ketik nama kabupaten/kota untuk langsung melompat ke wilayah tersebut di peta dan membuka panel detailnya.
- **Reset filter, bahasa (`ID / EN`), & toggle tema:** mengembalikan seluruh filter provinsi/kawasan; berpindah langsung antara Bahasa Indonesia dan English (mendukung `?lang=en` dan tersimpan otomatis di browser); serta berpindah antara tema gelap (*obsidian glassmorphism*) dan tema terang.
- **State URL hash:** tampilan aktif, filter, dan wilayah terpilih tersimpan di URL sehingga bisa langsung dibagikan.

**Tujuh tampilan**

| Tampilan | Isi Utama |
|---|---|
| **1. Ringkasan** | Empat kartu KPI (rata-rata `P0` 514 wilayah tak berbobot, performa SVR RBF dengan cincin `R²`, prediktor dominan `uhh`, dan ambang global `$8,30`) beserta empat temuan utama dinamis. Klik kartu KPI untuk langsung masuk ke tampilan terkait. |
| **2. Global** | Peta dunia interaktif World Bank 2021 PPP (162 ekonomi pada ambang `$8,30`, `$4,20`, `$3,00`, dan garis nasional), grafik pembanding negara mitra, tren 2015–2025, dan tabel 162 ekonomi. |
| **3. Data** | Tabel audit 8 pemeriksaan kualitas data, statistik deskriptif & VIF 6 variabel, heatmap korelasi 6×6 (klik sel untuk mengganti scatter), boxplot per kawasan, dan scatter dengan *linked brushing* ke peta. |
| **4. Model** | Grafik batang dan tabel perbandingan akhir, tabel *tuning* 5-Fold CV yang dapat dibuka (60 SVR, 16 Shallow NN, 8 Deep NN), diagnostik aktual vs prediksi, residual data uji, dan *Permutation Feature Importance*. |
| **5. Peta** | Peta choropleth 514 wilayah dengan 3 layer utama (`P0` aktual, prediksi SVR RBF, residual) plus 5 indikator, filter provinsi/kawasan, panel detail wilayah, Top-5 anomali positif & negatif, serta **Simulasi What-If** berbasis OLS sisi klien (dilabeli jelas sebagai perkiraan asosiatif-prediktif, bukan kausal maupun prediksi SVR). |
| **6. Wilayah** | Tabel rekap 6 kawasan, grafik peringkat Top/Bottom-N, sebaran ketimpangan 38 provinsi, dan direktori 514 kabupaten/kota yang dapat dicari, diurutkan, dan diunduh ke CSV. |
| **7. Kesimpulan** | Empat kartu kesimpulan dinamis, keterbatasan penelitian, rekomendasi kebijakan berbasis bukti, dan kamus data resmi. |

## Cara membaca laporan R Markdown

[`analisis_kemiskinan_multidimensi_2026_v2.Rmd`](Syntax%20dan%20Data/analisis_kemiskinan_multidimensi_2026_v2.Rmd) (versi jadi: [`analisis_kemiskinan_multidimensi_2026_v2.html`](Syntax%20dan%20Data/analisis_kemiskinan_multidimensi_2026_v2.html)) menyusun seluruh lima bab penelitian lengkap dengan daftar isi melayang di kiri, blok kode yang bisa dibuka-tutup (tombol `Code`), grafik interaktif `plotly`, tabel cari/urut `DT`, peta choropleth `leaflet` (dengan cadangan otomatis bila `sf`/`leaflet` belum terpasang), `sessionInfo()`, dan lampiran kontribusi Kelompok 2.

## Cara menjalankan secara lokal

Tidak memerlukan berkas `.Rproj` maupun `setwd()`.

### 1. Membuka dashboard

Klik ganda [`dashboard/Dashboard_Kemiskinan_Indonesia_2026_Standalone.html`](dashboard/Dashboard_Kemiskinan_Indonesia_2026_Standalone.html) langsung di browser, atau jalankan server lokal:

```bash
python3 -m http.server 8000
```

Lalu buka http://localhost:8000.

### 2. Menjalankan ulang seluruh analisis di R (Console + 12 Plots)

Pasang R (minimal versi 4.2) dan RStudio, lalu pasang paket CRAN sekali saja dengan membuka `Syntax dan Data/install_packages.R` di RStudio dan menekan **Source** (atau jalankan di Console):

```r
install.packages(c("dplyr", "tidyr", "ggplot2", "scales", "kernlab", "nnet", "jsonlite", "sf"))
```

*(Jika `sf` gagal terpasang di Windows/Linux tanpa GDAL/GEOS, skrip otomatis melewati 2 plot peta dan tetap menjalankan 10 plot lainnya tanpa error.)*

Buka `Syntax dan Data/analisis_kemiskinan_SVR_NN.R` langsung di RStudio lalu klik **Source**, atau jalankan lewat Terminal dari folder mana saja:

```bash
Rscript "Syntax dan Data/analisis_kemiskinan_SVR_NN.R"
```

Skrip berjalan sekitar 15–25 detik, mendeteksi foldernya sendiri secara otomatis, mencetak seluruh 10 bagian analisis ke Console, menampilkan 12 grafik di panel Plots RStudio, dan tidak menulis berkas CSV baru ke disk. **Angka verifikasi (*sanity check*):** `n = 514` (`0 missing`), `SVR RBF Test RMSE = 4,116 pp`, `Deep NN = 4,297 pp`, `Shallow NN = 4,362 pp`, `SVR Linear = 4,400 pp`, `OLS = 4,597 pp`, `Null = 5,994 pp`, `UHH PFI = +1,225 pp (55,0%)`, `Global Moran's I = 0,4568 (pseudo p = 0,0010)`.

### 3. Merender ulang R Markdown

Buka `Syntax dan Data/analisis_kemiskinan_multidimensi_2026_v2.Rmd` di RStudio lalu klik **Knit** (`Knit to HTML`), atau jalankan:

```bash
Rscript -e 'rmarkdown::render("Syntax dan Data/analisis_kemiskinan_multidimensi_2026_v2.Rmd")'
```

Lihat [`Syntax dan Data/Panduan_Penggunaan_Syntax_R_dan_Rmd.pdf`](Syntax%20dan%20Data/Panduan_Penggunaan_Syntax_R_dan_Rmd.pdf) untuk panduan instalasi per sistem operasi dan kamus 9 solusi error (*troubleshooting*).

## Struktur repositori

| Jalur | Isi |
|---|---|
| [`index.html`](index.html) | Halaman masuk GitHub Pages (mengarahkan ke dashboard mandiri) |
| [`dashboard/Dashboard_Kemiskinan_Indonesia_2026_Standalone.html`](dashboard/Dashboard_Kemiskinan_Indonesia_2026_Standalone.html) | Dashboard interaktif 7 tampilan 100% *offline* (D3.js + TopoJSON) |
| [`laporan/Laporan_UAS_Data_Mining_2026.pdf`](laporan/Laporan_UAS_Data_Mining_2026.pdf) | Laporan penelitian lengkap 51 halaman (PDF) |
| [`assets/`](assets/) | Pratinjau visual dashboard, R Markdown, peta, dan grafik utama |
| [`Syntax dan Data/analisis_kemiskinan_SVR_NN.R`](Syntax%20dan%20Data/analisis_kemiskinan_SVR_NN.R) | Skrip R *end-to-end* portabel (Console + 12 Plots, tanpa tulis CSV) |
| [`Syntax dan Data/analisis_kemiskinan_multidimensi_2026_v2.Rmd`](Syntax%20dan%20Data/analisis_kemiskinan_multidimensi_2026_v2.Rmd), [`.html`](Syntax%20dan%20Data/analisis_kemiskinan_multidimensi_2026_v2.html) | Laporan R Markdown interaktif beserta HTML siap buka |
| [`Syntax dan Data/Panduan_Penggunaan_Syntax_R_dan_Rmd.pdf`](Syntax%20dan%20Data/Panduan_Penggunaan_Syntax_R_dan_Rmd.pdf) | Panduan lengkap 6 halaman, tabel verifikasi, dan *troubleshooting* |
| [`Syntax dan Data/install_packages.R`](Syntax%20dan%20Data/install_packages.R) | Penginstal paket CRAN sekali jalan |
| [`Syntax dan Data/dataset_kemiskinan_multidimensi_2026_clean.csv`](Syntax%20dan%20Data/dataset_kemiskinan_multidimensi_2026_clean.csv) | Dataset bersih 514 kabupaten/kota (2026) |
| [`Syntax dan Data/data/`](Syntax%20dan%20Data/data/) | Poligon TopoJSON FSVA, tabel olahan World Bank / BPS–FSVA, dan [`data_manifest.md`](Syntax%20dan%20Data/data/processed/data_manifest.md) |
| [`Syntax dan Data/scripts/`](Syntax%20dan%20Data/scripts/) | Skrip Python pengambil data pra-R (dokumentasi, tidak perlu dijalankan) |
| [`README.md`](README.md), [`README.id.md`](README.id.md) | Dokumentasi bahasa Inggris dan bahasa Indonesia |

## Keterbatasan

- **Data *cross-sectional* 2026:** temuan bersifat asosiatif-prediktif antarwilayah, bukan pembuktian kausalitas.
- **Faktor struktural di luar model:** Test `R² = 0,523` menyisakan 47,7% variasi `P0` yang dipengaruhi faktor lain (biaya logistik, inflasi daerah, transfer fiskal, dan struktur sektor ekstraktif).
- **Perbedaan ukuran *grid tuning*:** jumlah kombinasi berbeda antarmodel (60 SVR, 16 Shallow NN, 8 Deep NN) dan Deep NN dijalankan tanpa *early stopping*.
- **Ketergantungan spasial:** pembagian acak berstrata mengabaikan autokorelasi spasial (`Global Moran's I = 0,4568`, `pseudo p = 0,0010`), sehingga RMSE absolut berpotensi sedikit optimistis meski peringkat antarmodel tetap adil.
- **Sumber survei bersama:** `p0_miskin` dan `pou` sama-sama bersumber dari modul konsumsi Susenas sehingga sebagian korelasinya (`r = 0,63`) dapat bersifat mekanis.

## Sumber data

- Badan Pusat Statistik (BPS RI). (2026). *Persentase Penduduk Miskin (ID 621), Rata-Rata Lama Sekolah (ID 415), dan Umur Harapan Hidup (ID 2206) Menurut Kabupaten/Kota*. https://www.bps.go.id
- Badan Pangan Nasional (Bapanas). (2026). *Food Security and Vulnerability Atlas (FSVA) Indonesia — Level 1 Kabupaten/Kota (ID 12 Stunting, ID 9 Tanpa Air Bersih, ID 7 PoU)*. https://fsva.badanpangan.go.id
- World Bank. (2026). *Poverty and Inequality Platform (PIP) — 2021 PPP (`SI.POV.UMIC`, `SI.POV.LMIC`, `SI.POV.DDAY`, `SI.POV.NAHC`)*. https://data.worldbank.org/indicator/SI.POV.UMIC

## Penulis

**Kelompok 2** — Mata Kuliah Data Mining Kelas C, S-1 Statistika, FMIPA Universitas Padjadjaran (Dosen Pengampu: Sinta Septi Pangastuti, S.Si., M.Stat):
Zhafran Fakhry Sani · Aulia Khoirunnisa · Anggun Vriska Damayanti · Gregorius Adiyatma Pradana · Chelsea Violeta Hernathan · Kevin Pranandika Saputra Sejati · Siti Khalilah.
