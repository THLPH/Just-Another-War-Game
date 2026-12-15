#!/usr/bin/env python3
"""Builds maps/europe.json from Natural Earth data (public domain, naturalearthdata.com).

    pip install shapely scipy numpy
    python tools/build_europe_map.py <folder with the two files below> maps/europe.json

Needs ne_10m_populated_places_simple.geojson and ne_50m_admin_0_countries.geojson from
https://github.com/nvkelso/natural-earth-vector/tree/master/geojson

Tweak the tables below to change nations, city counts or balance, then run it again.
Hand edits to europe.json are lost when you do.
"""
import colorsys
import json
import re
import sys
import unicodedata
from pathlib import Path

import numpy as np
import shapely
from scipy.sparse.csgraph import connected_components, minimum_spanning_tree
from scipy.spatial.distance import cdist
from shapely.geometry import LineString, Point, box, shape
from shapely.ops import unary_union

# How many cities each nation gets. Anything not listed is scenery.
CITY_COUNTS = {
    "RUS": 14, "TUR": 9, "DEU": 9, "FRA": 9, "GBR": 8, "ITA": 8, "UKR": 8, "ESP": 7, "POL": 7,
    "ROU": 5, "SWE": 5, "NOR": 5, "FIN": 4, "GRC": 4, "BLR": 4, "BGR": 3, "HUN": 3, "CZE": 3,
    "AUT": 3, "SRB": 3, "PRT": 3, "CHE": 2, "NLD": 2, "BEL": 2, "DNK": 2, "IRL": 2, "HRV": 2,
    "BIH": 2, "SVK": 2, "LTU": 2, "LVA": 2, "EST": 2, "ISL": 2, "MDA": 1, "ALB": 1, "MKD": 1,
    "MNE": 1, "KOS": 1, "SVN": 1, "LUX": 1, "CYP": 1, "MLT": 1,
}
ALWAYS_INCLUDE = [("RUS", "Kaliningrad"), ("RUS", "Murmansk"), ("GBR", "Belfast"), ("ITA", "Palermo"), ("ITA", "Cagliari")]
RENAME_NATIONS = {"Russian Federation": "Russia", "Czech Republic": "Czechia"}
RENAME = {"Kiev": "Kyiv", "Odessa": "Odesa", "Dnipropetrovsk": "Dnipro", "Dnipropetrovs'k": "Dnipro", "Zaporizhzhya": "Zaporizhzhia"}
# Crimea and Cyprus follow the borders the UN recognizes, Natural Earth shows who's in control
MERGE_INTO = {"CYN": "CYP", "CNM": "CYP", "ESB": "CYP", "WSB": "CYP", "ALD": "FIN"}
CRIMEA = box(32.4, 44.3, 36.62, 46.25)

AREA = box(-25.0, 34.2, 52.0, 71.4)  # Degrees
MIN_SPACING_KM = 75.0
MIN_ISLAND_KM2 = 250.0
MAX_WATER_ON_ROAD = 0.3
MAX_FERRY_KM = 420.0
SIMPLIFY_KM = 3.0

STARTING_STOCK = {"money": 2000, "manpower": 1000}
CITIES_TO_WIN = 0.5


def output_per_day(population):
    millions = population / 1e6
    return {"money": round(250 + 220 * millions), "manpower": round(110 + 90 * millions)}


def project(lon_lat):
    """Degrees to km, keeping areas true (Lambert azimuthal equal-area around 52N 15E)."""
    lon, lat = np.radians(lon_lat[:, 0] - 15.0), np.radians(lon_lat[:, 1])
    lat0 = np.radians(52.0)
    k = np.sqrt(2 / (1 + np.sin(lat0) * np.sin(lat) + np.cos(lat0) * np.cos(lat) * np.cos(lon)))
    x = k * np.cos(lat) * np.sin(lon)
    y = k * (np.cos(lat0) * np.sin(lat) - np.sin(lat0) * np.cos(lat) * np.cos(lon))
    return np.column_stack([x, -y]) * 6371.0


