import SwiftUI
import UniformTypeIdentifiers

struct Connections: View {
    @ObservedObject var pilot: Pilot
    @Environment(\.dismiss) var dismiss
    @Environment(\.openURL) var open
    @State private var picker = false
    @State private var confirm = false
    @AppStorage("port") private var port = ""
    private let store = URL(string:"https://apps.apple.com/app/clash-mi/id6744321968")!
    private let profile = URL(string:"clashmi://install-config?url=https%3A%2F%2Fraw.githubusercontent.com%2FStikDebug%2FStikDebug%2Fa70698fb4d720c8dfcbe98b444e28ebfb8fe2b36%2Floopback.yaml&name=ALoco.yaml")!
    var locked: Bool { pilot.active != nil || pilot.busy || pilot.pendingRestore }
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Owl(size:58)
                        VStack(alignment:.leading,spacing:5) {
                            Text(pilot.status).font(.headline)
                            Text("iOS \(UIDevice.current.systemVersion) · \(pilot.network)").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    if let error = pilot.failure {
                        Text(error).font(.callout).foregroundStyle(.orange).textSelection(.enabled)
                        Button("Open iPhone settings",systemImage:"gear") {
                            if let url = URL(string:UIApplication.openSettingsURLString) { open(url) }
                        }
                    }
                    if pilot.pendingRestore {
                        Button("Restore GPS",role:.destructive) { Task { await pilot.restore() } }
                            .disabled(pilot.busy || pilot.restoring)
                    }
                }
                Section {
                    if !pilot.paired {
                        Button("Check Mac transfer",systemImage:"cable.connector") {
                            Task {
                                pilot.failure = nil
                                await pilot.receive()
                                if !pilot.paired && pilot.failure == nil { pilot.failure = "No file yet. Run Pair.command on the Mac." }
                            }
                        }.disabled(pilot.busy)
                        Button("Import from Files",systemImage:"doc.badge.plus") { picker = true }
                        Text("Or run Pair.command on your Mac with this iPhone plugged in, then reopen ALoco.").font(.footnote)
                    } else {
                        Label("Pairing saved on this iPhone",systemImage:"checkmark.circle.fill").foregroundStyle(Color.lagoon)
                    }
                    Button("Connect VPN",systemImage:"power") {
                        open(URL(string:"clashmi://connect")!) { ok in
                            if !ok { pilot.failure = "Install Clash Mi and add the profile below first." }
                        }
                    }
                    Button("Test connection",systemImage:"waveform.path.ecg") {
                        pilot.failure = nil
                        Task { await pilot.perform(.check) }
                    }.disabled(!pilot.paired || locked || !valid)
                } header: { Text("Connection") } footer: {
                    Text("After connecting, return to ALoco. Your pin stays selected.")
                }
                if pilot.paired && (pilot.failure != nil || !pilot.setupCode.isEmpty) {
                    Section {
                        if pilot.setupCode.isEmpty {
                            Button("Refresh pairing with Mac",systemImage:"arrow.triangle.2.circlepath") {
                                pilot.prepareRefresh()
                            }.disabled(locked)
                        } else {
                            Text("Connect this iPhone by USB and run NightTools/Refresh.command on your Mac. Keep the VPN on. A replacement must pass the connection test before it can be saved.").font(.footnote)
                            Button("Check transfer") { Task { await pilot.receive() } }.disabled(locked)
                        }
                    }
                }
                Section("First time only") {
                    Link("1   Get Clash Mi",destination:store)
                    Button("2   Add ALoco profile") {
                        open(profile) { ok in
                            if !ok { pilot.failure = "Install and open Clash Mi once, then try again." }
                        }
                    }
                    Text("3   Save and select ALoco.yaml in Clash Mi. Turn it on and approve the VPN if you agree. Only one VPN should be active.").font(.subheadline)
                }
                Section {
                    Toggle("Continue in background",isOn:$pilot.background)
                        .onChange(of:pilot.background){ _,_ in pilot.configureGPS() }
                    if !pilot.permissionNote.isEmpty { Text(pilot.permissionNote).foregroundStyle(.orange) }
                } footer: { Text("Uses Location Services during a session. iOS can still suspend ALoco. Verify your location in Maps.") }
                Section {
                    DisclosureGroup("Advanced") {
                        if !pilot.paired { Text("Mac setup code").font(.caption); Text(pilot.setupCode).font(.caption.monospaced()).textSelection(.enabled) }
                        Text(pilot.diagnostics).font(.caption.monospaced()).textSelection(.enabled)
                        TextField("Pairing port · Automatic",text:$port).keyboardType(.numberPad).disabled(locked)
                        if !valid { Text("Use 1–65535 or clear for automatic.").foregroundStyle(.orange) }
                        Button("Use automatic port") { port = "" }.disabled(locked)
                        Button("Replace pairing file"){ picker = true }.disabled(locked)
                        Button("Forget pairing",role:.destructive){ confirm = true }.disabled(locked)
                        Link("Source and troubleshooting",destination:URL(string:"https://github.com/jeremyandbummbr/ALoco/tree/aloco-2")!)
                    }
                }
            }
            .task {
                while !pilot.paired && !Task.isCancelled {
                    if pilot.failure == nil { await pilot.receive() }
                    try? await Task.sleep(for:.seconds(2))
                }
            }
            .navigationTitle("Your iPhone").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
            .confirmationDialog("Remove this iPhone’s saved pairing?",isPresented:$confirm) {
                Button("Forget pairing",role:.destructive){ Task { await pilot.forget() } }
            }
            .fileImporter(isPresented:$picker,allowedContentTypes:[.data]) { result in
                if case .success(let file) = result {
                    pilot.failure = nil
                    Task { await pilot.ingest(file) }
                }
            }
        }
    }
    var valid: Bool { port.isEmpty || (UInt16(port) ?? 0) > 0 }
}
