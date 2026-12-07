# Marauder Wardrive iOS

La versión iOS debe ser una aplicación nativa Swift/SwiftUI. No se intentará empaquetar el programa Python/Kivy como APK ni reutilizarlo como si iOS permitiese acceso genérico a USB/Bluetooth.

## Arquitectura prevista
- Interfaz SwiftUI con tema oscuro.
- Persistencia local SQLite/Core Data.
- Importación/exportación CSV, JSON y GPX con los mismos campos que la versión Linux.
- Objetivos manuales persistentes y buscador.
- Capa de transporte separada: USB primero, Bluetooth LE como alternativa.
- La aplicación visualiza/importa capturas realizadas por Marauder; no realiza escaneo Wi-Fi independiente.

## Restricciones de conexión que deben validarse
- USB en iOS: el acceso serial genérico no está garantizado. Para accesorios externos se requiere un modo compatible con iOS (por ejemplo, ExternalAccessory/MFi y protocolo declarado por el accesorio) o una ruta USB-C/Lightning que iOS exponga a la app.
- Bluetooth: CoreBluetooth permite BLE; no equivale a Bluetooth Classic/SPP. Se necesitan UUID de servicio/característica y formato real de mensajes del firmware.
- No se inventarán UUID, comandos ni protocolo. La integración de datos se habilitará cuando se verifique con Marauder V8 ESP32-C5 y firmware original.

## Construcción
Abrir el proyecto iOS en Xcode en macOS, configurar el Bundle Identifier y firmar con el Apple ID del desarrollador. La compilación e instalación requieren Xcode y un dispositivo compatible; no se puede compilar una app iOS desde Linux.
