from pathlib import Path
from kivy.app import App
from kivy.lang import Builder
from kivy.uix.popup import Popup
from kivy.uix.boxlayout import BoxLayout
from kivy.uix.textinput import TextInput
from kivy.uix.label import Label
from kivy.uix.button import Button
from kivy.utils import platform
from core import connect, import_csv, import_json, import_gpx, search, add_target, targets, export_json, export_csv

KV = """
#:import dp kivy.metrics.dp
<DarkButton@Button>:
    size_hint_y: None
    height: dp(46)
    background_normal: ''
    background_color: (.02,.55,.66,1) if self.state == 'normal' else (.01,.35,.43,1)
    color: 1,1,1,1
    bold: True
<DarkLabel@Label>:
    color: .91,.94,.97,1
    halign: 'left'
    valign: 'middle'
    text_size: self.size
BoxLayout:
    orientation: 'vertical'
    padding: dp(16)
    spacing: dp(10)
    canvas.before:
        Color:
            rgba: .035,.045,.06,1
        Rectangle:
            pos: self.pos
            size: self.size
    DarkLabel:
        text: '[b]MARAUDER WARDRIVE[/b]  [color=00c5d8]ANDROID[/color]\\n[size=12]Gestión local de capturas · modo offline[/size]'
        markup: True
        size_hint_y: None
        height: dp(66)
    DarkLabel:
        id: status
        text: 'Base local preparada.'
        size_hint_y: None
        height: dp(42)
    DarkButton:
        text: 'IMPORTAR DATOS (CSV / JSON / GPX)'
        on_release: app.pick_file()
    DarkButton:
        text: 'BUSCAR CAPTURAS'
        on_release: app.search_popup()
    DarkButton:
        text: 'OBJETIVOS MANUALES'
        on_release: app.targets_popup()
    DarkButton:
        text: 'VER RESUMEN / PUNTOS'
        on_release: app.show_summary()
    DarkButton:
        text: 'EXPORTAR JSON'
        on_release: app.do_export('json')
    DarkButton:
        text: 'EXPORTAR CSV'
        on_release: app.do_export('csv')
    Widget:
    DarkLabel:
        text: 'USB/Bluetooth Marauder: pendiente de integración y pruebas en hardware.\\nLa posición GPS es la del receptor al observar, no la ubicación física exacta del dispositivo.'
        font_size: '11sp'
        size_hint_y: None
        height: dp(66)
"""

class MarauderWardriveApp(App):
    def build(self):
        self.title = "Marauder Wardrive"
        self.db = connect(Path(self.user_data_dir) / "wardrive.sqlite3")
        return Builder.load_string(KV)

    def set_status(self, text):
        self.root.ids.status.text = text

    def pick_file(self):
        try:
            from plyer import filechooser
            filechooser.open_file(on_selection=self._selected, filters=[["Data files","*.csv","*.json","*.gpx"]])
        except Exception as exc:
            self.set_status("No se pudo abrir el selector: " + str(exc))

    def _selected(self, selection):
        if not selection: return
        path = selection[0]
        try:
            ext = Path(path).suffix.lower()
            count = {".csv":import_csv, ".json":import_json, ".gpx":import_gpx}.get(ext)
            if count is None: raise ValueError("Formato no compatible.")
            n = count(self.db, path)
            self.set_status(f"Importación completada: {n} observaciones.")
        except Exception as exc:
            self.set_status("Error de importación: " + str(exc))

    def search_popup(self):
        box=BoxLayout(orientation="vertical",padding=10,spacing=8)
        field=TextInput(hint_text="MAC / BSSID / SSID / tipo",size_hint_y=None,height=44)
        result=Label(text="Introduce un término de búsqueda.",color=(1,1,1,1))
        def run(*_):
            rows=search(self.db,field.text)
            result.text="\\n".join(f"{r['mac']} | {r['ssid']} | {r['device_type']}" for r in rows[:25]) or "Sin resultados"
        btn=Button(text="BUSCAR",size_hint_y=None,height=44)
        btn.bind(on_release=run); box.add_widget(field); box.add_widget(btn); box.add_widget(result)
        Popup(title="Buscar capturas",content=box,size_hint=(.94,.72)).open()

    def targets_popup(self):
        box=BoxLayout(orientation="vertical",padding=10,spacing=8)
        value=TextInput(hint_text="MAC, BSSID, SSID o identificador",size_hint_y=None,height=44)
        note=TextInput(hint_text="Nota (opcional)",size_hint_y=None,height=44)
        status=Label(text="Objetivos guardados: "+str(len(targets(self.db))),color=(1,1,1,1))
        def save(*_):
            try:
                add_target(self.db,value.text,note.text)
                status.text="Objetivo guardado. Total: "+str(len(targets(self.db)))
            except Exception as e: status.text=str(e)
        btn=Button(text="GUARDAR OBJETIVO",size_hint_y=None,height=44)
        btn.bind(on_release=save)
        box.add_widget(value);box.add_widget(note);box.add_widget(btn);box.add_widget(status)
        Popup(title="Objetivos persistentes",content=box,size_hint=(.94,.62)).open()

    def show_summary(self):
        n=self.db.execute("SELECT COUNT(*) FROM observations").fetchone()[0]
        p=self.db.execute("SELECT COUNT(*) FROM observations WHERE latitude IS NOT NULL AND longitude IS NOT NULL").fetchone()[0]
        t=self.db.execute("SELECT COUNT(*) FROM marauder_track").fetchone()[0]
        self.set_status(f"Observaciones: {n} · con coordenadas: {p} · puntos de recorrido: {t} · objetivos: {len(targets(self.db))}")

    def do_export(self, kind):
        out=Path(self.user_data_dir)/("wardrive_export."+kind)
        n=(export_json if kind=="json" else export_csv)(self.db,out)
        self.set_status(f"Exportados {n} registros: {out}")

    def on_stop(self):
        if hasattr(self,"db"): self.db.close()

if __name__ == "__main__":
    MarauderWardriveApp().run()
