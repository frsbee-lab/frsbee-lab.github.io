#!/usr/bin/env python3
"""Species profile pilot ("Plates"): builds the figures and starter pages under bombus/.

Run from the repo root:   python3 scripts/make_species_pages.py
(Python 3 standard library only.)

Reads the 08_*.csv / 08_counties.geojson files written by scripts/08_website_export.R in the\ncolorado-bumble-bees project (copied into data/species/). Only species in PILOT get pages.
Writes, for each species (e.g. bombus/huntii/):
  _fig-range.md, _fig-flight.md, _fig-zones.md   figures - REWRITTEN every run, don't hand-edit
  index.qmd                                       the page - written ONLY IF IT DOESN'T EXIST,
                                                  so your hand edits are never overwritten
To regenerate a page from scratch, delete its index.qmd and run this again.
"""
import csv, json, math, os, random, datetime

INK = "#222019"; SEP = "#3A2F24"; MUST = "#D9A23B"; RUST = "#A6402B"; OLV = "#6F7A35"; TEAL = "#2F6F73"
PILOT = ["Bombus huntii", "Bombus occidentalis", "Bombus kirbiellus", "Bombus insularis"]   # species that get pages

def _num(v):
    if v in ("", "NA", None): return None
    if v in ("TRUE", "FALSE"): return v == "TRUE"
    try:
        f = float(v); return int(f) if f.is_integer() and "." not in v else f
    except ValueError:
        return v

def load_data():
    """Read the files written by 08_website_export.R in the colorado-bumble-bees project."""
    sp_dir = "data/species"
    prof = {r["species"]: {k: _num(v) for k, v in r.items()} for r in csv.DictReader(open(f"{sp_dir}/08_species_profiles.csv"))}
    # trend results: from the export if present, otherwise from the earlier dashboard extract
    old = json.load(open(f"{sp_dir}/pilot-profiles.json"))["profiles"] if os.path.exists(f"{sp_dir}/pilot-profiles.json") else {}
    for sp, p in prof.items():
        if p.get("trend") is not None:
            p["trend"] = {k: p.get(k) for k in ["trend", "main_or", "main_lo", "main_hi", "n_agree", "n_checks",
                                                 "share_historical", "share_recent", "events_historical", "events_recent"]}
        else:
            p["trend"] = old.get(sp, {}).get("trend", {"trend": "too few events to model"})
        p["photo"] = {"file": f"images/species/{p['photo_file']}", "attribution": p.get("photo_attribution") or "",
                      "url": p.get("photo_url") or ""} if p.get("photo_file") else None
        for k in ["queen_mm", "worker_mm", "female_mm", "male_mm"]:
            if isinstance(p.get(k), (int, float)): p[k] = str(p[k])
    county = {}
    for r in csv.DictReader(open(f"{sp_dir}/08_county_species.csv")):
        county.setdefault(r["species"], {})[r["county_fips"].zfill(5)] = [int(r["events"]), int(r["records"])]
    totals = {r["county_fips"].zfill(5): [int(r["species"]), int(r["events"]), int(r["records"])]
              for r in csv.DictReader(open(f"{sp_dir}/08_county_totals.csv"))}
    flight = {}
    for r in csv.DictReader(open(f"{sp_dir}/08_flight_doy.csv")):
        flight.setdefault(r["species"], {}).setdefault(r["caste_group"], []).append((int(r["doy"]), int(r["events"])))
    geo = {}
    for f in json.load(open(f"{sp_dir}/08_counties.geojson"))["features"]:
        g = f["geometry"]; polys = [g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"]
        geo[f["properties"]["county_fips"]] = [ring for poly in polys for ring in poly[:1]]
    # optional 10 km grid (sharper maps); falls back to county totals if absent
    grid = gtot = None
    if os.path.exists(f"{sp_dir}/08_grid10km_species.csv"):
        grid = {}
        for r in csv.DictReader(open(f"{sp_dir}/08_grid10km_species.csv")):
            grid.setdefault(r["species"], {})[(r["cell_x"], r["cell_y"])] = (float(r["cell_lon"]), float(r["cell_lat"]), int(r["events"]))
        gt_rows = list(csv.DictReader(open(f"{sp_dir}/08_grid10km_totals.csv")))
        gtot = {(r["cell_x"], r["cell_y"]): int(r["events"]) for r in gt_rows}
        gcells = {(r["cell_x"], r["cell_y"]): (float(r["cell_lon"]), float(r["cell_lat"])) for r in gt_rows}
        gspn = {(r["cell_x"], r["cell_y"]): int(r["species"]) for r in gt_rows}
    return {"profiles": prof, "county_events": county, "rich": {"all": totals}, "flight": flight, "grid": grid, "grid_totals": gtot, "grid_cells": gcells if grid else None, "grid_species_n": gspn if grid else {}}, geo

DATA, GEO = load_data()
X0, X1, Y0, Y1 = -109.06, -102.04, 36.99, 41.01

def fmt(n): return f"{int(round(n)):,}"
def doy(d): return (datetime.date(2001, 1, 1) + datetime.timedelta(days=int(d) - 1)).strftime("%b %-d")
def esc(s): return str(s).replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")

def pip(x, y, r):
    ins = False
    for i in range(len(r)):
        (x1, y1), (x2, y2) = r[i], r[(i + 1) % len(r)]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1 + 1e-12) + x1:
            ins = not ins
    return ins

