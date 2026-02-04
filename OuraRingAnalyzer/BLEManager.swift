import Foundation
import CoreBluetooth
import Combine

class BLEManager: NSObject, ObservableObject, CBCentralManagerDelegate, CBPeripheralDelegate {

    // MARK: - Published Properties
    @Published var isConnected: Bool = false
    @Published var isScanning: Bool = false
    @Published var peripherals: [CBPeripheral] = []

    // Live Data Streams
    @Published var heartRate: Double = 0.0
    @Published var hrv: Double = 0.0
    @Published var temperature: Double = 0.0
    @Published var motionX: Double = 0.0
    @Published var motionY: Double = 0.0
    @Published var motionZ: Double = 0.0

    @Published var batteryLevel: Int = 0

    // MARK: - Internal Properties
    private var centralManager: CBCentralManager!
    private var connectedPeripheral: CBPeripheral?
    private var isMockMode: Bool = true // Default to Mock Mode for testing
    private var mockTimer: AnyCancellable?

    // MARK: - Protocol Constants
    // These are based on the PROTOCOL.md research
    // Note: In a real implementation, we'd need the actual Service UUIDs.
    // We will scan for any device with "Oura" in the name or specific services if known.

    // MARK: - Init
    override init() {
        super.init()
        // Initialize Central Manager
        centralManager = CBCentralManager(delegate: self, queue: nil)
    }

    func startScanning(mock: Bool = true) {
        self.isMockMode = mock

        if isMockMode {
            print("BLEManager: Starting Mock Mode...")
            startMockDataGeneration()
            isConnected = true
        } else {
            print("BLEManager: Starting BLE Scan...")
            isScanning = true
            // Scan for everything for now, or filter by service if we had the specific UUID
            centralManager.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
        }
    }

    func stopScanning() {
        if isMockMode {
            stopMockDataGeneration()
            isConnected = false
        } else {
            centralManager.stopScan()
            isScanning = false
        }
    }

    func connect(to peripheral: CBPeripheral) {
        guard !isMockMode else { return }

        centralManager.stopScan()
        isScanning = false
        connectedPeripheral = peripheral
        peripheral.delegate = self
        centralManager.connect(peripheral, options: nil)
    }

    func disconnect() {
        if isMockMode {
            stopMockDataGeneration()
            isConnected = false
        } else {
            if let p = connectedPeripheral {
                centralManager.cancelPeripheralConnection(p)
            }
        }
    }

    // MARK: - Mock Data Logic

    private func startMockDataGeneration() {
        // Generate data every second
        mockTimer = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.generateMockData()
            }
    }

    private func stopMockDataGeneration() {
        mockTimer?.cancel()
        mockTimer = nil
    }

    private func generateMockData() {
        // Simulate Heart Rate: 50 - 100 bpm with some random walk
        let currentHR = heartRate > 0 ? heartRate : 70.0
        let hrChange = Double.random(in: -2...2)
        heartRate = min(max(currentHR + hrChange, 50), 100)

        // Simulate HRV (RMSSD): 20 - 80 ms
        let currentHRV = hrv > 0 ? hrv : 45.0
        let hrvChange = Double.random(in: -5...5)
        hrv = min(max(currentHRV + hrvChange, 20), 80)

        // Simulate Temperature: 36.0 - 37.5 Celsius
        let currentTemp = temperature > 0 ? temperature : 36.5
        let tempChange = Double.random(in: -0.1...0.1)
        temperature = min(max(currentTemp + tempChange, 36.0), 37.5)

        // Simulate Motion (Accel vectors)
        motionX = Double.random(in: -1.0...1.0)
        motionY = Double.random(in: -1.0...1.0)
        motionZ = Double.random(in: -1.0...1.0)

        // Simulate Battery
        if batteryLevel == 0 { batteryLevel = 100 }

        // Print for debug
        // print("Mock Data: HR: \(Int(heartRate)), HRV: \(Int(hrv)), Temp: \(String(format: "%.1f", temperature))")
    }

    // MARK: - CBCentralManagerDelegate

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            print("BLE: Bluetooth is powered on")
        case .poweredOff:
            print("BLE: Bluetooth is powered off")
            isConnected = false
        case .unsupported:
            print("BLE: Bluetooth is unsupported")
        case .unauthorized:
            print("BLE: Bluetooth is unauthorized")
        default:
            break
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String : Any], rssi RSSI: NSNumber) {
        if !peripherals.contains(peripheral) {
            // Filter for Oura if name is available, otherwise add all for now
            if let name = peripheral.name, name.contains("Oura") {
                print("BLE: Discovered Oura Ring: \(name)")
                peripherals.append(peripheral)
            } else if let name = peripheral.name {
                 // For debugging purposes, list other devices too or strictly filter
                 // print("BLE: Discovered \(name)")
            }
        }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        print("BLE: Connected to \(peripheral.name ?? "device")")
        isConnected = true
        peripheral.discoverServices(nil) // In real app, provide [ServiceUUID]
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        print("BLE: Disconnected")
        isConnected = false
        connectedPeripheral = nil
    }

    // MARK: - CBPeripheralDelegate

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        if let services = peripheral.services {
            for service in services {
                print("BLE: Discovered service \(service.uuid)")
                // Discover characteristics for custom Oura services or Standard ones
                peripheral.discoverCharacteristics(nil, for: service)
            }
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        if let characteristics = service.characteristics {
            for characteristic in characteristics {
                // Here we would match against the Oura handles/UUIDs if we were not using handles directly.
                // Note: CoreBluetooth works with UUIDs mainly. Accessing by Handle directly is lower level
                // and sometimes requires specific handling or identifying the Characteristic object *by* its handle property if exposed,
                // but usually we map UUID -> Characteristic.

                // For the purpose of this scaffold, we look for standard Battery or Heart Rate if available,
                // or the specific custom UUIDs if we had them.

                print("BLE: Found characteristic \(characteristic.uuid)")

                // Enable notifications if it matches our target
                // peripheral.setNotifyValue(true, for: characteristic)
            }
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let data = characteristic.value else { return }

        // This is where we would parse the protocol based on PROTOCOL.md
        // Example:
        // if characteristic.uuid == ... { parse ... }

        print("BLE: Received data \(data.count) bytes")
    }
}
