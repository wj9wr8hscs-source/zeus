import Foundation
import Combine
import CoreBluetooth
import ExternalAccessory

/// Discovery only. Data transfer remains disabled until the Marauder firmware
/// protocol, BLE UUIDs and iOS-compatible USB accessory profile are verified.
@MainActor
final class TransportDiscovery: NSObject, ObservableObject, CBCentralManagerDelegate {
    @Published private(set) var bluetoothState = "Bluetooth aún no inicializado"
    @Published private(set) var discoveredBLE: [String] = []
    @Published private(set) var connectedUSBAccessories: [String] = []
    private var central: CBCentralManager?

    func refreshUSB() {
        connectedUSBAccessories = EAAccessoryManager.shared().connectedAccessories.map {
            "\($0.manufacturer) \($0.name)".trimmingCharacters(in: .whitespaces)
        }
    }

    func startBluetoothDiscovery() {
        if central == nil {
            central = CBCentralManager(delegate: self, queue: .main)
        } else if central?.state == .poweredOn {
            central?.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
        }
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            bluetoothState = "Bluetooth activo; buscando dispositivos BLE"
            central.scanForPeripherals(withServices: nil, options: nil)
        case .poweredOff: bluetoothState = "Bluetooth desactivado"
        case .unauthorized: bluetoothState = "Permiso Bluetooth no autorizado"
        case .unsupported: bluetoothState = "BLE no compatible"
        case .resetting: bluetoothState = "Bluetooth reiniciándose"
        case .unknown: bluetoothState = "Estado Bluetooth desconocido"
        @unknown default: bluetoothState = "Estado Bluetooth no reconocido"
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String : Any], rssi RSSI: NSNumber) {
        let label = peripheral.name ?? peripheral.identifier.uuidString
        if !discoveredBLE.contains(label) { discoveredBLE.append(label) }
    }
}
