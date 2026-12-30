import UIKit
import ReplayKit

final class BroadcastSetupViewController: UIViewController {
    private let apiField = UITextField()
    private let tokenField = UITextField()
    private let sessionField = UITextField()
    private let errorLabel = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        title = "铲铲 AI 指挥官配置"
        configureFields()
        let stack = UIStackView(arrangedSubviews: [
            heading("连接云端视觉服务"),
            apiField, tokenField, sessionField, errorLabel,
            actionButton("保存并开始广播", action: #selector(startBroadcast)),
            actionButton("取消", action: #selector(cancelSetup))
        ])
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 22),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -22),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }

    private func configureFields() {
        apiField.placeholder = "HTTPS 云端地址，例如 https://your-api.onrender.com"
        apiField.keyboardType = .URL
        apiField.autocapitalizationType = .none
        apiField.autocorrectionType = .no
        tokenField.placeholder = "会话令牌"
        tokenField.isSecureTextEntry = true
        tokenField.autocapitalizationType = .none
        sessionField.placeholder = "网页指挥台中的完整会话 ID"
        sessionField.autocapitalizationType = .none
        [apiField, tokenField, sessionField].forEach {
            $0.borderStyle = .roundedRect
            $0.heightAnchor.constraint(equalToConstant: 46).isActive = true
        }
        errorLabel.textColor = .systemRed
        errorLabel.numberOfLines = 0
        errorLabel.font = .systemFont(ofSize: 13)
    }

    private func heading(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .boldSystemFont(ofSize: 21)
        return label
    }

    private func actionButton(_ title: String, action: Selector) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = .boldSystemFont(ofSize: 17)
        button.heightAnchor.constraint(equalToConstant: 44).isActive = true
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }

    @objc private func startBroadcast() {
        let api = apiField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let token = tokenField.text ?? ""
        let session = sessionField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard api.lowercased().hasPrefix("https://"), URL(string: api) != nil,
              !token.isEmpty, !session.isEmpty else {
            errorLabel.text = "请填写有效的 HTTPS 地址、会话令牌和会话 ID。"
            return
        }
        let info: [String: NSCoding & NSObjectProtocol] = [
            "apiBaseURL": api as NSString,
            "sessionToken": token as NSString,
            "sessionID": session as NSString
        ]
        let broadcastURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("JCC-\(UUID().uuidString)")
        extensionContext?.completeRequest(withBroadcast: broadcastURL,
                                          setupInfo: info)
    }

    @objc private func cancelSetup() {
        extensionContext?.cancelRequest(withError: NSError(domain: "JCCCommander", code: 2))
    }
}
