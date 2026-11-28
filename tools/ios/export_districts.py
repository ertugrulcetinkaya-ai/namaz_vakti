#!/usr/bin/env python3
"""Export the Android Diyanet district and coordinate tables for iOS."""

import json
import re
import unicodedata
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
DISTRICTS_SOURCE = ROOT / "app/src/main/java/com/example/namazvakti/domain/model/DiyanetDistricts.kt"
CITY_COORDINATES_SOURCE = ROOT / "app/src/main/java/com/example/namazvakti/domain/model/PrayerLocationConfig.kt"
OUTPUT = ROOT / "ios/NamazVakti/Resources/districts.json"

PROVINCE_PATTERN = re.compile(
    r'Province\("(?P<id>\d+)",\s*"(?P<name>[^"]+)",\s*"(?P<central>\d+)"\)'
)
DISTRICT_PATTERN = re.compile(
    r'District\("(?P<province_id>\d+)",\s*"(?P<province>[^"]+)",\s*'
    r'"(?P<id>\d+)",\s*"(?P<name>[^"]+)",\s*'
    r'(?P<latitude>null|[+-]?\d+(?:\.\d+)?),\s*'
    r'(?P<longitude>null|[+-]?\d+(?:\.\d+)?)\)'
)
CITY_COORDINATE_PATTERN = re.compile(
    r'^\s*"(?P<city>[^"]+)"\s+to\s+\((?P<latitude>[+-]?\d+(?:\.\d+)?)\s+'
    r'to\s+(?P<longitude>[+-]?\d+(?:\.\d+)?)\),?\s*$',
    re.MULTILINE,
)


def normalize(value: str) -> str:
    folded = unicodedata.normalize("NFKD", value.casefold().replace("ı", "i"))
    return "".join(char for char in folded if not unicodedata.category(char).startswith("M"))


def export() -> int:
    source = DISTRICTS_SOURCE.read_text(encoding="utf-8")
    config = CITY_COORDINATES_SOURCE.read_text(encoding="utf-8")
    provinces = [match.groupdict() for match in PROVINCE_PATTERN.finditer(source)]
    district_rows = [match.groupdict() for match in DISTRICT_PATTERN.finditer(source)]
    city_coordinates = {
        normalize(match["city"]): (float(match["latitude"]), float(match["longitude"]))
        for match in CITY_COORDINATE_PATTERN.finditer(config)
    }

    if len(provinces) != 81 or len(district_rows) != 869:
        raise ValueError(
            f"Expected 81 provinces and 869 districts; found {len(provinces)} and {len(district_rows)}"
        )
    province_by_id = {province["id"]: province for province in provinces}
    central_ids = {province["id"]: province["central"] for province in provinces}
    seen_ids: set[str] = set()
    districts = []

    for row in district_rows:
        if row["id"] in seen_ids:
            raise ValueError(f"Duplicate Diyanet district ID: {row['id']}")
        seen_ids.add(row["id"])
        province = province_by_id.get(row["province_id"])
        if province is None or province["name"] != row["province"]:
            raise ValueError(f"District {row['id']} refers to an unknown province")

        if row["latitude"] == "null" and row["longitude"] == "null":
            if central_ids[row["province_id"]] != row["id"]:
                raise ValueError(f"Noncentral district {row['id']} has no coordinates")
            coordinates = city_coordinates.get(normalize(row["province"]))
            if coordinates is None:
                raise ValueError(f"No Android province-center coordinates for {row['province']}")
            latitude, longitude = coordinates
        elif row["latitude"] == "null" or row["longitude"] == "null":
            raise ValueError(f"District {row['id']} has only one coordinate")
        else:
            latitude, longitude = float(row["latitude"]), float(row["longitude"])

        if not -90 <= latitude <= 90 or not -180 <= longitude <= 180:
            raise ValueError(f"Invalid coordinates for district {row['id']}")
        districts.append(
            {
                "provinceID": row["province_id"],
                "provinceName": row["province"],
                "id": row["id"],
                "name": row["name"],
                "latitude": latitude,
                "longitude": longitude,
            }
        )

    if len(seen_ids) != 869 or len(city_coordinates) != 81:
        raise ValueError(
            f"Unexpected table sizes: {len(seen_ids)} districts, {len(city_coordinates)} province coordinates"
        )

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(
        json.dumps(
            {
                "provinces": [
                    {"id": province["id"], "name": province["name"]}
                    for province in provinces
                ],
                "districts": districts,
            },
            ensure_ascii=False,
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )
    print(f"Wrote {len(provinces)} provinces and {len(districts)} districts to {OUTPUT.relative_to(ROOT)}")
    return len(districts)


if __name__ == "__main__":
    export()
