# Data Provenance Manifest (`dataset_kemiskinan_multidimensi_2026_clean.csv`)

Dokumen ini mencatat sumber resmi, ID tabel/indikator, tahun referensi, tanggal ekstraksi, serta alur pembentukan berkas bersih yang dibaca langsung oleh `analisis_p0_indonesia_2026.R` dan `laporan_p0_indonesia_2026.Rmd`.

## 1. Ringkasan Variabel dan Tahun Referensi

| Variabel | Peran | Lembaga & ID Resmi | Tahun Referensi | Tanggal Ekstraksi | Catatan Verifikasi |
|---|---|---|---|---|---|
| `p0_miskin` | Target (`Y`, %) | BPS RI — Tabel ID `621` | 2026 | 2026-12-08 | Kemiskinan moneter berbasis pengeluaran Susenas (514 kab/kota; 0 missing). |
| `rls` | Prediktor (`X1`, thn) | BPS RI — Tabel ID `415` | 2026 | 2026-12-08 | Rata-rata Lama Sekolah penduduk usia 25+ (514 kab/kota; 0 missing). |
| `uhh` | Prediktor (`X2`, thn) | BPS RI — Tabel ID `2206` | 2026 | 2026-12-08 | Umur Harapan Hidup saat lahir (514 kab/kota; 0 missing). |
| `stunting` | Prediktor (`X3`, %) | Bapanas FSVA — ID `12` | Edisi 2026* | 2026-12-08 | Prevalensi balita stunting per kab/kota pada peta FSVA Level 1. |
| `tanpa_air_bersih` | Prediktor (`X4`, %) | Bapanas FSVA — ID `9` | Edisi 2026* | 2026-12-08 | Persentase rumah tangga tanpa akses air bersih (FSVA Level 1). |
| `pou` | Prediktor (`X5`, %) | Bapanas FSVA — ID `7` | Edisi 2026* | 2026-12-08 | *Prevalence of Undernourishment* berbasis modul konsumsi Susenas (FSVA Level 1). |
| `fsva_map_2026_level1.json` | Poligon Peta | Bapanas FSVA — Level 1 | Edisi 2026* | 2026-12-08 | TopoJSON 514 kab/kota (`kode_fsva` 6 digit, kecocokan 514/514). |
| `global_poverty_worldbank_*.csv` | Pembanding Global | World Bank PIP API (2021 PPP) | 2015–2025 | 2026-12-08 | `SI.POV.UMIC` ($8,30), `SI.POV.LMIC` ($4,20), `SI.POV.DDAY` ($3,00), `SI.POV.NAHC` (151 negara/ekonomi + 11 agregat). |

*\*Catatan tahun referensi FSVA:* Metadata JSON FSVA (`fsva_map_2026_level1.json`, `map_data_id = 49`) mencatat `year: 2026` sebagai tahun edisi publikasi dan tidak menyertakan tag tahun survei terpisah per indikator. Pencocokan silang pada sampel kabupaten menunjukkan nilai `fsva_miskin` selaras dengan rilis BPS Maret 2025, sehingga indikator `stunting`, `tanpa_air_bersih`, dan `pou` pada edisi FSVA 2026 dapat merepresentasikan gelombang survei 2025 atau sebelumnya.

## 2. Alur Reproduksi dari Data Mentah ke CSV Siap Model

Untuk menjalankan ulang seluruh analisis R (`analisis_p0_indonesia_2026.R` atau `.Rmd`), pengguna **tidak perlu** menjalankan skrip Python karena seluruh berkas CSV bersih sudah disertakan di folder `Syntax dan Data/`. Jika ingin mereproduksi ulang dari API publik:

1. **Ambil data BPS 2026** (menghasilkan `data/raw/bps_kabkota_2026.csv` dan `data/raw/bps_metadata.json`):
   ```bash
   python3 scripts/fetch_bps_2026.py
   ```
   *Catatan:* skrip memilih indeks tahun terbaru yang tersedia pada masing-masing tabel BPS (`621`, `415`, `2206`); verifikasi `data/raw/bps_metadata.json` setelah ekstraksi untuk memastikan label tahun pada API BPS tidak bergeser.
2. **Harmonisasi BPS + FSVA TopoJSON** (menghasilkan `dataset_kemiskinan_multidimensi_2026_clean.csv` dan `data/processed/master_bps_fsva_2026_full.csv`, validasi silang `r = 0,9950`):
   ```bash
   python3 scripts/prepare_dataset.py
   ```
3. **Ambil tolok ukur global World Bank (2021 PPP)** (menghasilkan 3 berkas `data/processed/global_poverty_worldbank_*.csv`):
   ```bash
   python3 scripts/fetch_worldbank_global.py
   python3 scripts/fetch_worldbank_all_countries.py
   ```
4. **Jalankan analisis R** (`analisis_p0_indonesia_2026.R` atau `laporan_p0_indonesia_2026.Rmd`).
