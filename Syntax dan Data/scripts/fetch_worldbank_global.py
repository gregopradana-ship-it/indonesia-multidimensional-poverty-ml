"""
Fetch official World Bank global poverty benchmark data (2021 PPP)
for cross-country comparison (Indonesia vs ASEAN, UMIC/G20 peers, World, & East Asia-Pacific).
Source: World Bank Open Data API (https://api.worldbank.org/v2/)
"""
import csv
import json
import os
import ssl
import urllib.request

CTX = ssl.create_default_context()
CTX.check_hostname = False
CTX.verify_mode = ssl.CERT_NONE

# Indonesia + ASEAN peers + Upper-Middle Income / G20 peers + Global/Regional benchmarks
COUNTRIES = {
    "IDN": ("Indonesia", "ASEAN / UMIC"),
    "MYS": ("Malaysia", "ASEAN / UMIC"),
    "THA": ("Thailand", "ASEAN / UMIC"),
    "VNM": ("Vietnam", "ASEAN / LMIC"),
    "PHL": ("Philippines", "ASEAN / LMIC"),
    "CHN": ("China", "East Asia / UMIC"),
    "IND": ("India", "South Asia / LMIC"),
    "BRA": ("Brazil", "G20 / UMIC"),
    "MEX": ("Mexico", "G20 / UMIC"),
    "ZAF": ("South Africa", "G20 / UMIC"),
    "TUR": ("Turkiye", "G20 / UMIC"),
    "EAS": ("East Asia & Pacific", "Regional Benchmark"),
    "WLD": ("World", "Global Benchmark"),
}

INDICATORS = {
    "SI.POV.DDAY": "pov_300_extreme",   # $3.00/day (2021 PPP)
    "SI.POV.LMIC": "pov_420_lmic",      # $4.20/day (2021 PPP)
    "SI.POV.UMIC": "pov_830_umic",      # $8.30/day (2021 PPP)
    "SI.POV.NAHC": "pov_national",      # National poverty line (%)
}


def fetch_indicator(ind_code: str):
    iso_str = ";".join(COUNTRIES.keys())
    url = f"https://api.worldbank.org/v2/country/{iso_str}/indicator/{ind_code}?format=json&date=2015:2026&per_page=1000"
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    raw = json.loads(urllib.request.urlopen(req, timeout=25, context=CTX).read().decode("utf-8"))
    return raw[1] if len(raw) > 1 and raw[1] else []


def main():
    os.makedirs("data/processed", exist_ok=True)
    panel = {}   # (iso, year) -> dict
    latest = {}  # (iso, col) -> (year, val)

    for ind_code, col in INDICATORS.items():
        rows = fetch_indicator(ind_code)
        for r in rows:
            val = r.get("value")
            if val is None:
                continue
            iso = r["countryiso3code"]
            if iso not in COUNTRIES:
                continue
            yr = int(r["date"])
            cname, grp = COUNTRIES[iso]
            key = (iso, yr)
            if key not in panel:
                panel[key] = {"iso3": iso, "country": cname, "group": grp, "year": yr}
            panel[key][col] = round(float(val), 2)
            if (iso, col) not in latest or yr > latest[(iso, col)][0]:
                latest[(iso, col)] = (yr, round(float(val), 2))

    # 1. Save longitudinal panel (2015-2025) for trend charts in Rmd & Dashboard
    panel_cols = ["iso3", "country", "group", "year"] + list(INDICATORS.values())
    out_panel = "data/processed/global_poverty_worldbank_panel_2015_2025.csv"
    with open(out_panel, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=panel_cols)
        w.writeheader()
        for k in sorted(panel.keys()):
            w.writerow({c: panel[k].get(c, "") for c in panel_cols})

    # 2. Save latest available snapshot per country for clean bar-chart comparison
    out_latest = "data/processed/global_poverty_worldbank_latest.csv"
    latest_cols = [
        "iso3", "country", "group",
        "year_umic", "pov_830_umic",
        "year_lmic", "pov_420_lmic",
        "year_extreme", "pov_300_extreme",
        "year_national", "pov_national",
    ]
    rows_latest = []
    for iso, (cname, grp) in COUNTRIES.items():
        row = {"iso3": iso, "country": cname, "group": grp}
        for col, ycol in [
            ("pov_830_umic", "year_umic"),
            ("pov_420_lmic", "year_lmic"),
            ("pov_300_extreme", "year_extreme"),
            ("pov_national", "year_national"),
        ]:
            if (iso, col) in latest:
                row[ycol], row[col] = latest[(iso, col)]
            else:
                row[ycol], row[col] = "", ""
        rows_latest.append(row)

    rows_latest.sort(key=lambda r: float(r["pov_830_umic"]) if r["pov_830_umic"] != "" else -1, reverse=True)
    with open(out_latest, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=latest_cols)
        w.writeheader()
        w.writerows(rows_latest)

    print(f"Saved {len(panel)} panel rows -> {out_panel}")
    print(f"Saved {len(rows_latest)} country snapshots -> {out_latest}\n")
    print(f"{'Country':22s} | {'$8.30 UMIC':>10s} (Yr) | {'$4.20 LMIC':>10s} | {'$3.00 Ext':>9s} | {'National':>8s}")
    print("-" * 74)
    for r in rows_latest:
        u = f"{r['pov_830_umic']:>6.2f}%" if r['pov_830_umic'] != "" else "    —  "
        uy = f"({r['year_umic']})" if r['year_umic'] != "" else "      "
        l = f"{r['pov_420_lmic']:>6.2f}%" if r['pov_420_lmic'] != "" else "    —  "
        e = f"{r['pov_300_extreme']:>6.2f}%" if r['pov_300_extreme'] != "" else "    —  "
        n = f"{r['pov_national']:>6.2f}%" if r['pov_national'] != "" else "    —  "
        print(f"{r['country']:22s} | {u} {uy} | {l:>10s} | {e:>9s} | {n:>8s}")


if __name__ == "__main__":
    main()
