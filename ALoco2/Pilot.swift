import Combine
import SwiftUI
import MapKit
import Network

@MainActor final class Pilot: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let link = LinkEngine()
    private let gps = CLLocationManager()
    private let monitor = NWPathMonitor()
    private var loop: Task<Void,Never>?
    private var planning: MKDirections?
    private var planningID = UUID()
    @Published var busy = false
    @Published var paired = Vault.load() != nil
    @Published var diagnostics = "No test yet"
    @Published var network = "Checking network"
    @Published var failure: String?
    @Published var pendingRestore = UserDefaults.standard.bool(forKey:"restore")
    @Published var active: Place?
    @Published var selected: Place?
    @Published var start: Place?
    @Published var track: Track?
    @Published var traveled = 0.0
    @Published var speed = 25.0
    @Published var paused = false
    @Published var preparing = false
    @Published var status = "Ready to explore"
    @Published var saved = (try? JSONDecoder().decode([Place].self,from: UserDefaults.standard.data(forKey:"saved") ?? Data())) ?? []
    @Published var camera: MapCameraPosition = .userLocation(fallback:.automatic)
    @Published var canLocate = false
    @Published var flight: Place?
    @Published var arrival: UUID?
    func locate() {
        if permission == .notDetermined { gps.requestWhenInUseAuthorization() }
        else if [.denied,.restricted].contains(permission) {
            if let url = URL(string:UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            return
        }
        camera = .userLocation(fallback:.automatic)
    }
    private func fly(to point: Place) {
        if UIAccessibility.isReduceMotionEnabled {
            camera = .camera(MapCamera(centerCoordinate:point.coordinate,distance:1500))
        } else {
            flight = Place(point.name,point.coordinate)
        }
    }
    @Published var background = UserDefaults.standard.bool(forKey:"background")
    var permission: CLAuthorizationStatus { gps.authorizationStatus }
    @Published var permissionNote = ""
    @Published var restoring = false

    override init() {
        super.init()
        gps.delegate = self
        gps.showsBackgroundLocationIndicator = true
        gps.pausesLocationUpdatesAutomatically = false
        gps.desiredAccuracy = kCLLocationAccuracyHundredMeters
        monitor.pathUpdateHandler = { [weak self] path in
            let label = path.status != .satisfied ? "Offline" : path.usesInterfaceType(.wifi) ? "Wi-Fi" : path.usesInterfaceType(.cellular) ? "Cellular" : "Other network"
            Task { @MainActor in self?.network = label }
        }
        monitor.start(queue:.init(label:"flight.network"))
    }
    func configureGPS() {
        UserDefaults.standard.set(background,forKey:"background")
        canLocate = [.authorizedAlways,.authorizedWhenInUse].contains(permission)
        if background && active != nil && [.authorizedAlways,.authorizedWhenInUse].contains(permission) {
            gps.allowsBackgroundLocationUpdates = true
            gps.startUpdatingLocation()
        } else {
            gps.stopUpdatingLocation()
            gps.allowsBackgroundLocationUpdates = false
        }
        permissionNote = background && [.denied,.restricted].contains(permission) ? "Location permission is off. Background updates are unavailable." : ""
    }
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in self.configureGPS() }
    }
    func focus(_ point: Place, move: Bool = true) {
        guard !preparing, !busy else { return }
        if active == nil { track = nil }
        selected = point
        if move {
            fly(to:point)
        }
    }
    func favorite(_ point: Place) -> Bool {
        saved.contains { $0.label == point.label }
    }
    func toggle(_ point: Place) {
        if favorite(point) { saved.removeAll { $0.label == point.label } }
        else { saved.insert(point,at:0) }
        UserDefaults.standard.set(try? JSONEncoder().encode(saved),forKey:"saved")
    }
    func cancelRoute() {
        planningID = UUID()
        planning?.cancel()
        preparing = false
        start = nil
        track = nil
        traveled = 0
        paused = false
    }
    func plan() async {
        guard let start, let selected, active == nil, !preparing else { return }
        let request = MKDirections.Request()
        request.source = MKMapItem(location:.init(latitude:start.lat,longitude:start.lon),address:nil)
        request.destination = MKMapItem(location:.init(latitude:selected.lat,longitude:selected.lon),address:nil)
        request.transportType = .automobile
        let id = UUID()
        planningID = id
        let directions = MKDirections(request:request)
        planning = directions
        preparing = true
        defer { if id == planningID { preparing = false; planning = nil } }
        do {
            let response = try await directions.calculate()
            guard id == planningID else { return }
            guard let line = response.routes.first?.polyline, line.pointCount > 1 else {
                throw LinkError("Directions","No road route found.")
            }
            var points = Array(repeating:CLLocationCoordinate2D(),count:line.pointCount)
            line.getCoordinates(&points, range:NSRange(location:0,length:points.count))
            track = Track(points)
            let rect = line.boundingMapRect
            camera = .rect(rect.insetBy(dx:-max(rect.width*0.25,500),dy:-max(rect.height*0.65,500)))
        } catch { if id == planningID { failure = error.localizedDescription } }
    }
    func ingest(_ url: URL) async {
        guard !busy, active == nil, !pendingRestore else { return }
        busy = true
        let granted = url.startAccessingSecurityScopedResource()
        defer {
            if granted { url.stopAccessingSecurityScopedResource() }
            busy = false
        }
        failure = nil
        var step = "Read"
        do {
            let size = try url.resourceValues(forKeys:[.fileSizeKey]).fileSize ?? 0
            guard (1...262144).contains(size) else { throw LinkError("File","Expected a small RP plist.") }
            let data = try Data(contentsOf:url)
            step = "Import"
            try await link.accept(data)
            paired = true
            status = "Pairing saved"
            Transfer.discard()
            setupCode = ""
        } catch {
            let e = error as NSError
            failure = "\(step) (\(e.code)) · \(e.localizedDescription)"
        }
    }
    @Published var setupCode = ""
    func prepareRefresh() {
        guard paired, !busy, active == nil, !pendingRestore else { return }
        do {
            setupCode = try Transfer.publish()
            failure = nil
            status = "Ready for Mac refresh"
        } catch { failure = error.localizedDescription }
    }
    func receive() async {
        guard !busy, active == nil, !pendingRestore else { return }
        if !paired {
            do {
                if setupCode.isEmpty {
                    setupCode = try Transfer.publish()
                    print("ALoco public setup code",setupCode)
                }
                if let url = Bundle.main.url(forResource:"Setup",withExtension:"alocosealed") {
                    busy = true
                    defer { busy = false }
                    try await link.accept(Transfer.receive(url))
                    Transfer.discard()
                    setupCode = ""
                    paired = true
                    failure = nil
                    status = "Pairing saved"
                    try? FileManager.default.removeItem(at:Vault.incoming)
                    return
                }
            } catch { failure = "Mac setup · " + error.localizedDescription; return }
        }
        if (!paired || !setupCode.isEmpty) && FileManager.default.fileExists(atPath:Vault.inbox.path) {
            busy = true
            defer { busy = false }
            do {
                try await link.accept(Transfer.receive(Vault.inbox))
                Transfer.discard()
                paired = true
                setupCode = ""
                failure = nil
                status = "Pairing saved"
                try? FileManager.default.removeItem(at:Vault.inbox)
            } catch {
                failure = paired ? "Saved pairing kept. " + error.localizedDescription : "Transfer failed. Reopen Pair.command with this iPhone selected."
            }
        }
    }
    func forget() async {
        guard !busy, active == nil, !pendingRestore else { return }
        busy = true
        defer { busy = false }
        await link.close()
        do { try Vault.forget(); Transfer.discard(); setupCode = ""; paired = false; status = "Pairing removed" }
        catch { failure = error.localizedDescription }
    }
    private func record(_ needed: Bool) {
        pendingRestore = needed
        UserDefaults.standard.set(needed,forKey:"restore")
    }
    func perform(_ command: LinkEngine.Command, automatic: Bool = false) async {
        guard !busy, !preparing, !restoring || automatic else { return }
        if case .check = command, active != nil { return }
        busy = true
        defer { busy = false }
        if !automatic { status = "Connecting…"; failure = nil }
        let previous = active
        do {
            try await link.run(command)
            diagnostics = await link.endpoint
            switch command {
            case .check: status = "Location service ready"
            case .set(let point):
                active = point
                record(true)
                status = "Simulation active"
                if !automatic {
                    if track == nil {
                        fly(to:point)
                        arrival = UUID()
                    }
                    configureGPS()
                    beginLoop()
                }
            case .clear:
                active = nil
                record(false)
                cancelRoute()
                configureGPS()
                status = "Restore accepted"
                if canLocate { locate() }
            }
            if !automatic { UINotificationFeedbackGenerator().notificationOccurred(.success) }
        } catch {
            diagnostics = await link.endpoint
            failure = error.localizedDescription
            status = "Connection interrupted"
            if previous != nil || pendingRestore {
                loop?.cancel()
                active = nil
                record(true)
                cancelRoute()
                configureGPS()
            }
        }
    }
    func restore() async {
        guard !restoring else { return }
        restoring = true
        loop?.cancel()
        if let loop { await loop.value }
        restoring = false
        await perform(.clear)
    }
    private func beginLoop() {
        loop?.cancel()
        loop = Task { [weak self] in
            while !Task.isCancelled {
                let seconds = self?.track == nil ? 5.0 : 1.0
                do { try await Task.sleep(for:.seconds(seconds)) } catch { return }
                guard let self, var point = active, !Task.isCancelled else { return }
                if let track, !paused {
                    traveled = min(track.distance,traveled + speed * 0.44704 * seconds)
                    if let next = track.point(at:traveled) { point = Place("On route",next) }
                    if traveled >= track.distance {
                        point = Place("Arrived",track.points.last!)
                        cancelRoute()
                    }
                }
                await perform(.set(point), automatic:true)
            }
        }
    }
}