def slug(name):
    # Letters that don't come apart into a plain letter and an accent
    for letter, plain in {"ł": "l", "Ł": "L", "ø": "o", "Ø": "O", "đ": "d", "Đ": "D", "ß": "ss", "æ": "ae", "Æ": "Ae",
                          "ı": "i", "ð": "d", "Ð": "D", "þ": "th", "Þ": "Th"}.items():
        name = name.replace(letter, plain)
    ascii_name = unicodedata.normalize("NFKD", name).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "_", ascii_name.lower()).strip("_")


def load_land(path):
    land, names = {}, {}
    for feature in json.loads(path.read_text(encoding="utf-8"))["features"]:
        own_code = feature["properties"]["ADM0_A3"]
        code = MERGE_INTO.get(own_code, own_code)
        area = shapely.make_valid(shape(feature["geometry"])).intersection(AREA)
        if not area.is_empty:
            land[code] = land[code].union(area) if code in land else area
            name = feature["properties"]["NAME_LONG"]
            if code == own_code:
                names[code] = RENAME_NATIONS.get(name, name)
    crimea = land["RUS"].intersection(CRIMEA)
    land["RUS"] = land["RUS"].difference(CRIMEA)
    land["UKR"] = land["UKR"].union(crimea)
    codes = list(land)
    projected = [shapely.make_valid(shapely.transform(shapely.segmentize(land[c], 0.5), project)) for c in codes]
    simple = shapely.coverage_simplify(projected, SIMPLIFY_KM)
    return dict(zip(codes, map(shapely.make_valid, simple))), names


def load_cities(path):
    cities = []
    for feature in json.loads(path.read_text(encoding="utf-8"))["features"]:
        p = feature["properties"]
        lon_lat = np.array([[p["longitude"], p["latitude"]]])
        if not AREA.contains(Point(lon_lat[0])):
            continue
        x, y = project(lon_lat)[0]
        nation = MERGE_INTO.get(p["adm0_a3"], p["adm0_a3"])
        if CRIMEA.contains(Point(lon_lat[0])):
            nation = "UKR"
        cities.append({
            "name": RENAME.get(p["name"], p["name"]), "nation": nation, "x": x, "y": y,
            "population": max(p["pop_max"], 50_000), "capital": p["adm0cap"] == 1,
        })
    return cities


def pick_cities(cities):
    """Capitals first, then whatever best balances size against spreading out."""
    picked = []
    def distance(a, b):
        return np.hypot(a["x"] - b["x"], a["y"] - b["y"])
    def fits(city):
        return all(distance(city, other) >= MIN_SPACING_KM for other in picked)

    for nation in CITY_COUNTS:
        own = [c for c in cities if c["nation"] == nation]
        capitals = [c for c in own if c["capital"]] or [max(own, key=lambda c: c["population"])]
        capitals[0]["capital"] = True
        for other in own:
            other["capital"] = other is capitals[0]
        picked.append(capitals[0])
    for nation, name in ALWAYS_INCLUDE:
        picked.append(next(c for c in cities if (c["nation"], c["name"]) == (nation, name)))
    for nation, count in CITY_COUNTS.items():
        while sum(c["nation"] == nation for c in picked) < count:
            own = [c for c in picked if c["nation"] == nation]
            options = [c for c in cities if c["nation"] == nation and c not in picked and fits(c)]
            if not options:
                break
            picked.append(max(options, key=lambda c: c["population"] ** 0.6
                    * min(min(distance(c, o) for o in own), 450.0)))
    return picked


def build_roads(cities, all_land):
    points = np.array([[c["x"], c["y"]] for c in cities])
    distances = cdist(points, points)
    shapely.prepare(all_land)
    roads = []
    for a in range(len(cities)):
        for b in range(a + 1, len(cities)):
            # Gabriel graph: connect two cities if no other city sits between them
            if np.any(np.delete(distances[a] ** 2 + distances[b] ** 2, [a, b]) < distances[a, b] ** 2):
                continue
            line = LineString([points[a], points[b]])
            water = 1 - line.intersection(all_land).length / line.length
            roads.append((a, b, distances[a, b], water > MAX_WATER_ON_ROAD))
    # Long ferries only where there's no other way across
    graph = np.zeros_like(distances)
    for a, b, length, is_ferry in roads:
        graph[a, b] = length * (3 if is_ferry else 1)
    needed = minimum_spanning_tree(graph).toarray() > 0
    roads = [r for r in roads if not r[3] or r[2] <= MAX_FERRY_KM or needed[r[0], r[1]]]
    for a, b, *_ in roads:
        graph[a, b] = -1
    assert connected_components(graph == -1, directed=False)[0] == 1, "Some cities can't be reached"
    return roads