# Approximate crest lines of Colorado's main ranges (lon, lat), for decorative hachures
RANGES = {
    "Front Range":      [(-105.80, 40.98), (-105.70, 40.50), (-105.62, 40.05), (-105.66, 39.65), (-105.40, 39.35), (-105.10, 38.84)],
    "Park Range":       [(-106.75, 40.98), (-106.68, 40.55), (-106.55, 40.25)],
    "Never Summer":     [(-105.92, 40.55), (-105.86, 40.30)],
    "Gore Range":       [(-106.40, 40.00), (-106.20, 39.62)],
    "Flat Tops":        [(-107.35, 40.06), (-107.05, 39.88)],
    "Mosquito Range":   [(-106.12, 39.40), (-106.02, 38.95)],
    "Sawatch Range":    [(-106.50, 39.45), (-106.38, 38.95), (-106.25, 38.45)],
    "Elk Mts.":         [(-107.30, 39.20), (-106.88, 38.98)],
    "West Elk Mts.":    [(-107.45, 38.78), (-107.05, 38.70)],
    "Grand Mesa":       [(-108.22, 39.06), (-107.82, 39.02)],
    "San Juan Mts.":    [(-108.15, 37.70), (-107.75, 37.95), (-107.35, 37.92), (-107.00, 37.72), (-106.70, 37.45)],
    "La Garita Mts.":   [(-106.95, 38.05), (-106.65, 37.90)],
    "Sangre de Cristo": [(-105.95, 38.45), (-105.62, 37.95), (-105.45, 37.50), (-105.22, 37.00)],
    "Wet Mts.":         [(-105.20, 38.30), (-105.00, 37.90)],
}
LABELS = {"Front Range": (-105.35, 40.55, -75), "San Juan Mts.": (-107.55, 37.62, 0),
          "Sawatch Range": (-106.72, 38.80, -78), "Sangre de Cristo": (-105.20, 37.62, -62)}

