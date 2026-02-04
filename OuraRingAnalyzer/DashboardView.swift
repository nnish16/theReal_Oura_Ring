import SwiftUI
import CoreData

struct DashboardView: View {
    @StateObject private var bleManager = BLEManager()
    @Environment(\.managedObjectContext) private var viewContext

    var body: some View {
        TabView {
            ReadinessView()
                .tabItem {
                    Label("Readiness", systemImage: "bolt.heart.fill")
                }

            SleepView()
                .tabItem {
                    Label("Sleep", systemImage: "bed.double.fill")
                }

            ActivityView()
                .tabItem {
                    Label("Activity", systemImage: "figure.walk")
                }

            SettingsView(bleManager: bleManager)
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
        .environmentObject(bleManager)
        .onAppear {
            // Start scanning (Mock Mode by default)
            bleManager.startScanning(mock: true)
        }
        .onReceive(bleManager.$heartRate) { _ in
            // Listen to data stream and save to Core Data
            // Throttling: In a real app, we wouldn't save every single tick to Core Data directly on the main thread
            // For scaffold, we'll save periodically or on significant changes.
            // Here, let's just trigger a save via DataProcessor every 10 seconds or similar?
            // Or better, let the DataProcessor subscribe.

            // For simplicity in this scaffold, we'll save the latest point here:
            DataProcessor.shared.saveRawDataPoint(
                hr: bleManager.heartRate,
                hrv: bleManager.hrv,
                temp: bleManager.temperature,
                accel: (bleManager.motionX, bleManager.motionY, bleManager.motionZ),
                context: viewContext
            )
        }
    }
}

struct ActivityView: View {
    var body: some View {
        NavigationView {
            VStack {
                Text("Activity Insights")
                    .font(.title)
                Text("Step counting from accel data...")
                    .foregroundStyle(.secondary)
            }
            .navigationTitle("Activity")
        }
    }
}

struct SettingsView: View {
    @ObservedObject var bleManager: BLEManager

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Connection")) {
                    if bleManager.isConnected {
                        Text("Status: Connected")
                            .foregroundColor(.green)
                    } else {
                        Text("Status: Disconnected")
                            .foregroundColor(.red)
                    }

                    Button("Scan for Ring") {
                        bleManager.startScanning(mock: false)
                    }

                    Button("Start Mock Mode") {
                        bleManager.startScanning(mock: true)
                    }
                }

                Section(header: Text("Live Data")) {
                    HStack {
                        Text("Heart Rate")
                        Spacer()
                        Text("\(Int(bleManager.heartRate)) bpm")
                    }
                    HStack {
                        Text("HRV")
                        Spacer()
                        Text("\(Int(bleManager.hrv)) ms")
                    }
                    HStack {
                        Text("Temp")
                        Spacer()
                        Text(String(format: "%.1f °C", bleManager.temperature))
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}
