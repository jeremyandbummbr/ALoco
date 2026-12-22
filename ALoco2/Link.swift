import Foundation
import Security
import CoreLocation
#if !targetEnvironment(simulator)
import idevice
#endif

enum Vault {
    static let incoming = URL.documentsDirectory.appendingPathComponent("Incoming.plist")
    static let inbox = URL.documentsDirectory.appendingPathComponent("Setup.alocosealed")
    private static let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "ALoco2",
        kSecAttrAccount as String: "RemotePairing"
    ]
    static func load() -> Data? {
        var q = query
        q[kSecReturnData as String] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &result) == errSecSuccess else { return nil }
        return result as? Data
    }
    static func store(_ data: Data) throws {
        let fields: [String:Any] = [kSecValueData as String:data,
            kSecAttrAccessible as String:kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]
        let update = SecItemUpdate(query as CFDictionary, fields as CFDictionary)
        let result = update == errSecItemNotFound
            ? SecItemAdd(query.merging(fields){_,new in new} as CFDictionary, nil) : update
        guard result == errSecSuccess else { throw LinkError("Keychain", "Could not save the record (\(result)).") }
    }
    static func forget() throws {
        try? FileManager.default.removeItem(at:incoming)
        try? FileManager.default.removeItem(at:inbox)
        let result = SecItemDelete(query as CFDictionary)
        guard result == errSecSuccess || result == errSecItemNotFound else {
            throw LinkError("Keychain","Could not remove the record.")
        }
    }
}

// One owner for all native handles. No suspension between opening a tunnel,
// accessing its services and unwinding an error.
actor LinkEngine {
    private(set) var endpoint = "No connection yet"
    enum Command { case check, set(Place), clear }
    #if targetEnvironment(simulator)
    func accept(_ data: Data) throws { throw LinkError("Simulator","Use a physical iPhone to pair.") }
    func run(_ command: Command) throws { throw LinkError("Simulator","Map preview only. Choose a physical iPhone in Xcode.") }
    func close() {}
    #else
    private var adapter, handshake, server, location: OpaquePointer?
    private func check(_ error: UnsafeMutablePointer<IdeviceFfiError>?, _ stage: String) throws {
        guard let error else { return }
        defer { idevice_error_free(error) }
        let raw = error.pointee.message.map { String(cString:$0) } ?? "Device error \(error.pointee.code)"
        throw LinkError.message(stage,raw)
    }
    private func parse(_ data: Data) throws -> OpaquePointer {
        guard (1...262144).contains(data.count) else { throw LinkError("Pairing","Unexpected record size.") }
        var handle: OpaquePointer?
        try data.withUnsafeBytes { bytes in
            try check(rp_pairing_file_from_bytes(bytes.bindMemory(to:UInt8.self).baseAddress, UInt(data.count), &handle), "Pairing")
        }
        guard let handle else { throw LinkError("Pairing","Choose an RP pairing record for this iPhone.") }
        return handle
    }
    func accept(_ data: Data) throws {
        let parsed = try parse(data)
        rp_pairing_file_free(parsed)
        close()
        if Vault.load() != nil {
            defer { close() }
            try open(replacement:data)
        }
        try Vault.store(data)
    }
    func close() {
        if let location { location_simulation_free(location) }
        // The DVT location client borrows the server. Release it first.
        if let server { remote_server_free(server) }
        if let handshake { rsd_handshake_free(handshake) }
        if let adapter { adapter_free(adapter) }
        location = nil; server = nil; handshake = nil; adapter = nil
    }
    private func open(replacement: Data? = nil) throws {
        guard let data = replacement ?? Vault.load() else { throw LinkError("Pairing","Import a record for this iPhone first.") }
        let pair = try parse(data)
        defer { rp_pairing_file_free(pair) }
        var addr = sockaddr_in()
        addr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        addr.sin_family = sa_family_t(AF_INET)
        let manual = UInt16(UserDefaults.standard.string(forKey:"port") ?? "") ?? 0
        let local = manual == 0 ? flight_local_port() : 0
        if manual == 0 && local == 0 && errno == EACCES {
            endpoint = "Bonjour · access denied"
            throw LinkError("Local Network","Open iPhone settings, turn on Local Network for ALoco 2 and retry. Your pairing stays saved.")
        }
        let port: UInt16 = manual > 0 ? manual : (local > 0 ? local : 49152)
        let source = manual > 0 ? "Manual" : (local > 0 ? "Bonjour" : "Fallback")
        endpoint = "\(source) · 10.7.0.1:\(port)"
        addr.sin_port = port.bigEndian
        inet_pton(AF_INET, "10.7.0.1", &addr.sin_addr)
        let error = withUnsafePointer(to:&addr) { address in
            address.withMemoryRebound(to:sockaddr.self,capacity:1) {
                tunnel_create_rppairing($0, socklen_t(MemoryLayout<sockaddr_in>.size), "ALoco2", pair, nil, nil, &adapter, &handshake)
            }
        }
        if let error, let message = error.pointee.message,
           String(cString:message).lowercased().contains("reset by peer") {
            idevice_error_free(error)
            throw LinkError("Local tunnel","iOS closed the connection (54). Confirm ALoco.yaml is connected. If it is, use Refresh pairing with Mac below. " + endpoint)
        }
        try check(error,"Local tunnel")
        guard adapter != nil, handshake != nil else { throw LinkError("Tunnel","Incomplete handshake.") }
        try check(remote_server_connect_rsd(adapter,handshake,&server),"Developer services")
        guard let server else { throw LinkError("Developer services","Open this phone in Xcode and wait for preparation.") }
        try check(location_simulation_new(server,&location),"Location service")
        guard location != nil else { throw LinkError("Location service","No session returned.") }
    }
    func run(_ command: Command) throws {
        do {
            if case .check = command { close() }
            if location == nil { try open() }
            guard let location else { throw LinkError("Session","Reconnect and retry.") }
            switch command {
            case .check: close()
            case .set(let point):
                guard CLLocationCoordinate2DIsValid(point.coordinate) else { throw LinkError("Pin","Invalid coordinates.") }
                try check(location_simulation_set(location,point.lat,point.lon),"Set location")
            case .clear:
                try check(location_simulation_clear(location),"Restore GPS")
                usleep(300_000)
                close()
            }
        } catch {
            close()
            throw error
        }
    }
    #endif
}