def range_map(sp, seed=1):
    W, H, pad = 460, 340, 26
    X = lambda lo: pad + (lo - X0) / (X1 - X0) * (W - 2 * pad)
    Y = lambda la: pad + (Y1 - la) / (Y1 - Y0) * (H - 2 * pad)
    if DATA.get("grid") and sp in DATA["grid"]:
        # 10 km cells: weight each occupied cell by the species' share of all bumble bee events there
        cells = DATA["grid"][sp]; gt = DATA["grid_totals"]
        share = {k: (e + 0.5) / (gt.get(k, e) + 5) for k, (_, _, e) in cells.items()}
        smax = max(share.values())
        pts = [(lo, la, math.sqrt(share[k] / smax)) for k, (lo, la, _) in cells.items()]
        bw = 0.16
        # where sampled: share of nearby sampled cells where the species was found (outer range line)
        allc = DATA["grid_cells"]
        occ_pts = [(lo, la, 1.0 if k in cells else 0.0) for k, (lo, la) in allc.items()]
    else:
        # county totals: weight counties by how common the species is among ALL bumble bee
        # collecting events there, then scatter weighted points inside each county
        cs = DATA["county_events"][sp]; tot = DATA["rich"]["all"]
        frac = {f: (v[0] + 0.5) / (tot[f][1] + 8) for f, v in cs.items() if f in tot}
        fmax = max(frac.values())
        random.seed(seed); pts = []
        for fid, rings in GEO.items():
            if fid not in frac: continue
            w = 6 * math.sqrt(frac[fid] / fmax) + 0.4
            r = max(rings, key=len); xs = [p[0] for p in r]; ys = [p[1] for p in r]
            k = tries = 0
            while k < int(5 * w) and tries < 2000:
                tries += 1
                px, py = random.uniform(min(xs), max(xs)), random.uniform(min(ys), max(ys))
                if pip(px, py, r): pts.append((px, py, 1.0)); k += 1
        bw = 0.26
        occ_pts = None
    nx, ny = 120, 70
    grid = [[0.0] * nx for _ in range(ny)]
    for j in range(ny):
        la = Y1 - (j + .5) / ny * (Y1 - Y0)
        for i in range(nx):
            lo = X0 + (i + .5) / nx * (X1 - X0); s = 0
            for px, py, w in pts:
                dx = (lo - px) * math.cos(math.radians(39)); dy = la - py; d2 = dx * dx + dy * dy
                if d2 < 9 * bw * bw: s += w * math.exp(-d2 / (2 * bw * bw))
            grid[j][i] = s
    mx = max(max(r) for r in grid) or 1
    occ = None
    if occ_pts:
        obw = 0.2; occ = [[0.0] * nx for _ in range(ny)]
        for j in range(ny):
            la = Y1 - (j + .5) / ny * (Y1 - Y0)
            for i in range(nx):
                lo = X0 + (i + .5) / nx * (X1 - X0); num = den = 0
                for px, py, o_ in occ_pts:
                    dx = (lo - px) * math.cos(math.radians(39)); dy = la - py; d2 = dx * dx + dy * dy
                    if d2 < 9 * obw * obw:
                        kk = math.exp(-d2 / (2 * obw * obw)); num += o_ * kk; den += kk
                occ[j][i] = num / den if den > 0.6 else 0
    o = [f'<svg viewBox="0 0 {W} {H}" class="sp-map" role="img" aria-label="General range of {esc(sp)} in Colorado">']
    for la in [37, 38, 39, 40, 41]:
        o.append(f'<line x1="{pad}" x2="{W-pad}" y1="{Y(la):.1f}" y2="{Y(la):.1f}" stroke="{SEP}" stroke-width=".4" stroke-dasharray="1 3"/>'
                 f'<text x="{pad-4}" y="{Y(la)+3:.1f}" text-anchor="end" class="ax">{la}°</text>')
    for lo in range(-109, -102):
        o.append(f'<line y1="{pad}" y2="{H-pad}" x1="{X(lo):.1f}" x2="{X(lo):.1f}" stroke="{SEP}" stroke-width=".4" stroke-dasharray="1 3"/>'
                 f'<text y="{H-pad+12}" x="{X(lo):.1f}" text-anchor="middle" class="ax">{-lo}°</text>')
    # mountain hachures: short strokes on both sides of each crest, fading outward
    random.seed(99)
    for name, line in RANGES.items():
        P = [(X(a), Y(b)) for a, b in line]
        for (ax, ay), (bx, by) in zip(P, P[1:]):
            L = math.hypot(bx - ax, by - ay); ux, uy = (bx - ax) / L, (by - ay) / L; nxv, nyv = -uy, ux
            t = 0
            while t < L:
                cx, cy = ax + ux * t, ay + uy * t
                for side in (1, -1):
                    ln = random.uniform(4, 9)
                    o.append(f'<path d="M{cx+side*nxv*1.2:.1f},{cy+side*nyv*1.2:.1f} l{side*nxv*ln+ux*1.2:.1f},{side*nyv*ln+uy*1.2:.1f}" '
                             f'stroke="{SEP}" stroke-width="1" opacity=".5"/>')
                t += random.uniform(2.2, 3.4)
    # hatched range (diagonal hatching; cross-hatched where most common) with an inked outline
    cw, ch = (W - 2 * pad) / nx, (H - 2 * pad) / ny
    cells = lambda t: "".join(f'<rect x="{pad+i*cw-.6:.1f}" y="{pad+j*ch-.6:.1f}" width="{cw+1.2:.1f}" height="{ch+1.2:.1f}"/>'
                              for j in range(ny) for i in range(nx) if grid[j][i] / mx >= t)
    sid = sp.split()[1]
    OCC_T = 0.22
    outer = ("".join(f'<rect x="{pad+i*cw-.6:.1f}" y="{pad+j*ch-.6:.1f}" width="{cw+1.2:.1f}" height="{ch+1.2:.1f}"/>'
                     for j in range(ny) for i in range(nx) if occ[j][i] >= OCC_T or grid[j][i] / mx >= 0.25)
             if occ else cells(0.12))
    goo = '<feGaussianBlur stdDeviation="3.2"/><feColorMatrix type="matrix" values="1 0 0 0 0 0 1 0 0 0 0 0 1 0 0 0 0 0 22 -10"/>'
    o.append(f'''<defs><filter id="goo-{sid}" x="-5%" y="-5%" width="110%" height="110%">{goo}</filter>
<filter id="edge-{sid}" x="-5%" y="-5%" width="110%" height="110%"><feGaussianBlur stdDeviation="3.2"/><feColorMatrix type="matrix" values="1 0 0 0 0 0 1 0 0 0 0 0 1 0 0 0 0 0 22 -10" result="b"/><feMorphology in="b" operator="erode" radius="1.2" result="e"/><feComposite in="b" in2="e" operator="out"/></filter>
<pattern id="h1-{sid}" width="6" height="6" patternUnits="userSpaceOnUse" patternTransform="rotate(40)"><line x1="0" y1="0" x2="0" y2="6" stroke="{RUST}" stroke-width="1.4"/></pattern>
<pattern id="h2-{sid}" width="6" height="6" patternUnits="userSpaceOnUse" patternTransform="rotate(-40)"><line x1="0" y1="0" x2="0" y2="6" stroke="{RUST}" stroke-width="1.4"/></pattern>
<mask id="m1-{sid}"><g fill="white" filter="url(#goo-{sid})">{outer}</g></mask>
<mask id="m2-{sid}"><g fill="white" filter="url(#goo-{sid})">{cells(0.45)}</g></mask></defs>''')
    o.append(f'<rect width="{W}" height="{H}" fill="url(#h1-{sid})" opacity=".55" mask="url(#m1-{sid})"/>'
             f'<rect width="{W}" height="{H}" fill="url(#h2-{sid})" opacity=".7" mask="url(#m2-{sid})"/>'
             f'<g fill="{SEP}" filter="url(#edge-{sid})" opacity=".9">{outer}</g>')
    for name, (lo, la, rot) in LABELS.items():
        o.append(f'<text transform="translate({X(lo):.1f} {Y(la):.1f}) rotate({rot})" class="rng" paint-order="stroke" stroke="#F4EAD5" stroke-width="2.5" text-anchor="middle">{name.upper()}</text>')
    cd = [(-106.86, 41.0), (-106.7, 40.6), (-106.6, 40.38), (-106.2, 40.45), (-105.85, 40.45), (-105.75, 40.2), (-105.78, 39.8),
          (-105.9, 39.6), (-106.06, 39.36), (-106.2, 39.0), (-106.33, 38.5), (-106.6, 38.15), (-106.9, 37.9), (-107.1, 37.75),
          (-106.8, 37.48), (-106.6, 37.2), (-106.48, 37.0)]
    o.append('<polyline points="' + " ".join(f"{X(a):.1f},{Y(b):.1f}" for a, b in cd) +
             f'" fill="none" stroke="{SEP}" stroke-width="1.2" stroke-dasharray="6 3 1.5 3"/>')
    for name, lo, la, anc, dx in [("Fort Collins", -105.08, 40.585, "start", 6), ("Denver", -104.99, 39.74, "start", 6),
                                  ("Colo. Springs", -104.82, 38.83, "start", 6), ("Pueblo", -104.61, 38.25, "start", 6),
                                  ("Grand Junction", -108.55, 39.06, "start", 6), ("Durango", -107.88, 37.27, "start", 6),
                                  ("Steamboat Spr.", -106.83, 40.48, "end", -6), ("Gunnison", -106.93, 38.55, "end", -6),
                                  ("Alamosa", -105.87, 37.47, "start", 6), ("Lamar", -102.62, 38.09, "end", -6)]:
        o.append(f'<circle cx="{X(lo):.1f}" cy="{Y(la):.1f}" r="2.6" fill="#FBF6EA" stroke="{SEP}" stroke-width="1.2"/>'
                 f'<text x="{X(lo)+dx:.1f}" y="{Y(la)+3.5:.1f}" text-anchor="{anc}" class="town" paint-order="stroke" stroke="#F4EAD5" stroke-width="3">{name}</text>')
    o.append(f'<rect x="{X(X0):.1f}" y="{Y(Y1):.1f}" width="{X(X1)-X(X0):.1f}" height="{Y(Y0)-Y(Y1):.1f}" fill="none" stroke="{SEP}" stroke-width="2.2"/>'
             f'<rect x="{X(X0)-4:.1f}" y="{Y(Y1)-4:.1f}" width="{X(X1)-X(X0)+8:.1f}" height="{Y(Y0)-Y(Y1)+8:.1f}" fill="none" stroke="{SEP}" stroke-width=".7"/>')
    ax, ay = W - pad - 22, pad + 30
    o.append(f'<path d="M{ax},{ay-20} l6,20 l-6,-5 l-6,5 z" fill="{SEP}"/><text x="{ax}" y="{ay+12}" text-anchor="middle" class="lab">N</text>')
    mi = lambda m: m / (69 * math.cos(math.radians(39))) / (X1 - X0) * (W - 2 * pad)
    sx, sy = W - pad - 12 - mi(100), H - pad - 12
    o.append(f'<path d="M{sx:.1f},{sy} h{mi(100):.1f}" stroke="{SEP}" stroke-width="1.5"/>'
             f'<path d="M{sx:.1f},{sy-3} v6 M{sx+mi(50):.1f},{sy-3} v6 M{sx+mi(100):.1f},{sy-3} v6" stroke="{SEP}"/>'
             f'<text x="{sx+mi(50):.1f}" y="{sy-6}" text-anchor="middle" class="ax">100 miles</text></svg>')
    return "".join(o)

