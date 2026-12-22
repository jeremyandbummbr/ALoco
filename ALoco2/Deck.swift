import SwiftUI
import MapKit

@main struct ALocoFlight: App {
    var body: some Scene { WindowGroup { Deck() } }
}

extension Color {
    static let lagoon = Color(red:0.34,green:0.96,blue:0.84)
    static let ocean = Color(red:0.02,green:0.09,blue:0.16)
}

struct Owl: View {
    var size: CGFloat = 46
    var body: some View {
        Image("Owl").resizable().frame(width:size,height:size).clipShape(Circle())
            .overlay(Circle().stroke(.white.opacity(0.24),lineWidth:1))
            .shadow(color:.black.opacity(0.24),radius:6,y:4).accessibilityHidden(true)
    }
}

struct Deck: View {
    @StateObject private var pilot = Pilot()
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var setup = false
    @State private var searching = false
    @State private var satellite = false
    @State private var pulse = false
    private var motion: Animation? { reduce ? nil : .spring(duration:0.5,bounce:0.19) }
    var body: some View {
        ZStack {
            globe.ignoresSafeArea()
            if !reduce, let trip = pilot.flight {
                Flyover().id(trip.id).ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
            }
            VStack(spacing:12) {
                header
                Spacer()
                if pilot.active != nil || pilot.pendingRestore {
                    restoreButton.transition(.move(edge:.bottom).combined(with:.opacity))
                }
                controls
            }
            .padding(.horizontal,16).padding(.vertical,8)
        }
        .tint(.lagoon).preferredColorScheme(.dark)
        .animation(motion,value:pilot.selected?.id)
        .animation(motion,value:pilot.active != nil)
        .animation(motion,value:pilot.start?.id)
        .sheet(isPresented:$searching) {
            FinderPanel(pilot:pilot).presentationDetents([.medium,.large]).presentationDragIndicator(.visible)
        }
        .sheet(isPresented:$setup) {
            Connections(pilot:pilot).presentationDragIndicator(.visible)
        }
        .task { if pilot.permission == .notDetermined { pilot.locate() }; await pilot.receive() }
        .onChange(of:phase) { _,value in
            if value == .active { Task { await pilot.receive() } }
        }
        .onChange(of:pilot.failure) { _,error in if error != nil { setup = true } }
        .onAppear {
            if !reduce { withAnimation(.easeOut(duration:2).repeatForever(autoreverses:false)) { pulse = true } }
        }
    }

