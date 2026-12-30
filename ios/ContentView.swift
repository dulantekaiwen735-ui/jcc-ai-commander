import SwiftUI
import ReplayKit
import UIKit

struct ContentView: View {
    private let broadcastExtensionBundleID = "com.example.jcccommander.broadcast"

    var body: some View {
        NavigationStack {
            Form {
                Section("开始实时识别") {
                    Text("点击下方按钮启动屏幕广播。首次启动时，系统会打开 JCC 的广播配置页，请填写云端 HTTPS 地址、会话令牌和网页显示的会话 ID。")
                        .font(.footnote)
                    BroadcastPicker(extensionBundleID: broadcastExtensionBundleID)
                        .frame(height: 54)
                }
                Section("操作步骤") {
                    Label("先在网页指挥台部署并启动云端服务", systemImage: "server.rack")
                    Label("在广播配置页填写服务器和会话信息", systemImage: "key.horizontal")
                    Label("回到金铲铲，开始屏幕广播", systemImage: "dot.radiowaves.left.and.right")
                    Label("网页指挥台连接同一会话 ID", systemImage: "desktopcomputer")
                }
                Section("隐私说明") {
                    Text("只抽样上传屏幕画面，不采集麦克风、触摸事件或游戏账号密码，也不会自动点击游戏。请勿在广播画面中展示支付信息或私人内容。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("铲铲 AI 指挥官")
        }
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