def flight(p, sp):
    """Seasonal activity per caste: kernel-smoothed collecting events by day of year (Gaussian, ~10-day
    bandwidth, wider for small samples). Each curve is scaled to its own peak, so shapes compare, not counts."""
    W, H, L, R, T, B, lo, hi = 460, 220, 18, 14, 30, 34, 45, 320
    X = lambda d: L + (d - lo) / (hi - lo) * (W - L - R)
    rows = [("queens", "queen", RUST), ("workers", "worker", MUST), ("males", "male", TEAL)]
    if p["cuckoo"]: rows = [("females", "female", RUST), ("males", "male", TEAL)]
    fl = DATA["flight"].get(sp, {})
    rows = [r for r in rows if sum(n for _, n in fl.get(r[1], [])) >= 8] or [("all records", "all", SEP)]
    base = H - B
    o = [f'<svg viewBox="0 0 {W} {H}" class="sp-flight" role="img" aria-label="Seasonal activity by caste">']
    for mname, d in [("Mar", 60), ("Apr", 91), ("May", 121), ("Jun", 152), ("Jul", 182), ("Aug", 213), ("Sep", 244), ("Oct", 274), ("Nov", 305)]:
        o.append(f'<line x1="{X(d):.1f}" x2="{X(d):.1f}" y1="{base}" y2="{base+5}" stroke="{SEP}"/>'
                 f'<text x="{X(d+15):.1f}" y="{base+19}" text-anchor="middle" class="ax">{mname}</text>')
    labels = []
    for k, (lab, key, col) in enumerate(rows):
        pts = fl.get(key, []); n = sum(c for _, c in pts)
        bw = max(9.0, 30.0 / n ** 0.35)
        ys = []
        for d in range(lo, hi + 1, 2):
            ys.append(sum(c * math.exp(-0.5 * ((d - x) / bw) ** 2) for x, c in pts))
        mx = max(ys) or 1; hpk = (H - T - B) * 0.92
        coords = [(X(d), base - hpk * y / mx) for d, y in zip(range(lo, hi + 1, 2), ys)]
        path = f"M{X(lo):.1f},{base} " + " ".join(f"L{x:.1f},{y:.1f}" for x, y in coords) + f" L{X(hi):.1f},{base} Z"
        pk = max(range(len(ys)), key=lambda i: ys[i]); px, py = coords[pk]
        o.append(f'<path d="{path}" fill="{col}" fill-opacity=".32" stroke="{col}" stroke-width="2">'
                 f'<title>{lab.capitalize()}: {fmt(n)} collecting events</title></path>')
        labels.append((px, py, lab, col, n))
    # labels at each curve's peak, nudged so they don't overlap
    labels.sort(key=lambda t: t[0]); placed = []
    for px, py, lab, col, n in labels:
        y = py - 7
        while any(abs(px - qx) < 115 and abs(y - qy) < 13 for qx, qy in placed): y -= 13
        placed.append((px, y))
        o.append(f'<text x="{px:.1f}" y="{max(y, 11):.1f}" text-anchor="middle" class="lab it" fill="{col}" paint-order="stroke" '
                 f'stroke="#F4EAD5" stroke-width="3">{lab} <tspan font-size="10" font-style="normal">({fmt(n)})</tspan></text>')
    o.append(f'<line x1="{L}" x2="{W-R}" y1="{base}" y2="{base}" stroke="{SEP}" stroke-width="1.5"/>')
    return "".join(o) + "</svg>"

# Approximate Colorado life-zone boundaries (m) used to draw the mountain; the percentages come from the data
ZONES = [("plains", "Plains", MUST, 1000, 1830), ("foothills", "Foothills", OLV, 1830, 2440),
         ("montane", "Montane", TEAL, 2440, 2900), ("subalpine", "Subalpine", "#1E4A4D", 2900, 3500),
         ("alpine", "Alpine", "#8F8670", 3500, 4500)]
# Mountain silhouette as seen facing north: Western Slope on the left (stays fairly high),
# Front Range dropping to the plains on the right.
PROFILE = [(0, 2050), (.06, 2250), (.12, 2520), (.18, 2820), (.23, 3180), (.27, 3560), (.30, 3880), (.325, 4300), (.345, 4110),
           (.365, 4190), (.40, 3820), (.45, 3350), (.51, 2900), (.57, 2480), (.63, 2120), (.69, 1860), (.78, 1620), (.88, 1440), (1, 1260)]

