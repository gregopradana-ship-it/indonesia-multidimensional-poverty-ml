"""
Fetch official World Bank poverty data (2021 PPP & National line) for ALL countries
worldwide (excluding World Bank regional/income aggregates) to establish Indonesia's
exact global rank and percentile.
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

INDICATORS = {
    "SI.POV.UMIC": ("pov_830_umic", "year_umic"),
    "SI.POV.LMIC": ("pov_420_lmic", "year_lmic"),
    "SI.POV.DDAY": ("pov_300_extreme", "year_extreme"),
    "SI.POV.NAHC": ("pov_national", "year_national"),
}


def get_json(url: str):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    return json.loads(urllib.request.urlopen(req, timeout=30, context=CTX).read().decode("utf-8"))


def fetch_countries():
    raw = get_json("https://api.worldbank.org/v2/country?format=json&per_page=400")
    countries = {}
    for item in raw[1]:
        if item.get("region", {}).get("id") == "Aggregates":
            continue
        iso3 = item.get("id")
        if not iso3:
            continue
        countries[iso3] = {
            "iso3": iso3,
            "country": item.get("name", "").strip(),
            "region": item.get("region", {}).get("value", "").strip(),
            "income_level": item.get("incomeLevel", {}).get("value", "").strip(),
        }
    return countries


def fetch_indicator_latest(ind_code: str, valid_iso3: set):
    latest = {}
    page = 1
    while True:
        url = (
            f"https://api.worldbank.org/v2/country/all/indicator/{ind_code}"
            f"?format=json&date=2015:2026&per_page=2000&page={page}"
        )
        raw = get_json(url)
        meta = raw[0]
        rows = raw[1] or []
        for r in rows:
            iso = r.get("countryiso3code")
            val = r.get("value")
            if iso not in valid_iso3 or val is None:
                continue
            yr = int(r["date"])
            if iso not in latest or yr > latest[iso][0]:
                latest[iso] = (yr, round(float(val), 2))
        if page >= int(meta.get("pages", 1)):
            break
        page += 1
    return latest


def main():
    os.makedirs("data/processed", exist_ok=True)
    countries = fetch_countries()
    valid_iso3 = set(countries.keys())

    ind_data = {}
    for ind_code in INDICATORS:
        ind_data[ind_code] = fetch_indicator_latest(ind_code, valid_iso3)

    rows_out = []
    for iso, info in countries.items():
        if iso not in ind_data["SI.POV.UMIC"]:
            continue
        row = dict(info)
        for ind_code, (vcol, ycol) in INDICATORS.items():
            if iso in ind_data[ind_code]:
                row[ycol], row[vcol] = ind_data[ind_code][iso]
            else:
                row[ycol], row[vcol] = "", ""
        rows_out.append(row)

    rows_out.sort(key=lambda r: float(r["pov_830_umic"]), reverse=True)
    for idx, r in enumerate(rows_out, start=1):
        r["rank_umic"] = idx

    out_path = "data/processed/global_poverty_worldbank_all_countries.csv"
    cols = [
        "rank_umic", "iso3", "country", "region", "income_level",
        "year_umic", "pov_830_umic",
        "year_lmic", "pov_420_lmic",
        "year_extreme", "pov_300_extreme",
        "year_national", "pov_national",
    ]
    with open(out_path, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=cols)
        w.writeheader()
        w.writerows(rows_out)

    n_total = len(rows_out)
    idn = next(r for r in rows_out if r["iso3"] == "IDN")
    n_below_idn = sum(1 for r in rows_out if float(r["pov_830_umic"]) < float(idn["pov_830_umic"]))
    pct_worse_than = round(n_below_idn / n_total * 100, 1)
    print(f"Saved {n_total} countries -> {out_path}")
    print(
        f"Indonesia: {idn['pov_830_umic']}% ({idn['year_umic']}) | "
        f"Rank #{idn['rank_umic']} tertinggi dari {n_total} negara "
        f"(lebih tinggi daripada {n_below_idn} negara / {pct_worse_than}% negara dunia)"
    )


if __name__ == "__main__":
    main()
