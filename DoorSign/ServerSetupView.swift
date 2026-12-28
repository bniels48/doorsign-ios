import SwiftUI

struct ServerSetupView: View {
    @Binding var server: String
    @State private var draft = "doorsign.local"
    @State private var error = ""

    var body: some View {
        ZStack {
            Color("LaunchBackground").ignoresSafeArea()
            VStack(alignment: .leading, spacing: 18) {
                Text("Door Sign").font(.system(size: 40, weight: .bold))
                Text("Enter your sign's name or IP address on your home network.")
                    .foregroundStyle(.secondary)
                TextField("doorsign.local", text: $draft)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 6).stroke(Color.gray.opacity(0.5)))
                    .submitLabel(.go)
                    .onSubmit(save)
                if !error.isEmpty { Text(error).foregroundStyle(.red).font(.footnote) }
                Button(action: save) {
                    Text("Connect").bold().frame(maxWidth: .infinity).padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color("AccentColor"))
                Text("Away from home, connect to your home network's VPN first.")
                    .font(.footnote).foregroundStyle(.secondary)
                Spacer()
            }
            .padding(24)
            .padding(.top, 40)
        }
    }

    private func save() {
        guard ServerStore.url(from: draft) != nil else { error = "That is not a valid address."; return }
        server = draft.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
