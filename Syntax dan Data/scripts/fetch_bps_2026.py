"""
Fetch official 2026 Indonesian Regency/City (514 Kab/Kota) statistics
directly from Badan Pusat Statistik (bps.go.id) statistics tables.
"""
import base64
import csv
import json
import os
import re
import ssl
import urllib.request

CTX = ssl.create_default_context()
CTX.check_hostname = False
CTX.verify_mode = ssl.CERT_NONE

BPS_TABLES = {
    "p0_miskin": (621, "Persentase Penduduk Miskin (P0)"),
    "p1_kedalaman": (622, "Indeks Kedalaman Kemiskinan (P1)"),
    "p2_keparahan": (623, "Indeks Keparahan Kemiskinan (P2)"),
    "garis_kemiskinan": (624, "Garis Kemiskinan (Rp/kapita/bulan)"),
    "rls": (415, "Rata-rata Lama Sekolah (Tahun)"),
    "hls": (417, "Harapan Lama Sekolah (Tahun)"),
    "uhh": (2206, "Umur Harapan Hidup Saat Lahir - Long Form SP2020 (Tahun)"),
    "ipm": (2205, "Indeks Pembangunan Manusia - Long Form SP2020"),
    "pengeluaran_kapita": (416, "Pengeluaran per Kapita Disesuaikan (Ribu Rp/orang/tahun)"),
}


def extract_bps_table(var_id: int):
    code = base64.b64encode(f"{var_id}#2".encode()).decode()
    url = f"https://www.bps.go.id/id/statistics-table/2/{code}/table.html"
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    html = urllib.request.urlopen(req, timeout=25, context=CTX).read().decode("utf-8", "ignore")

    for m in re.finditer(r'self\.__next_f\.push\(\[1,"(.*?)"\]\)', html, re.S):
        chunk = m.group(1)
        if "datacontent" in chunk and "vervar" in chunk:
            unesc = bytes(chunk, "utf-8").decode("unicode_escape")
            # Extract JSON fields robustly
            def grab_json(key):
                start = unesc.find(f'"{key}":')
                if start == -1:
                    return None
                idx = start + len(f'"{key}":')
                opener = unesc[idx]
                closer = "]" if opener == "[" else "}"
                depth = 0
                in_str = False
                esc = False
                for i in range(idx, len(unesc)):
                    ch = unesc[i]
                    if esc:
                        esc = False
                        continue
                    if ch == "\\":
                        esc = True
                        continue
                    if ch == '"':
                        in_str = not in_str
                        continue
                    if not in_str:
                        if ch == opener:
                            depth += 1
                        elif ch == closer:
                            depth -= 1
                            if depth == 0:
                                return json.loads(unesc[idx : i + 1])
                return None

            vervar = grab_json("vervar")
            tahun = grab_json("tahun")
            turvar = grab_json("turvar")
            turtahun = grab_json("turtahun")
            datacontent = grab_json("datacontent")
            return {
                "var_id": var_id,
                "url": url,
                "tahun": tahun,
                "turvar": turvar,
                "turtahun": turtahun,
                "vervar": vervar,
                "datacontent": datacontent,
            }
    raise RuntimeError(f"Could not extract BPS table for var_id={var_id}")


def clean_label(s: str) -> str:
    s = re.sub(r"<[^>]+>", "", s)
    return re.sub(r"\s+", " ", s).strip()


def main():
    os.makedirs("data/raw", exist_ok=True)
    records = {}  # bps_code (4-digit int) -> dict
    meta = {}

    for col, (vid, desc) in BPS_TABLES.items():
        tbl = extract_bps_table(vid)
        t_val = tbl["tahun"][0]["val"]
        t_lbl = tbl["tahun"][0]["label"]
        tv_val = tbl["turvar"][0]["val"]
        tt_val = tbl["turtahun"][0]["val"]
        dc = tbl["datacontent"]

        current_prov_code = None
        current_prov_name = None
        matched = 0

        for item in tbl["vervar"]:
            v = int(item["val"])
            lbl = clean_label(item["label"])
            # Province rows end with 00 (e.g. 1100 = ACEH); Indonesia = 0 or 9999
            if v == 0 or v >= 9900:
                continue
            if v % 100 == 0:
                current_prov_code = v // 100
                current_prov_name = lbl
                continue

            key = f"{v}{vid}{tv_val}{t_val}{tt_val}"
            val = dc.get(key)
            if val is None:
                continue
            matched += 1
            if v not in records:
                records[v] = {
                    "kode_bps": f"{v:04d}",
                    "kode_prov": f"{v // 100:02d}",
                    "provinsi": current_prov_name or "",
                    "kab_kota": lbl,
                }
            # Prefer non-empty province name from P0 table (cleanest hierarchy)
            if col == "p0_miskin" and current_prov_name:
                records[v]["provinsi"] = current_prov_name
                records[v]["kab_kota"] = lbl
            records[v][col] = val

        meta[col] = {
            "var_id": vid,
            "description": desc,
            "year": t_lbl,
            "matched_regencies": matched,
            "url": tbl["url"],
        }
        print(f"Fetched {col:20s} (ID={vid:4d}, year={t_lbl}): {matched} kab/kota")

    # Keep only valid 514 Kab/Kota present in P0_621 (official 2026 BPS poverty table)
    valid_codes = sorted(k for k, r in records.items() if "p0_miskin" in r)
    out_csv = "data/raw/bps_kabkota_2026.csv"
    fieldnames = ["kode_bps", "kode_prov", "provinsi", "kab_kota"] + list(BPS_TABLES.keys())
    with open(out_csv, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=fieldnames)
        w.writeheader()
        for k in valid_codes:
            w.writerow(records[k])

    with open("data/raw/bps_metadata.json", "w", encoding="utf-8") as f:
        json.dump(meta, f, indent=2, ensure_ascii=False)

    print(f"\nSaved {len(valid_codes)} regencies/cities to {out_csv}")


if __name__ == "__main__":
    main()
