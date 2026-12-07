"""Offline data layer for Marauder Wardrive. No radio scanning is performed here."""
from __future__ import annotations
import csv, json, sqlite3, time, xml.etree.ElementTree as ET
from pathlib import Path
from typing import Iterable

SCHEMA = """
CREATE TABLE IF NOT EXISTS observations (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 mac TEXT NOT NULL DEFAULT '', ssid TEXT NOT NULL DEFAULT '',
 latitude REAL, longitude REAL, device_type TEXT NOT NULL DEFAULT 'unknown',
 first_seen TEXT NOT NULL DEFAULT '', last_seen TEXT NOT NULL DEFAULT '',
 source TEXT NOT NULL DEFAULT '', imported_at INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_obs_mac ON observations(mac);
CREATE INDEX IF NOT EXISTS idx_obs_ssid ON observations(ssid);
CREATE TABLE IF NOT EXISTS targets (
 id INTEGER PRIMARY KEY AUTOINCREMENT, value TEXT NOT NULL UNIQUE,
 note TEXT NOT NULL DEFAULT '', created_at INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS marauder_track (
 id INTEGER PRIMARY KEY AUTOINCREMENT, latitude REAL NOT NULL,
 longitude REAL NOT NULL, recorded_at TEXT NOT NULL DEFAULT '', source TEXT NOT NULL DEFAULT ''
);
"""

def connect(db_path):
    path = Path(db_path)
    path.parent.mkdir(parents=True, exist_ok=True)
    db = sqlite3.connect(str(path))
    db.row_factory = sqlite3.Row
    db.executescript(SCHEMA)
    db.commit()
    return db

def _num(value):
    try:
        if value is None or str(value).strip() == "": return None
        n = float(value)
        return n if -180 <= n <= 180 else None
    except (TypeError, ValueError):
        return None

def _insert_observation(db, row, source):
    mac = str(row.get("mac") or row.get("bssid") or row.get("address") or "").strip()
    ssid = str(row.get("ssid") or "").strip()
    lat = _num(row.get("latitude", row.get("currentlatitude", row.get("lat"))))
    lon = _num(row.get("longitude", row.get("currentlongitude", row.get("lon"))))
    if lat is not None and not -90 <= lat <= 90: lat = None
    if lon is not None and not -180 <= lon <= 180: lon = None
    db.execute("""INSERT INTO observations
      (mac,ssid,latitude,longitude,device_type,first_seen,last_seen,source,imported_at)
      VALUES (?,?,?,?,?,?,?,?,?)""",
      (mac, ssid, lat, lon, str(row.get("type") or row.get("device_type") or "unknown"),
       str(row.get("firstseen") or row.get("first_seen") or ""),
       str(row.get("lastseen") or row.get("last_seen") or ""),
       source, int(time.time())))

def import_csv(db, filename):
    count = 0
    with open(filename, newline="", encoding="utf-8-sig") as f:
        for raw in csv.DictReader(f):
            row = {str(k).strip().lower(): v for k,v in raw.items() if k}
            _insert_observation(db, row, Path(filename).name); count += 1
    db.commit()
    return count

def import_json(db, filename):
    data = json.loads(Path(filename).read_text(encoding="utf-8"))
    if isinstance(data, dict):
        data = data.get("observations", data.get("captures", data.get("devices", [])))
    if not isinstance(data, list): raise ValueError("El JSON debe contener una lista de observaciones.")
    for row in data:
        if isinstance(row, dict): _insert_observation(db, {str(k).lower():v for k,v in row.items()}, Path(filename).name)
    db.commit()
    return len(data)

def import_gpx(db, filename):
    root = ET.parse(filename).getroot()
    count = 0
    def tag(el): return el.tag.rsplit("}",1)[-1]
    # Waypoints are observations. Track/route points are kept separately as Marauder path.
    for el in root.iter():
        kind = tag(el)
        if kind == "wpt":
            lat, lon = _num(el.get("lat")), _num(el.get("lon"))
            name = next((x.text for x in el if tag(x) == "name" and x.text), "")
            db.execute("""INSERT INTO observations(mac,ssid,latitude,longitude,device_type,source,imported_at)
                          VALUES(' ',?,?,?,?,?,?)""", (name,lat,lon,"unknown",Path(filename).name,int(time.time())))
            count += 1
        elif kind in ("trkpt","rtept"):
            lat, lon = _num(el.get("lat")), _num(el.get("lon"))
            if lat is not None and lon is not None and -90 <= lat <= 90:
                db.execute("INSERT INTO marauder_track(latitude,longitude,source) VALUES(?,?,?)",
                           (lat,lon,Path(filename).name))
    db.commit()
    return count

def search(db, query, limit=200):
    q = f"%{query.strip()}%"
    return db.execute("""SELECT * FROM observations
       WHERE mac LIKE ? OR ssid LIKE ? OR device_type LIKE ?
       ORDER BY id DESC LIMIT ?""", (q,q,q,limit)).fetchall()

def add_target(db, value, note=""):
    value = value.strip()
    if not value: raise ValueError("El objetivo no puede estar vacío.")
    db.execute("INSERT INTO targets(value,note,created_at) VALUES(?,?,?) "
               "ON CONFLICT(value) DO UPDATE SET note=excluded.note", (value,note,int(time.time())))
    db.commit()

def targets(db):
    return db.execute("SELECT * FROM targets ORDER BY id DESC").fetchall()

def export_json(db, filename):
    rows = [dict(r) for r in db.execute("SELECT * FROM observations ORDER BY id")]
    Path(filename).write_text(json.dumps(rows,ensure_ascii=False,indent=2),encoding="utf-8")
    return len(rows)

def export_csv(db, filename):
    rows = db.execute("SELECT mac,ssid,latitude,longitude,device_type,first_seen,last_seen,source FROM observations").fetchall()
    with open(filename,"w",newline="",encoding="utf-8") as f:
        writer=csv.writer(f); writer.writerow(["MAC","SSID","Latitude","Longitude","Type","FirstSeen","LastSeen","Source"])
        writer.writerows([tuple(r) for r in rows])
    return len(rows)