def zones(p):
    """Life zones drawn as a mountain in profile: each band is shaded by the share of locations in it."""
    W, H, L, R, T, B = 560, 250, 150, 118, 12, 20
    E0, E1 = 1200, 4400
    X = lambda f: L + f * (W - L - R); Y = lambda e: T + (E1 - e) / (E1 - E0) * (H - T - B)
    mt = "M" + " L".join(f"{X(f):.1f},{Y(e):.1f}" for f, e in PROFILE) + f" L{X(1):.1f},{Y(E0):.1f} L{X(0):.1f},{Y(E0):.1f} Z"
    pmax = max(p["pct_zone_" + k] for k, *_ in ZONES) or 1
    o = [f'<svg viewBox="0 0 {W} {H}" class="sp-zones" role="img" aria-label="Share of locations in each life zone">',
         f'<defs><clipPath id="mt"><path d="{mt}"/></clipPath></defs>']
    for k, lab, col, lo, hi in ZONES:
        pct = p["pct_zone_" + k]; op = 0.08 + 0.92 * (pct / pmax) ** 0.8
        o.append(f'<rect x="{L}" y="{Y(min(hi, E1)):.1f}" width="{W-L-R}" height="{Y(max(lo, E0))-Y(min(hi, E1)):.1f}" fill="{col}" '
                 f'fill-opacity="{op:.2f}" clip-path="url(#mt)"><title>{lab}: {pct:.0f}% of locations</title></rect>')
        if lo > E0: o.append(f'<line x1="{L}" x2="{W-R}" y1="{Y(lo):.1f}" y2="{Y(lo):.1f}" stroke="{SEP}" stroke-width=".6" stroke-dasharray="2 3" clip-path="url(#mt)"/>')
        ym = Y((max(lo, E0) + min(hi, E1)) / 2)
        o.append(f'<text x="{W-R+10}" y="{ym+4:.1f}" class="lab">{lab} <tspan font-weight="700">{pct:.0f}%</tspan></text>'
                 f'<line x1="{W-R+2}" x2="{W-R+7}" y1="{ym:.1f}" y2="{ym:.1f}" stroke="{SEP}"/>')
    # a few trees between foothills and treeline
    random.seed(5)
    for f, e in PROFILE:
        pass
    for t in range(26):
        f = random.uniform(.05, .72); ground = None
        for (f1, e1), (f2, e2) in zip(PROFILE, PROFILE[1:]):
            if f1 <= f <= f2: ground = e1 + (e2 - e1) * (f - f1) / (f2 - f1)
        if ground is None or not (2100 < ground < 3450): continue
        x, y = X(f), Y(ground); h = random.uniform(7, 11)
        o.append(f'<path d="M{x:.1f},{y-h:.1f} l{-h*.32:.1f},{h:.1f} h{h*.64:.1f} z" fill="{OLV}" opacity=".75"/>')
    o.append(f'<path d="{mt}" fill="none" stroke="{SEP}" stroke-width="1.8" stroke-linejoin="round"/>')
    # elevation axis (m, with ft)
    for e in [1500, 2000, 2500, 3000, 3500, 4000]:
        o.append(f'<line x1="{L-4}" x2="{L}" y1="{Y(e):.1f}" y2="{Y(e):.1f}" stroke="{SEP}"/><text x="{L-7}" y="{Y(e)+3.5:.1f}" text-anchor="end" class="ax">{e:,} m ({round(e*3.281, -2):,.0f} ft)</text>')
    o.append(f'<line x1="{L}" x2="{L}" y1="{Y(E1):.1f}" y2="{Y(E0):.1f}" stroke="{SEP}"/>'
)
    # where this species is found: bracket (middle 90%) + median
    a, m, b = p["elev_p05_m"], p["elev_median_m"], p["elev_p95_m"]
    xb = L + 10
    o.append(f'<line x1="{xb}" x2="{xb}" y1="{Y(b):.1f}" y2="{Y(a):.1f}" stroke="{RUST}" stroke-width="5" stroke-linecap="round">'
             f'<title>Middle 90% of locations: {fmt(a)}–{fmt(b)} m</title></line>'
             f'<line x1="{xb}" x2="{X(.98):.1f}" y1="{Y(m):.1f}" y2="{Y(m):.1f}" stroke="{RUST}" stroke-width="1.4" stroke-dasharray="5 3"/>'
             f'<circle cx="{xb}" cy="{Y(m):.1f}" r="4.5" fill="#FBF6EA" stroke="{RUST}" stroke-width="2"/>'
             f'<text x="{xb+8}" y="{Y(m)-5:.1f}" class="lab it" fill="{RUST}" paint-order="stroke" stroke="#F4EAD5" stroke-width="3">median {fmt(m)} m ({fmt(m*3.281)} ft)</text>')
    return "".join(o) + "</svg>"

AUTH = {"Bombus huntii": "Greene, 1860", "Bombus occidentalis": "Greene, 1858", "Bombus kirbiellus": "Curtis, 1835", "Bombus insularis": "(Smith, 1861)"}

