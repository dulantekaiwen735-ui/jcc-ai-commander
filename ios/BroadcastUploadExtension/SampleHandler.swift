import ReplayKit
import CoreImage
import ImageIO\nimport Foundation
import Foundation

final class SampleHandler: RPBroadcastSampleHandler {
    private let ciContext = CIContext()
    private let uploadQueue = DispatchQueue(label: "jcc.frame.upload")
    private let stateLock = NSLock()
    private var lastSentAt = Date.distantPast
    private var isUploading = false
    private let minimumInterval: TimeInterval = 1.5
    private let appGroup = "group.com.example.jcccommander"

    private var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroup)
    }

    override func broadcastStarted(withSetupInfo setupInfo: [String : NSObject]?) {
        guard let defaults = sharedDefaults,
              let endpoint = defaults.string(forKey: "apiBaseURL"),
              URL(string: endpoint) != nil,
              defaults.string(forKey: "sessionToken") != nil,
              defaults.string(forKey: "sessionID") != nil else {
            finishBroadcastWithError(NSError(domain: "JCCCommander", code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Open the companion app and configure the server first."]))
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
        stateLock.lock()
        let allowed = now.timeIntervalSince(lastSentAt) >= minimumInterval && !isUploading
        if allowed {
            lastSentAt = now
            isUploading = true
        }
        stateLock.unlock()
        guard allowed else { return }

        uploadQueue.async { [weak self] in
            guard let self else { return }
            defer {
                self.stateLock.lock()
                self.isUploading = false
                self.stateLock.unlock()
            }
            self.upload(sampleBuffer)
        }
    }

    private func upload(_ sampleBuffer: CMSampleBuffer) {
        guard let defaults = sharedDefaults,
              let base = defaults.string(forKey: "apiBaseURL"),
              let token = defaults.string(forKey: "sessionToken"),
              let sessionID = defaults.string(forKey: "sessionID"),
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let image = CIImage(cvPixelBuffer: pixelBuffer)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let jpeg = ciContext.jpegRepresentation(of: image, colorSpace: colorSpace,
            options: [kCGImageDestinationLossyCompressionQuality: 0.62]) else { return }
        guard jpeg.count <= 2_200_000 else { return }

        let boundary = "JCC-\(UUID().uuidString)"
        guard let url = URL(string: base.trimmingCharacters(in: CharacterSet(charactersIn: "/")) + "/v1/frame") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        request.setValue(token, forHTTPHeaderField: "X-Session-Token")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        func append(_ value: String) {
            if let bytes = value.data(using: .utf8) { body.append(bytes) }
        }
        append("--\(boundary)\r\nContent-Disposition: form-data; name=\"session_id\"\r\n\r\n\(sessionID)\r\n")
        append("--\(boundary)\r\nContent-Disposition: form-data; name=\"frame\"; filename=\"frame.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n")
        body.append(jpeg)
        append("\r\n--\(boundary)--\r\n")
        request.httpBody = body
        URLSession.shared.dataTask(with: request).resume()
    }
}
