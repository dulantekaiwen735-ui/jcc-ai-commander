import SwiftUI
import ReplayKit\nimport UIKit

struct ContentView: View {
    @State private var apiBaseURL = ""
    @State private var sessionToken = ""
    @State private var status = "尚未配置服务器"
    @State private var sessionID = UUID().uuidString
    private let appGroup = "group.com.example.jcccommander"
    private let broadcastExtensionBundleID = "com.example.jcccommander.broadcast"

    var body: some View {
        NavigationStack {
            Form {
                Section("云端视觉服务") {
                    TextField("HTTPS 服务地址，例如 https://your-api.example.com", text: $apiBaseURL)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                    SecureField("会话令牌", text: $sessionToken)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button("保存连接配置") { saveConfiguration() }
                }
                Section("屏幕广播") {
                    Text("先保存服务器地址和会话令牌，再启动系统屏幕广播。回到金铲铲并在系统广播面板中选择 JCC Broadcast。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    BroadcastPicker(extensionBundleID: broadcastExtensionBundleID)
                        .frame(height: 54)
                    Text("广播会话 ID：" + sessionID).font(.system(size: 11, design: .monospaced)).textSelection(.enabled)\n                    Button("复制会话 ID") { UIPasteboard.general.string = sessionID }\n                    Text(status).font(.footnote)
                }
                Section("隐私与限制") {
                    Text("只上传抽样游戏画面帧，不采集麦克风或触摸操作。当前版本每约 1.5 秒上传一帧。请勿在画面中展示密码、支付信息或其他私人内容。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("铲铲 AI 指挥官")
            .onAppear(perform: loadConfiguration)
        }
    }

    private func saveConfiguration() {
        guard apiBaseURL.lowercased().hasPrefix("https://"),
              !sessionToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            status = "请填写 HTTPS 服务地址和会话令牌"
            return
        }
        guard let defaults = UserDefaults(suiteName: appGroup) else {
            status = "App Group 未配置，请检查 Xcode 签名能力"
            return
        }
        defaults.set(apiBaseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/")), forKey: "apiBaseURL")
        defaults.set(sessionToken, forKey: "sessionToken")
        defaults.set(sessionID, forKey: "sessionID")
        status = "配置已保存。会话 ID：" + sessionID.prefix(8)
    }

    private func loadConfiguration() {
        guard let defaults = UserDefaults(suiteName: appGroup) else { return }
        apiBaseURL = defaults.string(forKey: "apiBaseURL") ?? ""
        sessionToken = defaults.string(forKey: "sessionToken") ?? ""
        sessionID = defaults.string(forKey: "sessionID") ?? sessionID
        if !apiBaseURL.isEmpty { status = "已读取本机配置" }
    }
}

struct BroadcastPicker: UIViewRepresentable {
    let extensionBundleID: String

    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        let picker = RPSystemBroadcastPickerView(frame: .zero)
        picker.preferredExtension = extensionBundleID
        picker.showsMicrophoneButton = false
        return picker
    }

    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {
        uiView.preferredExtension = extensionBundleID
    }
}