def page(sp, p, slug):
    t = p["trend"]; tr = t.get("trend", "")
    if t.get("main_or") in (None, "NA") or tr == "too few events to model":
        trend_md = f"Too few records to estimate a trend ({t.get('events_historical', 0)} collecting events before 2000, {t.get('events_recent', 0)} since 2015)."
    else:
        word, cls = {"consistent increase": ("INCREASING", "up"), "consistent decline": ("DECLINING", "down"), "unclear": ("NO CLEAR TREND", "flat")}[tr]
        trend_md = (f"[{word}]{{.sp-stamp .{cls}}}\n\n"
                    f"Share of Colorado bumble bee records: **{t['share_historical']*100:.0f}%** before 2000 → **{t['share_recent']*100:.0f}%** since 2015, "
                    f"comparing like-for-like places and data sources (odds ratio {t['main_or']:.2f}, 95% CI {t['main_lo']:.2f}–{t['main_hi']:.2f}; "
                    f"{t['n_agree']} of {t['n_checks']} checks agree).\n\n[Change in share of records, not population size.]{{.sp-small}}")
    mm = " · ".join(x for x in [f'queen {p["queen_mm"]} mm' if p["queen_mm"] else "", f'worker {p["worker_mm"]} mm' if p["worker_mm"] else "",
                                f'female {p["female_mm"]} mm' if p["female_mm"] else "", f'male {p["male_mm"]} mm' if p["male_mm"] else ""] if x)
    nesting = p["nesting_wright"] or p["nesting"]
    rows = [("Size", f'{p["size_class"]} ({mm})'), ("Tongue", p["tongue_length"]),
            ("Nesting", "none of its own (lays eggs in other bumble bees' nests)" if p["cuckoo"] else nesting),
            ("Males find mates by", p["mate_search"]), ("Habitat", p["habitat"]), ("Range", p["range_status"]),
            ("Hosts" if p["cuckoo"] else "Cuckoo parasites", p["hosts"] if p["cuckoo"] else p["social_parasites"])]
    traits = "\n".join(f"| {a} | {b} |" for a, b in rows if b and b != "unknown")
    stamps = " ".join(x for x in [f'[{p["co_srank"]} Colorado]{{.sp-stamp}}' if p["co_srank"] else "",
                                  f'[IUCN {p["iucn_code"]}]{{.sp-stamp}}' if p["iucn_code"] else "",
                                  "[Cuckoo]{.sp-stamp}" if p["cuckoo"] else ""] if x)
    flowers = ", ".join(f"*{g.strip()}*" for g in (p["food_plants"] or "").split(",") if g.strip())
    ph = p["photo"]
    return f'''---
pagetitle: "{sp} · FRSBEE Lab"
description: "{p["common_name"]}: Colorado range, flight season, and natural history (draft)."
search: false
image: ../../{ph["file"]}
# PILOT species profile. Edit anything below freely; the figures come from the _fig-*.md files
# (regenerated by scripts/make_species_pages.py, which never overwrites this page).
---

::: {{.sp}}
[PLATE {p["rank"]}]{{.sp-plate}}

[*{sp}* {AUTH.get(sp, "")}]{{.sp-name}}

[{p["common_name"]} · subgenus *{p["subgenus"]}*]{{.sp-common}}

{stamps}

:::: {{.sp-top}}
::::: {{.sp-photo}}
![]({"../../" + ph["file"]}){{fig-alt="{sp}"}}

[{esc(ph["attribution"]).replace("(c)", "©")} · [iNaturalist ↗]({ph["url"]})]{{.sp-credit}}
:::::

::::: {{.sp-label}}
[COLORADO RECORDS]{{.sp-label-h}}

```{{=html}}
<div class="sp-stats"><div><b>{fmt(p["n_records"])}</b>records</div><div><b>{fmt(p["n_events"])}</b>collecting events</div><div><b>{p["n_counties"]}</b>of 64 counties</div><div><b>{p["first_year"]}–{p["last_year"]}</b>years</div></div>
```

[#{p["rank"]} of 24 Colorado species by records ({p["pct_of_records"]:.1f}% of all bumble bee records).]{{.sp-small}}

| | |
|---|---|
{traits}
: {{.sp-traits}}
:::::
::::

### Notes

*ID tips and lab notes coming soon.*

:::: {{.sp-grid}}
::::: {{}}
### Fig. 1. General range in Colorado
{{{{< include _fig-range.md >}}}}

[Hatching shows the general range (smoothed from records in 10 km squares), cross-hatched where it makes up the largest share of bumble bees recorded. Left blank where too few bumble bees of any kind have been recorded.]{{.sp-small}}
:::::

::::: {{}}
### Fig. 2. When it flies
{{{{< include _fig-flight.md >}}}}

[Collecting events through the season, smoothed; each curve is scaled to its own peak (number of events in brackets).]{{.sp-small}}

### Fig. 3. Life zones
{{{{< include _fig-zones.md >}}}}
:::::
::::

### Trend

{trend_md}

### Flowers visited

[{flowers}]{{.sp-flowers}}

[Sources: Williams et al. (2014); Wright et al. (2017); NatureServe; Hatfield et al. (2015); records from BBNA, GBIF and iNaturalist.]{{.sp-src}}
:::
'''

# ---- Landing page (bombus/index.qmd) -------------------------------------------------------------
ZONE_COL = {k: c for k, _, c, _, _ in [("plains", "", MUST, 0, 0), ("foothills", "", OLV, 0, 0), ("montane", "", TEAL, 0, 0),
                                         ("subalpine", "", "#1E4A4D", 0, 0), ("alpine", "", "#8F8670", 0, 0)]}
ZB = [("plains", 1830), ("foothills", 2440), ("montane", 2900), ("subalpine", 3500), ("alpine", 9999)]
def zone_of(e): return next(z for z, hi in ZB if e < hi)
def epithet(sp): return sp.split()[1]

def bee_icon(size=64, col=MUST):
    """Generic placeholder bee (until the artist's drawings arrive)."""
    return (f'<svg viewBox="0 0 64 64" width="{size}" height="{size}" class="sp-bee" aria-hidden="true">'
            f'<ellipse cx="22" cy="20" rx="13" ry="8" fill="#FBF6EA" stroke="{SEP}" stroke-width="1.6" transform="rotate(-25 22 20)"/>'
            f'<ellipse cx="42" cy="20" rx="13" ry="8" fill="#FBF6EA" stroke="{SEP}" stroke-width="1.6" transform="rotate(25 42 20)"/>'
            f'<ellipse cx="32" cy="38" rx="13" ry="17" fill="{col}" stroke="{SEP}" stroke-width="2"/>'
            f'<path d="M20 34 h24 M19.5 42 h25" stroke="{SEP}" stroke-width="5"/>'
            f'<circle cx="32" cy="19" r="7" fill="{SEP}"/>'
            f'<path d="M28 13 q-4 -7 -8 -8 M36 13 q4 -7 8 -8" stroke="{SEP}" stroke-width="1.6" fill="none" stroke-linecap="round"/></svg>')

