import Foundation
import CoreData

class DataProcessor {
    static let shared = DataProcessor()

    private init() {}

    // MARK: - Core Data Saving

    func saveRawDataPoint(hr: Double, hrv: Double, temp: Double, accel: (x: Double, y: Double, z: Double), context: NSManagedObjectContext) {
        let point = RawDataPoint(context: context)
        point.timestamp = Date()
        point.hr = hr
        point.hrv = hrv
        point.temperature = temp
        point.accelX = accel.x
        point.accelY = accel.y
        point.accelZ = accel.z

        do {
            try context.save()
        } catch {
            print("Error saving raw data: \(error)")
        }
    }

    func generateDailyInsight(for date: Date, context: NSManagedObjectContext) {
        // Fetch raw data for the day
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: date)
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!

        let request: NSFetchRequest<RawDataPoint> = RawDataPoint.fetchRequest()
        request.predicate = NSPredicate(format: "timestamp >= %@ AND timestamp < %@", startOfDay as NSDate, endOfDay as NSDate)

        do {
            let dataPoints = try context.fetch(request)
            guard !dataPoints.isEmpty else { return }

            // Calculate Metrics
            let avgHRV = dataPoints.map { $0.hrv }.reduce(0, +) / Double(max(dataPoints.count, 1))
            let avgTemp = dataPoints.map { $0.temperature }.reduce(0, +) / Double(max(dataPoints.count, 1))

            // Heuristics for Scores (simplified for scaffold)
            let sleepScore = calculateSleepScore(dataPoints: dataPoints)
            let activityScore = calculateActivityScore(dataPoints: dataPoints)
            let readinessScore = calculateReadiness(sleepScore: sleepScore, avgHRV: avgHRV, activityScore: activityScore)

            // Check if insight exists, else create
            let insightRequest: NSFetchRequest<DailyInsight> = DailyInsight.fetchRequest()
            insightRequest.predicate = NSPredicate(format: "date >= %@ AND date < %@", startOfDay as NSDate, endOfDay as NSDate)

            let insights = try context.fetch(insightRequest)
            let dailyInsight = insights.first ?? DailyInsight(context: context)

            dailyInsight.date = startOfDay
            dailyInsight.rmssd = avgHRV
            dailyInsight.sleepScore = sleepScore
            dailyInsight.activityScore = activityScore
            dailyInsight.readinessScore = readinessScore

            try context.save()
            print("Generated Insight: Sleep \(sleepScore), Readiness \(readinessScore)")

        } catch {
            print("Error generating insights: \(error)")
        }
    }

    // MARK: - Algorithmic Calculations

    /// Calculates RMSSD from a list of Inter-Beat Intervals (IBIs) in milliseconds
    func calculateRMSSD(ibis: [Double]) -> Double {
        guard ibis.count > 1 else { return 0.0 }

        var sumSquaredDiffs = 0.0
        for i in 0..<(ibis.count - 1) {
            let diff = ibis[i+1] - ibis[i]
            sumSquaredDiffs += (diff * diff)
        }

        let meanSquaredDiff = sumSquaredDiffs / Double(ibis.count - 1)
        return sqrt(meanSquaredDiff)
    }

    /// Heuristic Sleep Score (0-100)
    /// Based on motion inactivity and HRV variance during "night" hours
    private func calculateSleepScore(dataPoints: [RawDataPoint]) -> Double {
        // In a real app, we'd detect sleep stages.
        // For scaffold: Score based on data quantity (simulated duration) and low movement.

        let count = Double(dataPoints.count)
        // Assume 1 point per second -> count = seconds
        let simulatedDurationHours = count / 3600.0

        // Target: 8 hours
        let durationScore = min((simulatedDurationHours / 8.0) * 100.0, 100.0)

        // Movement penalty (simplified)
        let highMotionCount = dataPoints.filter { abs($0.accelX) > 1.5 || abs($0.accelY) > 1.5 || abs($0.accelZ) > 1.5 }.count
        let motionPenalty = (Double(highMotionCount) / max(count, 1.0)) * 50.0 // Penalty up to 50 points

        return max(durationScore - motionPenalty, 0.0)
    }

    /// Heuristic Activity Score (0-100)
    private func calculateActivityScore(dataPoints: [RawDataPoint]) -> Double {
        // Based on high motion count
        let highMotionCount = dataPoints.filter { abs($0.accelX) > 1.2 || abs($0.accelY) > 1.2 || abs($0.accelZ) > 1.2 }.count
        // Arbitrary target: 1000 "active seconds" per day
        return min((Double(highMotionCount) / 1000.0) * 100.0, 100.0)
    }

    /// Weighted Readiness Score
    /// 40% Sleep, 30% HRV, 30% Activity Balance
    private func calculateReadiness(sleepScore: Double, avgHRV: Double, activityScore: Double) -> Double {
        // Normalize HRV (Assume 100ms is max "perfect" score)
        let hrvScore = min((avgHRV / 100.0) * 100.0, 100.0)

        return (sleepScore * 0.4) + (hrvScore * 0.3) + (activityScore * 0.3)
    }
}
