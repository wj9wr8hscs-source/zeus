# Marauder Wardrive

Aplicación multiplataforma para gestionar capturas realizadas por Marauder V8 ESP32-C5.

- Linux: aplicación de escritorio Python/Tkinter, ejecutable con Python 3.
- iOS: aplicación nativa SwiftUI, compilable con Xcode en macOS.
- Intercambio de datos mediante CSV, JSON y GPX.
- Persistencia local y objetivos manuales.
- USB prioritario y Bluetooth LE alternativo como objetivo de integración; el protocolo real debe verificarse antes de activar transmisión/recepción.

El teléfono/ordenador no realiza el escaneo Wi-Fi del Marauder. La app organiza las capturas. Las coordenadas de observación y el recorrido GPS del receptor se mantienen separados; no se atribuye al router la posición del receptor como ubicación física exacta.

Consulta `linux/README.md` e `ios/README.md` para instrucciones y limitaciones.
