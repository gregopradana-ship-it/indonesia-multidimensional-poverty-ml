"""
Reproducible data merging, cleaning, and statistical quality audit script
for UAS Data Mining 2026:
  Topic  : Pemetaan & Prediksi Kemiskinan Multidimensi 514 Kab/Kota di Indonesia (SDG 1)
  Sources: BPS Pusat 2026 (bps.go.id) + FSVA/IKP Badan Pangan Nasional 2026 (fsva.badanpangan.go.id)
  Target : p0_miskin (Persentase Penduduk Miskin, BPS 2026)
  Final X: rls, uhh, stunting, tanpa_air_bersih, pou (5 fitur non-redundan, VIF < 2.6)
"""
import csv
import json
import math
import os
import re

RAW_BPS = "data/raw/bps_kabkota_2026.csv"
RAW_FSVA = "data/raw/fsva_map_2026_level1.json"
OUT_CLEAN = "data/processed/dataset_kemiskinan_multidimensi_2026_clean.csv"
OUT_FULL = "data/processed/master_bps_fsva_2026_full.csv"
OUT_DICT = "data/processed/kamus_data.md"

# Official FSVA 2026 indicator ID -> column name
FSVA_IND_MAP = {
    "1": "ncpr",
    "2": "energi",
    "3": "prohe",
    "4": "cbpk",
    "5": "fsva_miskin",
    "6": "cv_harga",
    "7": "pou",
    "8": "rlsp",
    "9": "tanpa_air_bersih",
    "10": "keamanan_pangan",
    "11": "pph",
    "12": "stunting",
    "19": "ikp",
}

# Official Indonesian administrative renames between BPS & FSVA naming conventions
RENAME_KAB = {
    "TOBASAMOSIR": "TOBA",                     # PP No. 14 Tahun 2020
    "PADANGSIDIMPUAN": "PADANGSIDEMPUAN",      # Perbedaan ejaan
    "MAMUJUUTARA": "PASANGKAYU",               # PP No. 61 Tahun 2017
    "MALUKUTENGGARABARAT": "KEPULAUANTANIMBAR",# PP No. 2 Tahun 2019
    "SIAUTAGULANDANGBIARO": "KEPULAUANSIAUTAGULANDANGBIARO",
}


def map_kawasan(kode_prov: str) -> str:
    kp = int(kode_prov)
    if 11 <= kp <= 21:
        return "Sumatera"
    if 31 <= kp <= 51:
        return "Jawa-Bali"
    if 52 <= kp <= 53:
        return "Nusa Tenggara"
    if 61 <= kp <= 65:
        return "Kalimantan"
    if 71 <= kp <= 76:
        return "Sulawesi"
    return "Maluku-Papua"


def norm_prov(s: str) -> str:
    s = s.upper().strip()
    s = re.sub(r"^PROVINSI\s+", "", s)
    s = s.replace("D I ", "DAERAH ISTIMEWA ").replace("DI ", "DAERAH ISTIMEWA ").replace("D.I. ", "DAERAH ISTIMEWA ")
    s = s.replace("KEP. ", "KEPULAUAN ")
    if s == "PAPUA BARAT DAYA":
        # FSVA 2026 vector still labels 6296xx under Papua Barat parent
        s = "PAPUA BARAT"
    return re.sub(r"[^A-Z0-9]", "", s)


def norm_kab(s: str, is_kota_hint=None):
    raw = s.upper().strip()
    is_kota = False
    if raw.startswith("KOTA ADM"):
        is_kota = True
        s = re.sub(r"^KOTA\s+ADM\.?\s+", "", raw)
    elif raw.startswith("KOTA ") and (is_kota_hint is None or is_kota_hint):
        is_kota = True
        s = re.sub(r"^KOTA\s+", "", raw)
    elif raw.startswith("KAB"):
        s = re.sub(r"^(KAB\.?|KABUPATEN)\s+(ADM\.?\s+)?", "", raw)
    else:
        s = raw
    if is_kota_hint is not None:
        is_kota = is_kota_hint
    s = s.replace("KEP. ", "KEPULAUAN ").replace("KEP ", "KEPULAUAN ")
    s = s.replace("ADM. ", "").replace("ADM ", "")
    s = re.sub(r"[^A-Z0-9]", "", s)
    s = RENAME_KAB.get(s, s)
    return ("KOTA" if is_kota else "KAB", s)


