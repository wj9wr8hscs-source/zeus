# Marauder Wardrive iOS

Proyecto nativo SwiftUI para iPhone/iPad. Abrir `MarauderWardrive.xcodeproj` con Xcode en macOS.

## Estado de esta primera base
- Interfaz oscura SwiftUI.
- Persistencia local de observaciones y objetivos manuales en Application Support.
- Búsqueda por MAC/BSSID, SSID y tipo.
- Importación JSON con el esquema exportado por Linux.
- Descubrimiento BLE mediante CoreBluetooth.
- Enumeración de accesorios externos visibles para iOS mediante ExternalAccessory.
- Proyecto Xcode y workflow de compilación para simulador.

## Pendiente antes de considerar la versión terminada
- Importación CSV y GPX y exportación desde la interfaz.
- Cartografía detallada offline de España y representación separada de puntos de observación y track del receptor.
- Integración de transporte real con Marauder V8 ESP32-C5.
- Pruebas de instalación en iPhone físico y firma con el Apple ID del usuario.

## USB prioritario y Bluetooth alternativo
La app muestra primero los accesorios USB que iOS expone y permite descubrir dispositivos BLE. Esto todavía no es una conexión de datos completa:
- USB en iOS no ofrece un puerto serie genérico a cualquier app. Para comunicación hacen falta un accesorio/protocolo compatible con ExternalAccessory (incluido en el perfil del accesorio) o una vía USB que iOS exponga expresamente.
- CoreBluetooth cubre BLE, no Bluetooth Classic/SPP. Se necesitan UUID reales de servicio/característica y el formato de mensajes del firmware.
- No se inventan UUID, comandos ni paquetes. La lectura/escritura se activará tras verificar el protocolo con el Marauder V8 ESP32-C5 y firmware original.

## Compilar
Abrir `MarauderWardrive.xcodeproj`, seleccionar el destino iOS Simulator o el iPhone conectado, configurar el equipo de firma para dispositivo físico y compilar. La compilación requiere macOS/Xcode; no se puede generar un binario iOS instalable desde Linux.
