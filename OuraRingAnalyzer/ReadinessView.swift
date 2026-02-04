import SwiftUI
import Charts
import CoreData

struct ReadinessView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject var bleManager: BLEManager

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \DailyInsight.date, ascending: true)],
        animation: .default)
    private var insights: FetchedResults<DailyInsight>

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    if let today = insights.last {
                        ScoreCard(title: "Readiness Score", score: Int(today.readinessScore), color: .green)

                        HStack(spacing: 20) {
                            MetricBox(title: "HRV (Avg)", value: String(format: "%.0f ms", today.rmssd), icon: "waveform.path.ecg")
                            MetricBox(title: "Activity", value: String(format: "%.0f", today.activityScore), icon: "flame.fill")
                        }
                        .padding(.horizontal)
                    } else {
                        VStack {
                            Text("No Readiness Data")
                            Text("Mocking Live Data...")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                    }

                    VStack(alignment: .leading) {
                        Text("HRV Trends")
                            .font(.headline)

                        if !insights.isEmpty {
                            Chart(insights) { insight in
                                LineMark(
                                    x: .value("Date", insight.date ?? Date()),
                                    y: .value("HRV", insight.rmssd)
                                )
                                .foregroundStyle(.orange)
                                .interpolationMethod(.catmullRom)
                            }
                            .frame(height: 200)
                        } else {
                            Text("Waiting for data...")
                                .frame(height: 200)
                                .frame(maxWidth: .infinity)
                                .background(Color.gray.opacity(0.1))
                        }
                    }
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(.systemBackground)).shadow(radius: 2))
                    .padding(.horizontal)
                }
                .padding(.top)
            }
            .navigationTitle("Readiness")
            .background(Color(.systemGroupedBackground))
        }
    }
}

struct MetricBox: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Image(systemName: icon)
                Text(title)
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            Text(value)
                .font(.title2)
                .bold()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(RoundedRectangle(cornerRadius: 10).fill(Color(.secondarySystemBackground)))
    }
}
