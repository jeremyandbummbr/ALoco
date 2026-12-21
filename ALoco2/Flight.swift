import Foundation
import CoreLocation

struct Place: Codable, Identifiable, Equatable {
    var id = UUID()
    let name: String
    let lat, lon: Double
    var coordinate: CLLocationCoordinate2D { .init(latitude: lat, longitude: lon) }
    var label: String { String(format: "%.5f, %.5f", lat, lon) }
    init(_ name: String, _ point: CLLocationCoordinate2D) {
        self.name = name
        lat = point.latitude
        lon = point.longitude
    }
    static func parse(_ query: String) -> Place? {
        let parts = query.split(separator: ",", omittingEmptySubsequences: false)
        guard parts.count == 2, let lat = Double(parts[0].trimmingCharacters(in: .whitespacesAndNewlines)),
              let lon = Double(parts[1].trimmingCharacters(in: .whitespacesAndNewlines)),
              (-90...90).contains(lat), (-180...180).contains(lon) else { return nil }
        return Place("Coordinates", .init(latitude: lat, longitude: lon))
    }
}

struct Track {
    let points: [CLLocationCoordinate2D]
    let lengths: [Double]
    var distance: Double { lengths.last ?? 0 }
    init(_ points: [CLLocationCoordinate2D]) {
        self.points = points
        var totals = [0.0]
        for (a,b) in zip(points, points.dropFirst()) {
            let d = CLLocation(latitude:a.latitude,longitude:a.longitude)
                .distance(from: CLLocation(latitude:b.latitude,longitude:b.longitude))
            totals.append(totals.last! + d)
        }
        lengths = totals
    }
    func point(at meters: Double) -> CLLocationCoordinate2D? {
        guard !points.isEmpty else { return nil }
        if meters <= 0 { return points.first }
        if meters >= distance { return points.last }
        var low = 0, high = points.count - 1
        while high - low > 1 {
            let mid = (low + high) / 2
            if lengths[mid] <= meters { low = mid } else { high = mid }
        }
        let f = (meters - lengths[low]) / (lengths[high] - lengths[low])
        let a = points[low], b = points[high]
        var delta = b.longitude - a.longitude
        if abs(delta) > 180 { delta += delta > 0 ? -360 : 360 }
        var lon = a.longitude + f * delta
        if abs(lon) > 180 { lon += lon > 0 ? -360 : 360 }
        return .init(latitude:a.latitude + f * (b.latitude - a.latitude), longitude:lon)
    }
}

struct LinkError: LocalizedError {
    let stage: String
    let detail: String
    init(_ stage: String, _ detail: String) { self.stage = stage; self.detail = detail }
    var errorDescription: String? { "\(stage) · \(detail)" }
    static func message(_ stage: String, _ raw: String) -> LinkError {
        let s = raw.lowercased()
        if s.contains("refused") || s.contains("os error 61") {
            return LinkError(stage, "The phone refused the connection. Check the active ALoco profile and try Wi-Fi. This does not establish a pairing failure.")
        }
        if s.contains("timed out") || s.contains("timeout") {
            return LinkError(stage, "No reply. Unlock this iPhone, check the VPN and retry on Wi-Fi.")
        }
        return LinkError(stage, String(raw.prefix(220)))
    }
}
