# Marauder Wardrive iOS

Aplicación iOS para importar, conservar, consultar y representar capturas realizadas por un dispositivo Marauder. El desarrollo se realiza en la rama `review/marauder-wardrive-ios`; `main` permanece sin modificaciones.

## Primera base incorporada

- Proyecto iOS generado mediante XcodeGen.
- Interfaz SwiftUI en tema oscuro.
- Modelos Codable para capturas, sesiones, objetivos guardados y puntos de ruta.
- Persistencia local JSON con escritura atómica.
- Analizador CSV con soporte para campos entrecomillados.

## Requisitos acordados

- iPhone 13, iOS 17 o posterior.
- Marauder V8 ESP32-C5 con firmware original.
- USB prioritario y Bluetooth alternativo, sujeto a validar el protocolo real y las limitaciones de accesorios de iOS.
- Importación desde archivos: CSV, JSON y GPX.
- Cartografía offline detallada de España, incluidas Península, Baleares, Canarias, Ceuta y Melilla.
- Separar coordenadas de captura del recorrido GPS del Marauder.
- No inferir que toda MAC corresponde a un router ni confundir posición de captura con ubicación física del dispositivo.

## Compilar

1. Instala XcodeGen: `brew install xcodegen`.
2. Genera el proyecto: `xcodegen generate`.
3. Abre `MarauderWardrive.xcodeproj` o compila con `xcodebuild`.

El workflow compilará para iOS Simulator sin firma.

## Pendiente; no implementado todavía

Conexión USB/Bluetooth, importadores WiGLE/JSON/GPX completos, mapa offline PMTiles con etiquetas y overlays, buscador, exportación y pruebas de integración. La pantalla de mapa actual es informativa y no dibuja datos ficticios. La compilación CI debe pasar antes de considerar validada esta base.

## Precisión geográfica

Las coordenadas asociadas a una captura indican dónde estaba el receptor Marauder cuando registró la señal. No demuestran la ubicación física exacta del punto de acceso o terminal detectado.
