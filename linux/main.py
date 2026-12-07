#!/usr/bin/env python3
"""Marauder Wardrive desktop UI for Linux (stdlib Tkinter + SQLite)."""
from __future__ import annotations
import csv, json, os, sqlite3, tkinter as tk
from tkinter import ttk, filedialog, messagebox, simpledialog
from pathlib import Path
from wardrive_core import connect, import_csv, import_json, import_gpx, search, add_target, targets, export_csv, export_json

APP_DIR = Path.home() / ".local" / "share" / "marauder-wardrive"

class Wardrive(tk.Tk):
    def __init__(self):
        super().__init__()
        self.title("MARAUDER WARDRIVE")
        self.geometry("1120x720")
        self.minsize(850, 560)
        self.configure(bg="#0b1018")
        APP_DIR.mkdir(parents=True, exist_ok=True)
        self.db = connect(APP_DIR / "wardrive.sqlite3")
        self._style()
        self._build()
        self.refresh()

    def _style(self):
        s=ttk.Style(self); s.theme_use("clam")
        s.configure(".", background="#0b1018", foreground="#e7edf5", fieldbackground="#151e2b")
        s.configure("Treeview", background="#111a26", foreground="#e7edf5", fieldbackground="#111a26", rowheight=28)
        s.configure("Treeview.Heading", background="#172638", foreground="#35c7d7", font=("TkDefaultFont",10,"bold"))
        s.map("Treeview", background=[("selected","#145466")], foreground=[("selected","white")])
        s.configure("TButton", background="#123746", foreground="white", padding=8)
        s.configure("TEntry", fieldbackground="#151e2b", foreground="white")

    def _build(self):
        head=tk.Frame(self,bg="#0b1018"); head.pack(fill="x",padx=20,pady=(18,8))
        tk.Label(head,text="MARAUDER WARDRIVE",bg="#0b1018",fg="#35c7d7",font=("TkDefaultFont",20,"bold")).pack(anchor="w")
        tk.Label(head,text="Gestión local de capturas · Linux · modo offline",bg="#0b1018",fg="#91a2b8").pack(anchor="w")
        bar=ttk.Frame(self); bar.pack(fill="x",padx=18,pady=10)
        for label,cmd in [("Importar",self.import_file),("Buscar",self.refresh),("Objetivo manual",self.add_manual),("Exportar CSV",self.export_csv),("Exportar JSON",self.export_json),("Resumen",self.summary)]:
            ttk.Button(bar,text=label,command=cmd).pack(side="left",padx=4)
        querybar=ttk.Frame(self); querybar.pack(fill="x",padx=22,pady=(4,8))
        ttk.Label(querybar,text="Filtro MAC / SSID / tipo:").pack(side="left")
        self.query=tk.StringVar()
        ent=ttk.Entry(querybar,textvariable=self.query,width=44); ent.pack(side="left",padx=8)
        ent.bind("<Return>",lambda _ : self.refresh())
        ttk.Button(querybar,text="Aplicar",command=self.refresh).pack(side="left")
        cols=("mac","ssid","device_type","latitude","longitude","first_seen","last_seen","source")
        self.table=ttk.Treeview(self,columns=cols,show="headings")
        labels={"mac":"MAC / BSSID","ssid":"SSID","device_type":"Tipo","latitude":"Latitud","longitude":"Longitud","first_seen":"Primera vez","last_seen":"Última vez","source":"Origen"}
        widths={"mac":155,"ssid":190,"device_type":90,"latitude":90,"longitude":90,"first_seen":130,"last_seen":130,"source":160}
        for c in cols: self.table.heading(c,text=labels[c]); self.table.column(c,width=widths[c],anchor="w")
        self.table.pack(fill="both",expand=True,padx=20,pady=8)
        self.status=tk.StringVar(value="Base local preparada.")
        tk.Label(self,textvariable=self.status,anchor="w",bg="#0b1018",fg="#91a2b8").pack(fill="x",padx=22,pady=(4,12))

    def refresh(self):
        for item in self.table.get_children(): self.table.delete(item)
        rows=search(self.db,self.query.get(),limit=1000)
        for r in rows:
            self.table.insert("", "end", values=tuple(r[k] if r[k] is not None else "" for k in ("mac","ssid","device_type","latitude","longitude","first_seen","last_seen","source")))
        self.status.set(f"{len(rows)} resultados · objetivos guardados: {len(targets(self.db))}")

    def import_file(self):
        path=filedialog.askopenfilename(filetypes=[("Capturas","*.csv *.json *.gpx"),("Todos","*.*")])
        if not path: return
        try:
            fn={".csv":import_csv,".json":import_json,".gpx":import_gpx}.get(Path(path).suffix.lower())
            if not fn: raise ValueError("Formato no compatible")
            count=fn(self.db,path); self.refresh()
            messagebox.showinfo("Importación",f"Importación completada: {count} observaciones.")
        except Exception as e: messagebox.showerror("Error de importación",str(e))

    def add_manual(self):
        value=simpledialog.askstring("Objetivo manual","MAC, BSSID, SSID o identificador:",parent=self)
        if value is None: return
        note=simpledialog.askstring("Nota","Nota opcional:",parent=self) or ""
        try: add_target(self.db,value,note); self.refresh()
        except Exception as e: messagebox.showerror("Objetivo",str(e))

    def export_csv(self):
        p=filedialog.asksaveasfilename(defaultextension=".csv",filetypes=[("CSV","*.csv")])
        if p:
            try: export_csv(self.db,p); self.status.set(f"Exportado: {p}")
            except Exception as e: messagebox.showerror("Exportación",str(e))

    def export_json(self):
        p=filedialog.asksaveasfilename(defaultextension=".json",filetypes=[("JSON","*.json")])
        if p:
            try: export_json(self.db,p); self.status.set(f"Exportado: {p}")
            except Exception as e: messagebox.showerror("Exportación",str(e))

    def summary(self):
        n=self.db.execute("SELECT COUNT(*) FROM observations").fetchone()[0]
        p=self.db.execute("SELECT COUNT(*) FROM observations WHERE latitude IS NOT NULL AND longitude IS NOT NULL").fetchone()[0]
        t=self.db.execute("SELECT COUNT(*) FROM marauder_track").fetchone()[0]
        messagebox.showinfo("Resumen",f"Observaciones: {n}\nObservaciones con coordenadas: {p}\nPuntos del recorrido Marauder: {t}\nObjetivos manuales: {len(targets(self.db))}\n\nLa coordenada observada no se atribuye como ubicación física exacta del router.")

    def destroy(self):
        try: self.db.close()
        finally: super().destroy()

if __name__ == "__main__":
    Wardrive().mainloop()