def elevation_ladder(profs):
    """All species sorted by median elevation: bar = middle 90% of locations, dot = median, over life-zone bands."""
    sp_sorted = sorted(profs, key=lambda sp: profs[sp]["elev_median_m"] or 0)
    n = len(sp_sorted); W, H, L, R, T, B = 900, 390, 150, 46, 14, 100
    E0, E1 = 1200, 4300
    X = lambda i: L + (i + .5) * (W - L - R) / n; Y = lambda e: T + (E1 - e) / (E1 - E0) * (H - T - B)
    o = [f'<svg viewBox="0 0 {W} {H}" class="sp-ladder" role="img" aria-label="Colorado bumble bees by elevation">']
    lo = E0
    for z, hi in ZB:
        top = min(hi, E1)
        o.append(f'<rect x="{L}" y="{Y(top):.1f}" width="{W-L-R}" height="{Y(lo)-Y(top):.1f}" fill="{ZONE_COL[z]}" fill-opacity=".14"/>'
                 f'<text x="{L+6}" y="{Y(top)+13:.1f}" class="rng">{z.upper()}</text>')
        lo = hi
        if hi > E1: break
    # faint mountain silhouette (facing north) behind the bars
    prof = [(f, e) for f, e in PROFILE]
    mt = "M" + " L".join(f"{L + f*(W-L-R):.1f},{Y(e):.1f}" for f, e in prof) + f" L{W-R},{Y(E0):.1f} L{L},{Y(E0):.1f} Z"
    o.append(f'<path d="{mt}" fill="{SEP}" fill-opacity=".07" stroke="{SEP}" stroke-opacity=".35" stroke-width="1.2"/>')
    for e in [1500, 2000, 2500, 3000, 3500, 4000]:
        o.append(f'<line x1="{L}" x2="{W-R}" y1="{Y(e):.1f}" y2="{Y(e):.1f}" stroke="{SEP}" stroke-width=".4" stroke-dasharray="1 3"/>'
                 f'<text x="{L-7}" y="{Y(e)+3.5:.1f}" text-anchor="end" class="ax">{e:,} m ({round(e*3.281, -2):,.0f} ft)</text>')
    for i, sp in enumerate(sp_sorted):
        p = profs[sp]; a, m, b = p["elev_p05_m"], p["elev_median_m"], p["elev_p95_m"]
        if m is None: continue
        col = ZONE_COL[zone_of(m)]; x = X(i)
        link = os.path.exists(f"bombus/{epithet(sp)}/index.qmd")
        o.append(f'<g><title>{sp}: median {fmt(m)} m ({fmt(m*3.281)} ft); middle 90% {fmt(a)}–{fmt(b)} m</title>'
                 f'<line x1="{x:.1f}" x2="{x:.1f}" y1="{Y(b):.1f}" y2="{Y(a):.1f}" stroke="{col}" stroke-width="7" stroke-linecap="round" opacity=".85"/>'
                 f'<circle cx="{x:.1f}" cy="{Y(m):.1f}" r="4.5" fill="#FBF6EA" stroke="{SEP}" stroke-width="1.8"/></g>')
        lab = f'<tspan font-style="italic">{epithet(sp)}</tspan>'
        txt = f'<text transform="translate({x+4:.1f} {Y(E0)+8:.1f}) rotate(60)" class="lab">{lab}</text>'
        o.append(txt)
    o.append(f'<line x1="{L}" x2="{W-R}" y1="{Y(E0):.1f}" y2="{Y(E0):.1f}" stroke="{SEP}" stroke-width="1.5"/>')
    return "".join(o) + "</svg>"

def flight_strips(profs):
    """Season 'barcode': smoothed collecting events by day of year for every species, sorted by peak."""
    rows = []
    for sp in profs:
        pts = DATA["flight"].get(sp, {}).get("all", [])
        if sum(c for _, c in pts) < 5: continue
        ys = [sum(c * math.exp(-0.5 * ((d - x) / 9) ** 2) for x, c in pts) for d in range(60, 306, 3)]
        mx = max(ys) or 1; rows.append((sp, [y / mx for y in ys], profs[sp]["flight_all_p50"] or 0))
    rows.sort(key=lambda r: r[2])
    W, L, R, rh = 900, 150, 46, 13; H = 26 + rh * len(rows)
    X = lambda d: L + (d - 60) / (305 - 60) * (W - L - R)
    o = [f'<svg viewBox="0 0 {W} {H}" class="sp-strips" role="img" aria-label="Flight season of each species">']
    for i, (sp, ys, _) in enumerate(rows):
        y = 4 + i * rh; cuck = profs[sp]["cuckoo"]
        o.append(f'<text x="{L-7}" y="{y+rh-3}" text-anchor="end" class="lab it">{epithet(sp)}</text>')
        for k, v in enumerate(ys):
            d = 60 + k * 3
            if v > .04: o.append(f'<rect x="{X(d):.1f}" y="{y+1}" width="{X(d+3)-X(d)+.3:.1f}" height="{rh-2}" fill="{TEAL if cuck else RUST}" fill-opacity="{v:.2f}"/>')
    for mname, d in [("Mar", 60), ("Apr", 91), ("May", 121), ("Jun", 152), ("Jul", 182), ("Aug", 213), ("Sep", 244), ("Oct", 274), ("Nov", 305)]:
        o.append(f'<line x1="{X(d):.1f}" x2="{X(d):.1f}" y1="2" y2="{H-20}" stroke="{SEP}" stroke-width=".4" stroke-dasharray="1 3"/>'
                 f'<text x="{X(d+15):.1f}" y="{H-6}" text-anchor="middle" class="ax">{mname if d < 305 else ""}</text>')
    return "".join(o) + "</svg>"

def richness_map():
    """Species recorded per 10 km square, as graduated dots on the same base map."""
    import re
    base = range_map("Bombus huntii")
    base = re.sub(r'<defs><filter id="goo-.*?</defs>', '', base, flags=re.S)
    base = re.sub(r'<rect width="\d+" height="\d+" fill="url\(#h1-.*?</g>', '<!--DOTS-->', base, flags=re.S)
    W, H, pad = 460, 340, 26
    X = lambda lo: pad + (lo - X0) / (X1 - X0) * (W - 2 * pad); Y = lambda la: pad + (Y1 - la) / (Y1 - Y0) * (H - 2 * pad)
    dots = []
    for k, (lo, la) in (DATA.get("grid_cells") or {}).items():
        nsp = DATA["grid_species_n"].get(k, 0)
        if nsp: dots.append(f'<circle cx="{X(lo):.1f}" cy="{Y(la):.1f}" r="{0.5 + 0.26*nsp:.1f}" fill="{RUST}" fill-opacity=".4" stroke="{RUST}" stroke-width=".5"><title>{nsp} species</title></circle>')
    return base.replace('<!--DOTS-->', "".join(dots)).replace('aria-label="General range of Bombus huntii in Colorado"', 'aria-label="Species recorded per 10 km square"')

