// Run on the macOS build machine: checks the hand-written CMS signature, CSR and ZIP against OpenSSL.
import Foundation

func load(_ path: String) -> Data { FileManager.default.contents(atPath: path)! }
func check(_ ok: Bool, _ what: String) { if !ok { print("FAIL: \(what)"); exit(1) } else { print("ok: \(what)") } }

let dir = CommandLine.arguments[1]
let key = CSR.key(from: load("\(dir)/leaf.key.der"))!
let signer = try PassSigner.make(certificate: load("\(dir)/leaf.der"), key: key, extraIntermediates: [load("\(dir)/int.der")])
check(signer.certificate.passTypeIdentifier == "pass.com.test.stubs", "pass type id read from certificate")
check(signer.certificate.teamIdentifier == "ABCDE12345", "team id read from certificate")
check(signer.intermediate.commonName.hasPrefix("Apple Worldwide"), "intermediate matched by issuer")

let manifest = try JSONSerialization.data(withJSONObject: ["pass.json": "abc", "icon.png": "def"], options: [.sortedKeys])
try manifest.write(to: URL(fileURLWithPath: "\(dir)/manifest.json"))
try signer.sign(manifest).write(to: URL(fileURLWithPath: "\(dir)/signature"))

var archive = ZipWriter()
archive.add("manifest.json", manifest)
archive.add("pass.json", Data("{\"hello\": \"wallet\"}".utf8))
try archive.finish().write(to: URL(fileURLWithPath: "\(dir)/test.zip"))

let csrKey = try CSR.makeKey()
try CSR.request(for: csrKey, commonName: "Stubs Pass Signing", email: "test@example.com")
    .write(toFile: "\(dir)/request.pem", atomically: true, encoding: .utf8)

do {
    _ = try PassSigner.make(certificate: load("\(dir)/app.der"), key: key)
    check(false, "app certificate rejected")
} catch SigningError.notPassCertificate {
    check(true, "app certificate rejected")
}
print("swift side done")
