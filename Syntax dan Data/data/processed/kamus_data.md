# Kamus Data & Audit Kualitas Dataset (Kemiskinan Multidimensi 2026)

## 1. Ringkasan Dataset Final
- **Berkas utama (siap modeling):** `data/processed/dataset_kemiskinan_multidimensi_2026_clean.csv`
- **Berkas arsip lengkap:** `data/processed/master_bps_fsva_2026_full.csv`
- **Unit observasi:** **514 Kabupaten/Kota** di seluruh Indonesia (416 Kabupaten, 98 Kota)
- **Periode data:** **Tahun 2026** (BPS Pusat 2026 & FSVA Badan Pangan Nasional 2026)
- **Kelengkapan data:** 0 *missing values*, 0 duplikasi, 100% *bijective match* (514/514)
- **Validasi silang penggabungan:** Korelasi `p0_miskin` (BPS 2026) vs `fsva_miskin` (FSVA 2026) = **0.9950**

## 2. Kamus Variabel (`Y` dan 5 `X` Final)

| Kolom | Peran | Dimensi | Satuan | Sumber Resmi | Definisi |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `p0_miskin` | Target (`Y`) | Kemiskinan Moneter (SDG 1.2.1) | Persen (%) | BPS Pusat 2026 (ID 621) | Persentase penduduk yang memiliki rata-rata pengeluaran per kapita per bulan di bawah Garis Kemiskinan. |
| `rls` | Fitur (`X₁`) | Pendidikan (MPI) | Tahun | BPS Pusat 2026 (ID 415) | Rata-rata jumlah tahun yang ditempuh penduduk usia ≥25 tahun dalam pendidikan formal. |
| `uhh` | Fitur (`X₂`) | Kesehatan — Makro (MPI) | Tahun | BPS Pusat 2026 (ID 2206, LF SP2020) | Perkiraan rata-rata lama hidup bayi yang baru lahir pada kondisi mortalitas saat ini. |
| `stunting` | Fitur (`X₃`) | Kesehatan — Gizi (MPI) | Persen (%) | FSVA/IKP Bapanas 2026 (ID 12) | Persentase balita dengan tinggi badan menurut umur di bawah standar (stunting). |
| `tanpa_air_bersih` | Fitur (`X₄`) | Standar Hidup — Air (MPI) | Persen (%) | FSVA/IKP Bapanas 2026 (ID 9) | Persentase rumah tangga yang tidak memiliki akses terhadap sumber air bersih layak. |
| `pou` | Fitur (`X₅`) | Standar Hidup — Pangan (SDG 2.1.1) | Persen (%) | FSVA/IKP Bapanas 2026 (ID 7) | Prevalence of Undernourishment: persentase penduduk dengan konsumsi energi pangan di bawah kebutuhan minimum (pengganti indikator listrik yang telah dipensiunkan Bapanas). |

## 3. Ringkasan Statistik Deskriptif, Korelasi, & VIF (`N = 514`)

| Variabel | Min | Q1 | Median | Mean | Q3 | Max | Std | Skew | `r` terhadap `Y` | VIF |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `p0_miskin` | 1.73 | 5.69 | 8.40 | 10.11 | 12.20 | 43.74 | 6.69 | 1.90 | +1.000 | — |
| `rls` | 2.29 | 8.08 | 8.91 | 9.00 | 9.91 | 13.45 | 1.60 | -0.47 | -0.515 | 1.70 |
| `uhh` | 64.03 | 72.63 | 74.37 | 73.78 | 75.32 | 79.13 | 2.32 | -1.14 | -0.717 | 2.52 |
| `stunting` | 5.20 | 17.30 | 22.05 | 22.72 | 27.38 | 56.80 | 8.15 | 0.59 | +0.532 | 1.61 |
| `tanpa_air_bersih` | 0.00 | 12.00 | 22.20 | 25.54 | 33.14 | 97.92 | 19.05 | 1.39 | +0.569 | 2.03 |
| `pou` | 1.16 | 5.92 | 8.38 | 10.75 | 11.83 | 59.17 | 8.42 | 2.31 | +0.633 | 1.78 |

## 4. Catatan Penggantian Variabel & Harmonisasi Data (Untuk BAB III)
1. **Penggantian `X₅` (`% Tanpa Listrik` → `PoU`):** Mulai pemutakhiran FSVA 2025/2026 (standar FAO/GFSI), Badan Pangan Nasional menghapus indikator `% Tanpa Listrik` karena rasio elektrifikasi nasional telah mendekati 100%, dan menggantinya dengan `PoU` (*Prevalence of Undernourishment*, indikator resmi SDG 2.1.1). Secara empiris, `pou` berkorelasi kuat dengan `p0_miskin` (`r = +0.633`), memiliki 0 nilai nol/kosong, dan bebas multikolinearitas (`VIF = 1.78`).
2. **Harmonisasi 17 Wilayah BPS vs FSVA:** Dilakukan pencocokan baku pada perbedaan ejaan/nama resmi daerah (`Toba Samosir` → `Toba` [PP 14/2020], `Mamuju Utara` → `Pasangkayu` [PP 61/2017], `Maluku Tenggara Barat` → `Kepulauan Tanimbar` [PP 2/2019], `Kota Baru` → `Kotabaru`, `Padangsidimpuan` → `Padang Sidempuan`, `D I Yogyakarta` → `DI Yogyakarta`, serta 6 kabupaten/kota pemekaran `Papua Barat Daya` yang pada peta FSVA berkode `6296xx`).
3. **Verifikasi Kewajaran Geografis (`P0` 2026):**
   - **5 Kab/Kota P0 Terendah:** Kota Denpasar (1.73%), Badung (1.75%), Kota Balikpapan (1.94%), Kota Depok (2.01%), Kota Tangerang Selatan (2.26%)
   - **5 Kab/Kota P0 Tertinggi:** Intan Jaya (43.74%), Supiori (42.38%), Puncak Jaya (39.15%), Paniai (37.51%), Deiyai (37.16%)
