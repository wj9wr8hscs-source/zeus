# Marauder Wardrive Android — 0.1.0

Proyecto Android basado en Python/Kivy. Esta rama es independiente de la aplicación iOS.

## Incluido
- Interfaz oscura Kivy.
- SQLite persistente en el almacenamiento privado de la app.
- Importación CSV, JSON y GPX.
- Buscador por MAC/BSSID, SSID y tipo.
- Objetivos manuales persistentes.
- Exportación CSV y JSON.
- Separación de observaciones (waypoints GPX) y recorrido del receptor (track/route GPX).
- Pruebas unitarias de la capa de datos.

## Compilar APK desde Linux
Ubuntu/Debian recomendado. Instala Java 17, Buildozer y dependencias del sistema indicadas en la documentación oficial de Buildozer. Después:

```bash
cd android/marauder_wardrive
python3 -m pip install --user buildozer cython
buildozer android debug
```

El primer build descarga Android SDK/NDK y necesita Internet. El APK se genera en `bin/` si el proceso termina correctamente.

## CI
El workflow `.github/workflows/android-apk.yml` compila en GitHub Actions y publica el APK como artefacto cuando el build tiene éxito.

## Limitaciones declaradas
- No se ejecuta escaneo Wi-Fi/Bluetooth desde el teléfono ni se intercepta tráfico. La app organiza/importa datos capturados por Marauder.
- No se ha implementado el protocolo USB serial ni Bluetooth del Marauder; requiere especificación del firmware y pruebas con Marauder V8 ESP32-C5.
- No se incluye aún cartografía offline detallada de España. No se asigna al router la coordenada del receptor como si fuese su ubicación física.
- La compatibilidad mínima declarada es Android 8.0/API 26, pero la compilación y permisos deben verificarse en dispositivos reales.
- El selector de archivos depende de Plyer y de las restricciones de almacenamiento de cada versión Android; debe probarse en terminal real.

## Pruebas locales
```bash
cd android/marauder_wardrive
python3 -m unittest discover -s tests -v
python3 -m py_compile main.py core.py
```