def pick_colors(land):
    """Greedy: every nation gets the palette color furthest from its neighbors'."""
    palette = [colorsys.hsv_to_rgb(h / 14, s, v) for h in range(14) for s, v in ((0.55, 0.85), (0.7, 0.6))]
    colors = {}
    for code in CITY_COUNTS:
        neighbors = [colors[o] for o in colors if land[code].distance(land[o]) < 150]
        used = list(colors.values())
        def score(color):
            nearest = min((np.linalg.norm(np.subtract(color, n)) for n in neighbors), default=1.0)
            return nearest - 0.12 * used.count(color)
        colors[code] = max(palette, key=score)
    return {code: "#%02x%02x%02x" % tuple(round(c * 255) for c in rgb) for code, rgb in colors.items()}


def to_outlines(area, origin, keep_points=()):
    # Snapping to whole km first makes sure rounding can't make an outline cross itself
    area = shapely.set_precision(area, 1.0)
    outlines = []
    for polygon in getattr(area, "geoms", [area]):
        if polygon.geom_type != "Polygon":
            continue
        if polygon.area < MIN_ISLAND_KM2 and not any(polygon.distance(p) < 10 for p in keep_points):
            continue
        ring = np.round(np.array(polygon.exterior.coords)[:-1] - origin).astype(int)
        outlines.append(ring.flatten().tolist())
    return outlines


def main(source, target):
    land, names = load_land(source / "ne_50m_admin_0_countries.geojson")
    cities = pick_cities(load_cities(source / "ne_10m_populated_places_simple.geojson"))
    roads = build_roads(cities, unary_union(list(land.values())))
    colors = pick_colors(land)
    origin = np.floor(np.array(unary_union([land[c] for c in CITY_COUNTS]).bounds[:2])) - 100

    ids = []
    for city in cities:
        city_id = slug(city["name"])
        ids.append(city_id if city_id not in ids else f"{city_id}_{city['nation'].lower()}")
    data = {
        "format": 1,
        "name": "Europe",
        "km_per_unit": 1.0,
        "cities_to_win": CITIES_TO_WIN,
        "starting_stock": STARTING_STOCK,
        "nations": [{
            "id": slug(names[code]), "name": names[code], "color": colors[code],
            "land": to_outlines(land[code], origin, [Point(c["x"], c["y"]) for c in cities if c["nation"] == code]),
        } for code in CITY_COUNTS],
        "scenery": [o for code in land if code not in CITY_COUNTS for o in to_outlines(land[code], origin)],
        "cities": [{
            "id": city_id, "name": city["name"], "nation": slug(names[city["nation"]]),
            "x": round(city["x"] - origin[0]), "y": round(city["y"] - origin[1]),
            "capital": bool(city["capital"]), "population": city["population"],
            "output": output_per_day(city["population"]),
        } for city_id, city in zip(ids, cities)],
        "roads": [[ids[a], ids[b]] + (["ferry"] if is_ferry else []) for a, b, _, is_ferry in roads],
    }
    # One item per line keeps it readable and easy to edit by hand
    lines = []
    for key, value in data.items():
        if isinstance(value, list):
            value = "[\n" + ",\n".join("\t\t" + json.dumps(v, ensure_ascii=False) for v in value) + "\n\t]"
        else:
            value = json.dumps(value, ensure_ascii=False)
        lines.append(f"\t{json.dumps(key)}: {value}")
    target.write_text("{\n" + ",\n".join(lines) + "\n}\n", encoding="utf-8", newline="\n")
    print(f"{len(data['nations'])} nations, {len(cities)} cities, {len(roads)} roads")


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))
