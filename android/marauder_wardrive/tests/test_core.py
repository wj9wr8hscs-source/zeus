import csv, json, tempfile, unittest
from pathlib import Path
from core import connect, import_csv, import_json, import_gpx, search, add_target, targets

class CoreTests(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory()
        self.db=connect(Path(self.tmp.name)/"test.sqlite3")
    def tearDown(self):
        self.db.close(); self.tmp.cleanup()
    def test_csv_import_search(self):
        p=Path(self.tmp.name)/"a.csv"
        p.write_text("BSSID,SSID,Latitude,Longitude,Type\\nAA:BB,Lab,-1.2,2.3,AP\\n",encoding="utf-8")
        self.assertEqual(import_csv(self.db,p),1)
        self.assertEqual(len(search(self.db,"Lab")),1)
    def test_json_import(self):
        p=Path(self.tmp.name)/"a.json"
        p.write_text(json.dumps([{"mac":"11:22","ssid":"test"}]),encoding="utf-8")
        self.assertEqual(import_json(self.db,p),1)
    def test_gpx_waypoint_and_track(self):
        p=Path(self.tmp.name)/"a.gpx"
        p.write_text('<gpx><wpt lat="40" lon="-3"><name>AP-1</name></wpt><trk><trkseg><trkpt lat="41" lon="-4"/></trkseg></trk></gpx>',encoding="utf-8")
        self.assertEqual(import_gpx(self.db,p),1)
        self.assertEqual(self.db.execute("select count(*) from marauder_track").fetchone()[0],1)
    def test_target_persistence(self):
        add_target(self.db,"AA:BB","test")
        self.assertEqual(len(targets(self.db)),1)

if __name__=="__main__": unittest.main()
