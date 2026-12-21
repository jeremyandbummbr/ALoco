import CryptoKit
import Foundation

guard CommandLine.arguments.count == 4, let encoded = Data(base64Encoded:CommandLine.arguments[1]) else {
    fatalError("Expected the ALoco public setup code, input path and output path.")
}
let receiver = try Curve25519.KeyAgreement.PublicKey(rawRepresentation:encoded)
let sender = Curve25519.KeyAgreement.PrivateKey()
let shared = try sender.sharedSecretFromKeyAgreement(with:receiver)
let secret = shared.hkdfDerivedSymmetricKey(using:SHA256.self,salt:Data(),
    sharedInfo:Data("ALoco 2 / local setup / v1".utf8),outputByteCount:32)
let data = try Data(contentsOf:URL(fileURLWithPath:CommandLine.arguments[2]))
let box = try AES.GCM.seal(data,using:secret)
try (sender.publicKey.rawRepresentation + box.combined!).write(to:URL(fileURLWithPath:CommandLine.arguments[3]),options:.atomic)