def landing():
    profs = DATA["profiles"]; d = "bombus"
    tot_rec = sum(p["n_records"] or 0 for p in profs.values()); tot_ev = sum(p["n_events"] or 0 for p in profs.values())
    yr0 = min(p["first_year"] for p in profs.values() if p["first_year"]); yr1 = max(p["last_year"] for p in profs.values() if p["last_year"])
    ncuck = sum(1 for p in profs.values() if p["cuckoo"])
    nthreat = sum(1 for p in profs.values() if p["iucn_code"] in ("VU", "EN", "CR"))
    ncounties = len(DATA["rich"]["all"])
    stats = (f'<div class="sp-stats sp-stats-wide"><div><b>{len(profs)}</b>species</div><div><b>{ncuck}</b>cuckoo species</div>'
             f'<div><b>{fmt(tot_rec)}</b>records</div><div><b>{fmt(tot_ev)}</b>collecting events</div>'
             f'<div><b>{yr0}–{yr1}</b>years</div><div><b>{ncounties}</b>of 64 counties</div><div><b>{nthreat}</b>IUCN threatened</div></div>')
    cards = []
    for sp in sorted(profs, key=lambda s: profs[s]["rank"] or 99):
        p = profs[sp]; e = epithet(sp); link = os.path.exists(f"{d}/{e}/index.qmd")
        z = zone_of(p["elev_median_m"]) if p["elev_median_m"] else ""
        tags = "".join(t for t in [f'<i class="sp-tag" style="border-color:{ZONE_COL.get(z, SEP)};color:{ZONE_COL.get(z, SEP)}">{z}</i>' if z else "",
                                   '<i class="sp-tag">cuckoo</i>' if p["cuckoo"] else "",
                                   f'<i class="sp-tag">IUCN {p["iucn_code"]}</i>' if p["iucn_code"] in ("VU", "EN", "CR") else ""])
        inner = (f'{bee_icon(64, "#E3C79A" if p["cuckoo"] else MUST)}<span class="sp-card-name"><i>B. {e}</i></span>'
                 f'<span class="sp-card-common">{esc(p["common_name"] or "")}</span><span class="sp-card-tags">{tags}</span>'
                 f'<span class="sp-card-more">{"profile →" if link else "coming soon"}</span>')
        cards.append(f'<a class="sp-card" href="{e}/">{inner}</a>' if link else f'<div class="sp-card sp-card-off">{inner}</div>')
    for name, body in [("_landing-stats.md", stats), ("_landing-cards.md", '<div class="sp-cards">' + "".join(cards) + "</div>"),
                       ("_landing-elevation.md", elevation_ladder(profs)), ("_landing-flight.md", flight_strips(profs)),
                       ("_landing-richness.md", richness_map())]:
        open(f"{d}/{name}", "w").write("<!-- generated by scripts/make_species_pages.py; edits here are overwritten -->\n```{=html}\n" + body + "\n```\n")
    if not os.path.exists(f"{d}/index.qmd"):
        open(f"{d}/index.qmd", "w").write("""---
pagetitle: "Bumble bees of Colorado · FRSBEE Lab"
description: "The bumble bees of Colorado: species, elevations, seasons and where they live (draft)."
search: false
# DRAFT landing page (hidden: not in the menu, blocked in robots.txt). Edit the text freely;
# the figures and species cards come from the _landing-*.md files (regenerated by scripts/make_species_pages.py).
---

::: {.sp}
[PLATES]{.sp-plate}

[Bumble bees of Colorado]{.sp-name}

[A field guide in progress · FRSBEE Lab]{.sp-common}

*Introduction coming soon.*

{{< include _landing-stats.md >}}

### The species

{{< include _landing-cards.md >}}

[Illustrations coming soon. Species with a finished profile are linked.]{.sp-small}

### Fig. 1. Up the mountain

{{< include _landing-elevation.md >}}

[Each bar spans the middle 90% of the places a species has been found; the dot marks the median. Background bands are Colorado's life zones.]{.sp-small}

### Fig. 2. Through the season

{{< include _landing-flight.md >}}

[Collecting events through the year for each species, smoothed and scaled to each species' own peak; sorted by midpoint. Cuckoo species in teal.]{.sp-small}

### Fig. 3. Where bumble bees have been recorded

::: {.sp-landing-map}
{{< include _landing-richness.md >}}
:::

[Dot size: number of bumble bee species recorded in each 10 km square. Large dots partly reflect where people have looked most.]{.sp-small}

[Sources: Williams et al. (2014); Wright et al. (2017); NatureServe; Hatfield et al. (2015); records from BBNA, GBIF and iNaturalist.]{.sp-src}
:::
""")
        return True
    return False

def main():
    made = []
    for sp in PILOT:
        p = DATA["profiles"][sp]
        slug = sp.split()[1]; d = f"bombus/{slug}"; os.makedirs(d, exist_ok=True)
        zcap = "\n\n[Darker bands hold more of the places this bee has been found; the red bar spans the middle 90% of locations. Zone boundaries are approximate.]{.sp-small}\n"
        for name, body, cap in [("_fig-range.md", range_map(sp), ""), ("_fig-flight.md", flight(p, sp), ""), ("_fig-zones.md", zones(p), zcap)]:
            open(f"{d}/{name}", "w").write("<!-- generated by scripts/make_species_pages.py; edits here are overwritten -->\n```{=html}\n" + body + "\n```\n" + cap)
        if not os.path.exists(f"{d}/index.qmd"):
            open(f"{d}/index.qmd", "w").write(page(sp, p, slug)); made.append(slug)
    print("figures updated for", len(PILOT), "species; new pages:", ", ".join(made) or "none")
    print("landing page:", "created" if landing() else "figures updated")

if __name__ == "__main__":
    main()
