import json
import tempfile
import unittest
from pathlib import Path
from wardrive_core import connect, import_csv, import_json, import_gpx, search, add_target, targets

class CoreTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.db = connect(self.root / "test.sqlite3")

    def tearDown(self):
        self.db.close()
        self.tmp.cleanup()

    def test_import_csv_and_search(self):
        p = self.root / "data.csv"
        p.write_text("MAC,SSID,Type,Latitude,Longitude\nAA:BB,Lab,AP,41.1,1.2\n", encoding="utf-8")
        self.assertEqual(import_csv(self.db, p), 1)
        self.assertEqual(len(search(self.db, "Lab")), 1)

    def test_import_json(self):
        p = self.root / "data.json"
        p.write_text(json.dumps([{"mac":"11:22","ssid":"test","device_type":"AP"}]), encoding="utf-8")
        self.assertEqual(import_json(self.db, p), 1)
        self.assertEqual(search(self.db, "11:22")[0]["ssid"], "test")

    def test_gpx_separates_waypoints_and_track(self):
        p = self.root / "data.gpx"
        p.write_text('''<gpx><wpt lat="41.1" lon="1.2"><name>AP-1</name></wpt><trk><trkseg><trkpt lat="41.2" lon="1.3"/></trkseg></trk></gpx>''', encoding="utf-8")
        self.assertEqual(import_gpx(self.db, p), 1)
        self.assertEqual(self.db.execute("SELECT COUNT(*) FROM observations").fetchone()[0], 1)
        self.assertEqual(self.db.execute("SELECT COUNT(*) FROM marauder_track").fetchone()[0], 1)

    def test_manual_targets_persist(self):
        add_target(self.db, "AA:BB", "test")
        self.assertEqual(targets(self.db)[0]["value"], "AA:BB")

if __name__ == "__main__":
    unittest.main()
