import ReplayKit
import CoreImage
import ImageIO
import Foundation

final class SampleHandler: RPBroadcastSampleHandler {
    private let ciContext = CIContext()
    private let uploadQueue = DispatchQueue(label: "jcc.frame.upload")
    private var lastSentAt = Date.distantPast
    private var isUploading = false
    private let minimumInterval: TimeInterval = 1.5
    private var apiBaseURL = ""
    private var sessionToken = ""
    private var sessionID = ""

    override func broadcastStarted(withSetupInfo setupInfo: [String : NSObject]?) {
        apiBaseURL = setupInfo?["apiBaseURL"] as? String ?? ""
        sessionToken = setupInfo?["sessionToken"] as? String ?? ""
        sessionID = setupInfo?["sessionID"] as? String ?? ""
        guard apiBaseURL.lowercased().hasPrefix("https://"),
              !sessionToken.isEmpty, !sessionID.isEmpty else {
            finishBroadcastWithError(NSError(domain: "JCCCommander", code: 1,
                userInfo: [NSLocalizedDescriptionKey: "请在广播配置页填写有效的 HTTPS 地址、令牌和会话 ID。"]))
            return
        }
    }

    override func broadcastPaused() {}
    override func broadcastResumed() {}
    override func broadcastFinished() {}

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer,
                                      with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video else { return }
        let now = Date()
        guard now.timeIntervalSince(lastSentAt) >= minimumInterval, !isUploading else { return }
        lastSentAt = now
        isUploading = true
        uploadQueue.async { [weak self] in
            guard let self else { return }
            defer { self.isUploading = false }
            self.upload(sampleBuffer)
        }
    }

    private func upload(_ sampleBuffer: CMSampleBuffer) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let image = CIImage(cvPixelBuffer: pixelBuffer)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let jpeg = ciContext.jpegRepresentation(of: image, colorSpace: colorSpace,
            options: [kCGImageDestinationLossyCompressionQuality: 0.62]),
            jpeg.count <= 2_200_000 else { return }

        let boundary = "JCC-\(UUID().uuidString)"
        guard let url = URL(string: apiBaseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/")) + "/v1/frame") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        request.setValue(sessionToken, forHTTPHeaderField: "X-Session-Token")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        func append(_ value: String) { if let data = value.data(using: .utf8) { body.append(data) } }
        append("--\(boundary)\r\nContent-Disposition: form-data; name=\"session_id\"\r\n\r\n\(sessionID)\r\n")
        append("--\(boundary)\r\nContent-Disposition: form-data; name=\"frame\"; filename=\"frame.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n")
        body.append(jpeg)
        append("\r\n--\(boundary)--\r\n")
        request.httpBody = body
        URLSession.shared.dataTask(with: request).resume()
    }
}
