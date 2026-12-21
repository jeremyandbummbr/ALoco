import Foundation
import CryptoKit

// A one-use device key lets Finder-free Mac setup work without putting
// usable pairing credentials into a project or the app bundle.
enum Transfer {
    static let info = Data("ALoco 2 / local setup / v1".utf8)
    private static let folder = URL.applicationSupportDirectory.appendingPathComponent("Setup")
    private static let file = folder.appendingPathComponent("receiver")
    static func key() throws -> Curve25519.KeyAgreement.PrivateKey {
        if FileManager.default.fileExists(atPath:file.path) {
            return try .init(rawRepresentation:Data(contentsOf:file))
        }
        var path = folder
        try FileManager.default.createDirectory(at:path,withIntermediateDirectories:true)
        var flags = URLResourceValues()
        flags.isExcludedFromBackup = true
        try path.setResourceValues(flags)
        let receiver = Curve25519.KeyAgreement.PrivateKey()
        try receiver.rawRepresentation.write(to:file,options:[.atomic,.completeFileProtection])
        return receiver
    }
    static func receive(_ url: URL) throws -> Data {
        let sealed = try Data(contentsOf:url)
        guard sealed.count > 60, sealed.count < 263000 else { throw LinkError("Setup","Invalid transfer.") }
        let sender = try Curve25519.KeyAgreement.PublicKey(rawRepresentation:sealed.prefix(32))
        let shared = try key().sharedSecretFromKeyAgreement(with:sender)
        let secret = shared.hkdfDerivedSymmetricKey(using:SHA256.self,salt:Data(),sharedInfo:info,outputByteCount:32)
        return try AES.GCM.open(.init(combined:Data(sealed.dropFirst(32))),using:secret)
    }
    static let publicFile = URL.documentsDirectory.appendingPathComponent("ALocoSetup.txt")
    static func publish() throws -> String {
        let code = try key().publicKey.rawRepresentation.base64EncodedString()
        try code.write(to:publicFile,atomically:true,encoding:.utf8)
        return code
    }
    static func discard() {
        try? FileManager.default.removeItem(at:file)
        try? FileManager.default.removeItem(at:publicFile)
    }
}
