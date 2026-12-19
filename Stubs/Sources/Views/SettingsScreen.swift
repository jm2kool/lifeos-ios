import SwiftUI
import UniformTypeIdentifiers

struct SettingsScreen: View {
    @Environment(Vault.self) private var vault
    @Environment(\.dismiss) private var dismiss

    private enum Importing { case p12, cer, intermediate }
    @State private var importing: Importing?
    @State private var showImporter = false
    @State private var pendingP12: Data?
    @State private var password = ""
    @State private var askPassword = false
    @State private var email = ""
    @State private var requestURL: URL?
    @State private var message: String?
    @State private var confirmRemove = false

    var body: some View {
        NavigationStack {
            List {
                Section { status }

                Section {
                    Button { open(.p12) } label: { Label("Import .p12 file", systemImage: "doc.badge.plus") }
                } header: {
                    Text("Got a .p12?")
                } footer: {
                    Text("It must be a Pass Type ID certificate (its name starts with “Pass Type ID: pass.”). An app-signing certificate from a signing service won't work for passes.")
                }

                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        step(1, "Make a request file here and save it to Files.")
                        step(2, "On developer.apple.com: Identifiers → + → Pass Type IDs, make one like pass.com.yourname.stubs.")
                        step(3, "Certificates → + → Pass Type ID Certificate, pick that ID and upload Stubs.certSigningRequest.")
                        step(4, "Download pass.cer and import it below.")
                    }
                    .padding(.vertical, 4)
                    TextField("Your Apple Account email (optional)", text: $email)
                        .textContentType(.emailAddress).keyboardType(.emailAddress).textInputAutocapitalization(.never)
                    Button { makeRequest() } label: { Label("Make request file", systemImage: "doc.text") }
                    Button { open(.cer) } label: { Label("Import pass.cer", systemImage: "checkmark.seal") }
                        .disabled(!vault.hasPendingRequest && !vault.isReady)
                } header: {
                    Text("Using your own developer account")
                } footer: {
                    Text("The private key is made on this iPhone and never leaves it. No Mac needed.")
                }

                Section {
                    Button { open(.intermediate) } label: { Label("Import Apple intermediate (.cer)", systemImage: "link") }
                    if vault.isReady || vault.hasPendingRequest {
                        Button(role: .destructive) { confirmRemove = true } label: { Label("Remove signing", systemImage: "trash") }
                    }
                } header: {
                    Text("Advanced")
                } footer: {
                    Text("Stubs includes Apple's WWDR intermediates. Only import one if Stubs says it can't find it.")
                }
            }
            .navigationTitle("Signing")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() }.bold() } }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: allowedTypes) { result in
                handle(result)
            }
            .alert("Password for the .p12", isPresented: $askPassword) {
                SecureField("Password", text: $password)
                Button("Cancel", role: .cancel) { pendingP12 = nil; password = "" }
                Button("Import") { installP12() }
            }
            .alert("Signing", isPresented: .constant(message != nil)) {
                Button("OK") { message = nil }
            } message: { Text(message ?? "") }
            .confirmationDialog("Remove the signing certificate from Stubs?", isPresented: $confirmRemove, titleVisibility: .visible) {
                Button("Remove", role: .destructive) { vault.remove() }
            } message: {
                Text("Passes already in Wallet stay there. If you made a request here, its key is deleted too and that certificate can't be used again.")
            }
            .sheet(item: $requestURL) { url in ShareSheet(items: [url]) }
        }
    }

    @ViewBuilder private var status: some View {
        if let s = vault.signer {
            VStack(alignment: .leading, spacing: 6) {
                Label("Ready to sign passes", systemImage: "checkmark.seal.fill").foregroundStyle(.green).font(.headline)
                row("Pass Type ID", s.certificate.passTypeIdentifier ?? "?")
                row("Team", s.certificate.teamIdentifier ?? "?")
                if let end = s.certificate.notAfter { row("Expires", end.formatted(date: .abbreviated, time: .omitted)) }
                row("Intermediate", s.intermediate.commonName)
            }
            .padding(.vertical, 4)
        } else if let problem = vault.problem {
            Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
        } else if vault.hasPendingRequest {
            Label("Request made. Upload it to Apple, then import pass.cer.", systemImage: "hourglass").foregroundStyle(.yellow)
        } else {
            Label("Not set up. Wallet only accepts passes signed with a Pass Type ID certificate from a paid Apple Developer account.", systemImage: "signature")
                .foregroundStyle(.secondary)
        }
    }

    private func row(_ k: String, _ v: String) -> some View {
        HStack { Text(k).foregroundStyle(.secondary); Spacer(); Text(v).multilineTextAlignment(.trailing) }.font(.subheadline)
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(n)").font(.caption.bold()).frame(width: 20, height: 20).background(Color.accentColor.opacity(0.8), in: Circle())
            Text(text).font(.subheadline)
        }
    }

    private var allowedTypes: [UTType] {
        switch importing {
        case .p12: return [.pkcs12, .data]
        default: return [.x509Certificate, UTType(filenameExtension: "cer") ?? .data, .data]
        }
    }

    private func open(_ kind: Importing) {
        importing = kind
        showImporter = true
    }

    private func handle(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else { return }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { message = "Couldn't read that file."; return }
        do {
            switch importing {
            case .p12:
                pendingP12 = data
                password = ""
                // Let the file picker finish closing before the alert appears.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { askPassword = true }
            case .cer:
                try vault.installCertificate(data)
                message = "All set. You can add passes to Wallet now."
            case .intermediate:
                try vault.addIntermediate(data)
                message = vault.isReady ? "Intermediate added. Signing works now." : "Intermediate added."
            case nil:
                break
            }
        } catch {
            message = error.localizedDescription
        }
    }

    private func installP12() {
        guard let data = pendingP12 else { return }
        do {
            try vault.install(p12: data, password: password)
            message = "All set. You can add passes to Wallet now."
        } catch {
            message = error.localizedDescription
        }
        pendingP12 = nil
        password = ""
    }

    private func makeRequest() {
        do { requestURL = try vault.makeRequest(email: email.trimmingCharacters(in: .whitespaces)) }
        catch { message = error.localizedDescription }
    }
}
