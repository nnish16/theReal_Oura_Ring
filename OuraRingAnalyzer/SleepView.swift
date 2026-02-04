import SwiftUI
import Charts
import CoreData

struct SleepView: View {
    @Environment(\.managedObjectContext) private var viewContext

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \DailyInsight.date, ascending: true)],
        animation: .default)
    private var insights: FetchedResults<DailyInsight>

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    if let today = insights.last {
                        ScoreCard(title: "Sleep Score", score: Int(today.sleepScore), color: .indigo)
                    } else {
                        Text("No Sleep Data Yet")
                            .font(.headline)
                            .padding()
                    }

                    VStack(alignment: .leading) {
                        Text("Sleep Trends")
                            .font(.headline)

                        if !insights.isEmpty {
                            Chart(insights) { insight in
                                LineMark(
                                    x: .value("Date", insight.date ?? Date()),
                                    y: .value("Score", insight.sleepScore)
                                )
                                .foregroundStyle(.indigo)
                                .symbol(by: .value("Type", "Sleep"))

                                PointMark(
                                    x: .value("Date", insight.date ?? Date()),
                                    y: .value("Score", insight.sleepScore)
                                )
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

                    Button("Process Data (Simulate Night)") {
                        DataProcessor.shared.generateDailyInsight(for: Date(), context: viewContext)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.top)
            }
            .navigationTitle("Sleep")
            .background(Color(.systemGroupedBackground))
        }
    }
}

struct ScoreCard: View {
    let title: String
    let score: Int
    let color: Color

    var body: some View {
        VStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            ZStack {
                Circle()
                    .stroke(color.opacity(0.3), lineWidth: 10)

                Circle()
                    .trim(from: 0, to: Double(score) / 100.0)
                    .stroke(color, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))

                Text("\(score)")
                    .font(.system(size: 40, weight: .bold))
            }
            .frame(width: 120, height: 120)
            .padding()
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.systemBackground)).shadow(radius: 4))
    }
}
