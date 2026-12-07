# Marauder Wardrive — Linux

Aplicación de escritorio Python para Linux. No requiere Android SDK, Java ni Buildozer.

## Ejecutar
Requiere Python 3.10+ y Tkinter (en Debian/Ubuntu: `sudo apt install python3-tk`).

```bash
cd linux
python3 -m venv .venv
. .venv/bin/activate
python -m pip install -r requirements.txt
python main.py
```

La interfaz usa Tkinter y SQLite de la biblioteca estándar. Los datos se guardan en `~/.local/share/marauder-wardrive/wardrive.sqlite3`.

## Funciones
- Importación CSV, JSON y GPX.
- Búsqueda por MAC/BSSID, SSID y tipo.
- Objetivos manuales persistentes.
- Exportación CSV y JSON.
- Separación entre coordenadas de observación y recorrido GPS del Marauder.
- Preparada para descubrimiento USB serial prioritario y Bluetooth BLE alternativo.

## Conexión con Marauder V8 ESP32-C5
El descubrimiento de puertos y dispositivos no equivale a una conexión de datos funcional. No se envían comandos ni se interpreta un protocolo supuesto. Para activar lectura/escritura real hacen falta el protocolo serial y los UUID/servicio BLE exactos del firmware original, que deben verificarse con el dispositivo.

El escaneo Wi-Fi lo realiza el Marauder; esta aplicación gestiona capturas y no suplanta al hardware.

## Pruebas
```bash
python -m unittest discover -s tests -v
```