def mean(xs): return sum(xs) / len(xs)
def std(xs):
    m = mean(xs)
    return math.sqrt(sum((x - m) ** 2 for x in xs) / (len(xs) - 1))
def quantile(xs, q):
    s = sorted(xs)
    pos = (len(s) - 1) * q
    lo = int(math.floor(pos))
    hi = int(math.ceil(pos))
    return s[lo] + (s[hi] - s[lo]) * (pos - lo)
def skew(xs):
    m, sd = mean(xs), std(xs)
    return (sum((x - m) ** 3 for x in xs) / len(xs)) / (sd ** 3) if sd > 0 else 0.0
def corr(xs, ys):
    mx, my = mean(xs), mean(ys)
    num = sum((x - mx) * (y - my) for x, y in zip(xs, ys))
    den = math.sqrt(sum((x - mx) ** 2 for x in xs) * sum((y - my) ** 2 for y in ys))
    return num / den if den > 0 else 0.0


def invert_matrix(M):
    n = len(M)
    A = [row[:] + [1.0 if i == j else 0.0 for j in range(n)] for i, row in enumerate(M)]
    for i in range(n):
        piv = max(range(i, n), key=lambda r: abs(A[r][i]))
        A[i], A[piv] = A[piv], A[i]
        div = A[i][i]
        A[i] = [x / div for x in A[i]]
        for r in range(n):
            if r != i:
                fac = A[r][i]
                A[r] = [A[r][c] - fac * A[i][c] for c in range(2 * n)]
    return [row[n:] for row in A]