    private var globe: some View {
        MapReader { reader in
            Map(position:$pilot.camera,interactionModes:[.pan,.zoom,.rotate]) {
                if pilot.canLocate { UserAnnotation() }
                if let route = pilot.track {
                    MapPolyline(coordinates:route.points).stroke(Color.lagoon,style:StrokeStyle(lineWidth:6,lineCap:.round,lineJoin:.round))
                }
                if let start = pilot.start { Marker("Start",coordinate:start.coordinate).tint(.indigo) }
                if let p = pilot.active {
                    Annotation("Simulation target",coordinate:p.coordinate) {
                        ZStack {
                            Circle().stroke(Color.lagoon,lineWidth:2).frame(width:48,height:48)
                                .scaleEffect(pulse ? 1.65 : 0.6).opacity(pulse ? 0 : 1)
                            Owl(size:38)
                            if !reduce, let token = pilot.arrival {
                                Landing().id(token)
                            }
                        }
                    }.annotationTitles(.hidden)
                }
                if let p = pilot.selected, p.label != pilot.active?.label {
                    Annotation(p.name,coordinate:p.coordinate,anchor:.bottom) {
                        VStack(spacing:0) {
                            Owl(size:52)
                            Capsule().fill(Color.lagoon).frame(width:3,height:14)
                            Circle().fill(.white).frame(width:7,height:7)
                        }.id(p.id).transition(.scale(scale:0.25,anchor:.bottom).combined(with:.opacity))
                    }.annotationTitles(.hidden)
                }
            }
            .mapStyle(satellite ? .hybrid(elevation:.realistic) : .standard(elevation:.realistic,emphasis:.muted))
            .mapControls { }
            .mapCameraKeyframeAnimator(trigger:pilot.flight?.id) { current in
                let destination = pilot.flight?.coordinate ?? current.centerCoordinate
                let gap = CLLocation(latitude:destination.latitude,longitude:destination.longitude)
                    .distance(from:CLLocation(latitude:current.centerCoordinate.latitude,longitude:current.centerCoordinate.longitude))
                let high = min(18_000_000, max(1800, current.distance * 1.15, gap * 1.25))
                let duration = min(2.5, 0.85 + log1p(gap / 1500) * 0.21)
                KeyframeTrack(\MapCamera.centerCoordinate) {
                    CubicKeyframe(destination,duration:duration * 0.84)
                    LinearKeyframe(destination,duration:duration * 0.16)
                }
                KeyframeTrack(\MapCamera.distance) {
                    CubicKeyframe(high,duration:duration * 0.42)
                    CubicKeyframe(1500,duration:duration * 0.58)
                }
                KeyframeTrack(\MapCamera.pitch) {
                    CubicKeyframe(0,duration:duration * 0.42)
                    CubicKeyframe(32,duration:duration * 0.58)
                }
            }
            .onTapGesture { pixel in
                guard pilot.track == nil, let c = reader.convert(pixel,from:.local) else { return }
                withAnimation(motion) { pilot.focus(Place("Dropped pin",c),move:false) }
            }
        }
    }
    private var header: some View {
        HStack(spacing:10) {
            Button { searching = true } label: {
                HStack {
                    Image(systemName:"magnifyingglass")
                    Text("Search or paste coordinates").font(.subheadline).lineLimit(1).minimumScaleFactor(0.75)
                    Spacer()
                }.padding(.horizontal,17).frame(height:52).glassEffect(.regular.interactive())
            }.disabled(pilot.track != nil || pilot.preparing)
            Button { setup = true } label: {
                Owl(size:52).overlay(alignment:.bottomTrailing) {
                    Circle().fill(pilot.active != nil ? Color.lagoon : pilot.paired ? Color.white : Color.orange)
                        .frame(width:13,height:13).overlay(Circle().stroke(Color.ocean,lineWidth:2))
                }
            }.accessibilityLabel("Connection and settings")
        }.buttonStyle(.plain)
    }
    private var restoreButton: some View {
        Button { Task { await pilot.restore() } } label: {
            Label(pilot.restoring ? "Restoring…" : "Restore GPS",systemImage:"location.fill")
                .font(.headline).foregroundStyle(.white).padding(.horizontal,24).frame(height:50)
                .glassEffect(.regular.tint(.red.opacity(0.75)).interactive())
        }.disabled(pilot.restoring || pilot.busy)
    }
    private var controls: some View {
        VStack(alignment:.leading,spacing:14) {
            HStack(spacing:8) {
                Circle().fill(pilot.active != nil ? Color.lagoon : .orange).frame(width:7,height:7)
                Text(pilot.active != nil ? "LIVE" : pilot.pendingRestore ? "CHECK GPS" : "ALOCO  02")
                    .tracking(1.5).font(.caption2.bold())
                Spacer()
                if pilot.busy && pilot.active == nil { ProgressView().controlSize(.small) }
                if pilot.active == nil, let p = pilot.selected, pilot.start == nil {
                    Button { pilot.start = p; pilot.selected = nil } label: {
                        Label("Route",systemImage:"point.topleft.down.to.point.bottomright.curvepath")
                    }.font(.subheadline.weight(.medium))
                }
                if pilot.start != nil && pilot.active == nil { Button("Cancel"){ pilot.cancelRoute() } }
                Button { withAnimation(motion) { pilot.locate() } } label: {
                    Image(systemName:pilot.canLocate ? "location.fill" : "location.slash")
                        .frame(width:40,height:40)
                }.accessibilityLabel(pilot.canLocate ? "Center on my location" : "Enable location in Settings")
                Button { satellite.toggle() } label: {
                    Image(systemName:satellite ? "map" : "globe.americas.fill").frame(width:36,height:32)
                }.accessibilityLabel("Switch map style")
            }
            if let p = pilot.selected ?? pilot.active {
                HStack {
                    VStack(alignment:.leading,spacing:4) {
                        Text(p.name).font(.title3.bold()).lineLimit(1)
                        Text(p.label).font(.system(.caption,design:.monospaced)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button { pilot.toggle(p) } label: {
                        Image(systemName:pilot.favorite(p) ? "star.fill" : "star")
                            .contentTransition(.symbolEffect(.replace)).frame(width:44,height:44)
                    }.accessibilityLabel(pilot.favorite(p) ? "Remove favorite" : "Save favorite")
                }
            } else {
                Text(pilot.start == nil ? (pilot.canLocate ? "Tap the map to drop a pin" : "Tap the arrow to enable location") : "Choose your destination")
                    .font(.headline)
            }
            if let route = pilot.track {
                ProgressView(value:pilot.traveled,total:max(1,route.distance))
                HStack {
                    Text(String(format:"%.1f mi",route.distance/1609.344))
                    Slider(value:$pilot.speed,in:5...70,step:5).accessibilityLabel("Route speed")
                    Text("\(Int(pilot.speed)) mph").monospacedDigit()
                }.font(.caption.bold())
            }
            if pilot.selected != nil || !pilot.paired {
                Button(action:primary) {
                    Text(actionTitle).font(.headline).frame(maxWidth:.infinity,minHeight:48)
                }.buttonStyle(.glassProminent).foregroundStyle(Color.ocean)
                .disabled(pilot.busy || pilot.preparing || pilot.restoring)
            }
        }
        .padding(18)
        .glassEffect(.regular.tint(Color.ocean.opacity(0.82)),in:.rect(cornerRadius:32))
    }
    private var actionTitle: String {
        if !pilot.paired { return "Connect iPhone" }
        if pilot.preparing { return "Finding roads…" }
        if pilot.track != nil { return pilot.active == nil ? "Start drive" : pilot.paused ? "Resume drive" : "Pause drive" }
        if pilot.start != nil { return "Preview route" }
        return pilot.active == nil ? "Set location" : "Move here"
    }
    private func primary() {
        guard pilot.paired else { setup = true; return }
        guard let target = pilot.selected else { return }
        if pilot.track != nil, pilot.active != nil { pilot.paused.toggle(); return }
        if pilot.start != nil, pilot.track == nil { Task { await pilot.plan() }; return }
        Task { await pilot.perform(.set(pilot.start ?? target)) }
    }
}

// Draw only after the developer service accepts a manual move.
private struct Landing: View {
    @State private var expanded = false
    var body: some View {
        ZStack {
            ForEach(0..<3) { i in
                Circle().stroke(Color.lagoon.opacity(0.85),lineWidth:2)
                    .frame(width:42,height:42)
                    .scaleEffect(expanded ? 3.4 : 0.85)
                    .opacity(expanded ? 0 : 1)
                    .animation(.easeOut(duration:1.1).delay(0.55 + Double(i)*0.19),value:expanded)
            }
        }.onAppear { expanded = true }.allowsHitTesting(false).accessibilityHidden(true)
    }
}

private struct Flyover: View {
    @State private var progress: CGFloat = 0
    @State private var visible = true
    var body: some View {
        GeometryReader { frame in
            if visible {
                ZStack {
                    RadialGradient(colors:[Color.ocean.opacity(0.98),Color.ocean.opacity(0.44)],
                                   center:.center,startRadius:10,endRadius:380)
                    ArcFlight(t:progress)
                }
                .transition(.opacity)
                .task {
                    withAnimation(.easeInOut(duration:1.12)) { progress = 1 }
                    try? await Task.sleep(for:.milliseconds(1120))
                    guard !Task.isCancelled else { return }
                    withAnimation(.easeOut(duration:0.34)) { visible = false }
                }
            }
        }
    }
}

private struct ArcFlight: View, Animatable {
    var t: CGFloat
    var animatableData: CGFloat {
        get { t }
        set { t = newValue }
    }
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let at: (CGFloat) -> CGPoint = { f in
                CGPoint(x:w * (0.12 + 0.38*f), y:h * 0.5 - sin(f * .pi) * w * 0.21)
            }
            Path { path in
                path.move(to:at(0))
                for i in 1...50 { path.addLine(to:at(CGFloat(i)/50)) }
            }
            .trim(from:max(0,t-0.68),to:t)
            .stroke(Color.lagoon,style:StrokeStyle(lineWidth:2.5,lineCap:.round,dash:[2,7]))
            .shadow(color:Color.lagoon,radius:5)
            Owl(size:54).rotationEffect(.degrees(Double(18*cos(.pi*t))))
                .scaleEffect(0.78 + 0.52*sin(.pi*t))
                .shadow(color:Color.lagoon.opacity(0.6),radius:16)
                .position(at(t))
        }
    }
}