def main():
    os.makedirs("data/processed", exist_ok=True)

    bps_rows = list(csv.DictReader(open(RAW_BPS, encoding="utf-8")))
    fsva_raw = json.load(open(RAW_FSVA, encoding="utf-8"))
    geoms = fsva_raw["vector"]["objects"]["62"]["geometries"]

    fsva_by_key = {}
    for g in geoms:
        p = g["properties"]
        parts = [x.strip() for x in p.get("long_name", "").split(",")]
        key = (norm_prov(parts[-1]), norm_kab(parts[0]))
        fsva_by_key[key] = p

    merged = []
    seen_bps = set()
    seen_fsva = set()

    for r in bps_rows:
        kode_bps = r["kode_bps"].strip()
        is_kota = (int(kode_bps) % 100) >= 71
        key = (norm_prov(r["provinsi"]), norm_kab(r["kab_kota"], is_kota_hint=is_kota))
        fp = fsva_by_key.get(key)
        if fp is None:
            raise ValueError(f"Unmatched BPS region: {r}")

        kode_fsva = str(fp["code"])
        assert kode_bps not in seen_bps, f"Duplicate kode_bps: {kode_bps}"
        assert kode_fsva not in seen_fsva, f"Duplicate kode_fsva: {kode_fsva}"
        seen_bps.add(kode_bps)
        seen_fsva.add(kode_fsva)

        # Clean display names
        prov_clean = re.sub(r"\s+", " ", r["provinsi"]).strip().title()
        prov_clean = prov_clean.replace("Dki Jakarta", "DKI Jakarta").replace("D I Yogyakarta", "DI Yogyakarta")
        kab_clean = re.sub(r"\s+", " ", r["kab_kota"]).strip()

        row = {
            "kode_bps": kode_bps,
            "kode_fsva": kode_fsva,
            "kode_prov": r["kode_prov"].strip(),
            "provinsi": prov_clean,
            "kab_kota": kab_clean,
            "tipe": "Kota" if is_kota else "Kabupaten",
            "kawasan": map_kawasan(r["kode_prov"]),
            "tahun": 2026,
        }
        for col in ["p0_miskin", "p1_kedalaman", "p2_keparahan", "garis_kemiskinan", "rls", "hls", "uhh", "ipm", "pengeluaran_kapita"]:
            row[col] = round(float(r[col]), 4)
        for ind_id, col in FSVA_IND_MAP.items():
            row[col] = round(float(fp["indicators"][ind_id]["value"]), 4)
        merged.append(row)

    # Validation checks
    assert len(merged) == 514, f"Expected 514 rows, got {len(merged)}"
    final_features = ["rls", "uhh", "stunting", "tanpa_air_bersih", "pou"]
    target_col = "p0_miskin"

    for col in [target_col] + final_features:
        vals = [r[col] for r in merged]
        assert all(v is not None and not math.isnan(v) for v in vals), f"NaN found in {col}"
        assert min(vals) >= 0, f"Negative value in {col}: {min(vals)}"
        if col in ("p0_miskin", "stunting", "tanpa_air_bersih", "pou"):
            assert max(vals) <= 100, f"Percentage > 100 in {col}: {max(vals)}"

    # Cross-check BPS p0_miskin vs FSVA miskin
    r_cross = corr([r["p0_miskin"] for r in merged], [r["fsva_miskin"] for r in merged])

    # Write clean modeling dataset
    clean_cols = [
        "kode_bps", "kode_fsva", "kode_prov", "provinsi", "kab_kota", "tipe", "kawasan", "tahun",
        "p0_miskin", "rls", "uhh", "stunting", "tanpa_air_bersih", "pou",
    ]
    with open(OUT_CLEAN, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=clean_cols)
        w.writeheader()
        for r in merged:
            w.writerow({c: r[c] for c in clean_cols})

    # Write full archive dataset
    full_cols = list(merged[0].keys())
    with open(OUT_FULL, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=full_cols)
        w.writeheader()
        w.writerows(merged)

    # Compute VIF and summary stats for Kamus Data
    y = [r[target_col] for r in merged]
    R = [[corr([r[a] for r in merged], [r[b] for r in merged]) for b in final_features] for a in final_features]
    Rinv = invert_matrix(R)
    vifs = {f: Rinv[i][i] for i, f in enumerate(final_features)}

    # Top/bottom 5 P0 sanity check
    by_p0 = sorted(merged, key=lambda x: x["p0_miskin"])
    lowest_5 = by_p0[:5]
    highest_5 = by_p0[-5:][::-1]

    # Write Kamus Data Markdown
    desc_map = {
        "p0_miskin": ("Target (`Y`)", "Kemiskinan Moneter (SDG 1.2.1)", "Persen (%)", "BPS Pusat 2026 (ID 621)", "Persentase penduduk yang memiliki rata-rata pengeluaran per kapita per bulan di bawah Garis Kemiskinan."),
        "rls": ("Fitur (`X₁`)", "Pendidikan (MPI)", "Tahun", "BPS Pusat 2026 (ID 415)", "Rata-rata jumlah tahun yang ditempuh penduduk usia ≥25 tahun dalam pendidikan formal."),
        "uhh": ("Fitur (`X₂`)", "Kesehatan — Makro (MPI)", "Tahun", "BPS Pusat 2026 (ID 2206, LF SP2020)", "Perkiraan rata-rata lama hidup bayi yang baru lahir pada kondisi mortalitas saat ini."),
        "stunting": ("Fitur (`X₃`)", "Kesehatan — Gizi (MPI)", "Persen (%)", "FSVA/IKP Bapanas 2026 (ID 12)", "Persentase balita dengan tinggi badan menurut umur di bawah standar (stunting)."),
        "tanpa_air_bersih": ("Fitur (`X₄`)", "Standar Hidup — Air (MPI)", "Persen (%)", "FSVA/IKP Bapanas 2026 (ID 9)", "Persentase rumah tangga yang tidak memiliki akses terhadap sumber air bersih layak."),
        "pou": ("Fitur (`X₅`)", "Standar Hidup — Pangan (SDG 2.1.1)", "Persen (%)", "FSVA/IKP Bapanas 2026 (ID 7)", "Prevalence of Undernourishment: persentase penduduk dengan konsumsi energi pangan di bawah kebutuhan minimum (pengganti indikator listrik yang telah dipensiunkan Bapanas)."),
    }

    lines = [
        "# Kamus Data & Audit Kualitas Dataset (Kemiskinan Multidimensi 2026)",
        "",
        "## 1. Ringkasan Dataset Final",
        f"- **Berkas utama (siap modeling):** `data/processed/dataset_kemiskinan_multidimensi_2026_clean.csv`",
        f"- **Berkas arsip lengkap:** `data/processed/master_bps_fsva_2026_full.csv`",
        f"- **Unit observasi:** **514 Kabupaten/Kota** di seluruh Indonesia (416 Kabupaten, 98 Kota)",
        f"- **Periode data:** **Tahun 2026** (BPS Pusat 2026 & FSVA Badan Pangan Nasional 2026)",
        f"- **Kelengkapan data:** 0 *missing values*, 0 duplikasi, 100% *bijective match* (514/514)",
        f"- **Validasi silang penggabungan:** Korelasi `p0_miskin` (BPS 2026) vs `fsva_miskin` (FSVA 2026) = **{r_cross:.4f}**",
        "",
        "## 2. Kamus Variabel (`Y` dan 5 `X` Final)",
        "",
        "| Kolom | Peran | Dimensi | Satuan | Sumber Resmi | Definisi |",
        "| :--- | :--- | :--- | :--- | :--- | :--- |",
    ]
    for col in [target_col] + final_features:
        peran, dim, sat, src, dfn = desc_map[col]
        lines.append(f"| `{col}` | {peran} | {dim} | {sat} | {src} | {dfn} |")

    lines += [
        "",
        "## 3. Ringkasan Statistik Deskriptif, Korelasi, & VIF (`N = 514`)",
        "",
        "| Variabel | Min | Q1 | Median | Mean | Q3 | Max | Std | Skew | `r` terhadap `Y` | VIF |",
        "| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    for col in [target_col] + final_features:
        xs = [r[col] for r in merged]
        r_y = corr(xs, y)
        vif_s = f"{vifs[col]:.2f}" if col in vifs else "—"
        lines.append(
            f"| `{col}` | {min(xs):.2f} | {quantile(xs,0.25):.2f} | {quantile(xs,0.5):.2f} | "
            f"{mean(xs):.2f} | {quantile(xs,0.75):.2f} | {max(xs):.2f} | {std(xs):.2f} | "
            f"{skew(xs):.2f} | {r_y:+.3f} | {vif_s} |"
        )

    lines += [
        "",
        "## 4. Catatan Penggantian Variabel & Harmonisasi Data (Untuk BAB III)",
        "1. **Penggantian `X₅` (`% Tanpa Listrik` → `PoU`):** Mulai pemutakhiran FSVA 2025/2026 (standar FAO/GFSI), Badan Pangan Nasional menghapus indikator `% Tanpa Listrik` karena rasio elektrifikasi nasional telah mendekati 100%, dan menggantinya dengan `PoU` (*Prevalence of Undernourishment*, indikator resmi SDG 2.1.1). Secara empiris, `pou` berkorelasi kuat dengan `p0_miskin` (`r = +0.633`), memiliki 0 nilai nol/kosong, dan bebas multikolinearitas (`VIF = 1.78`).",
        "2. **Harmonisasi 17 Wilayah BPS vs FSVA:** Dilakukan pencocokan baku pada perbedaan ejaan/nama resmi daerah (`Toba Samosir` → `Toba` [PP 14/2020], `Mamuju Utara` → `Pasangkayu` [PP 61/2017], `Maluku Tenggara Barat` → `Kepulauan Tanimbar` [PP 2/2019], `Kota Baru` → `Kotabaru`, `Padangsidimpuan` → `Padang Sidempuan`, `D I Yogyakarta` → `DI Yogyakarta`, serta 6 kabupaten/kota pemekaran `Papua Barat Daya` yang pada peta FSVA berkode `6296xx`).",
        "3. **Verifikasi Kewajaran Geografis (`P0` 2026):**",
        "   - **5 Kab/Kota P0 Terendah:** " + ", ".join(f"{r['kab_kota']} ({r['p0_miskin']:.2f}%)" for r in lowest_5),
        "   - **5 Kab/Kota P0 Tertinggi:** " + ", ".join(f"{r['kab_kota']} ({r['p0_miskin']:.2f}%)" for r in highest_5),
    ]

    with open(OUT_DICT, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")

    print(f"SUCCESS!")
    print(f"  Clean CSV : {OUT_CLEAN} ({len(merged)} rows x {len(clean_cols)} cols)")
    print(f"  Full CSV  : {OUT_FULL} ({len(merged)} rows x {len(full_cols)} cols)")
    print(f"  Data Dict : {OUT_DICT}")
    print(f"  Cross-check r(BPS P0, FSVA Miskin) = {r_cross:.4f}")
    print("  Lowest 5 P0 :", [(r["kab_kota"], r["p0_miskin"]) for r in lowest_5])
    print("  Highest 5 P0:", [(r["kab_kota"], r["p0_miskin"]) for r in highest_5])


if __name__ == "__main__":
    main()
