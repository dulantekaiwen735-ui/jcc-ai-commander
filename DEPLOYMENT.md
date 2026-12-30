# 铲铲 AI 指挥官：实时识别链路部署

当前仓库已经包含：
- 网页端实时识别面板（WebSocket 客户端）
- FastAPI 视觉网关（接收 ReplayKit 上传的 JPEG）
- OpenAI Responses API 图片识别调用
- ReplayKit Broadcast Upload Extension 源码
- SwiftUI iOS 配置 App 源码
- XcodeGen 项目描述与 GitHub Actions 无签名编译工作流

这仍是开发脚手架，不能直接安装到 iPhone。必须先部署云端，再完成 iOS 签名和真机测试。

## A. 部署视觉网关（Render 测试环境）

1. 登录 Render，选择 New → Blueprint。
2. 连接 GitHub 仓库 dulantekaiwen735-ui/jcc-ai-commander，选择 main 分支。
3. Render 读取仓库根目录 render.yaml，创建 jcc-vision-gateway。
4. 在服务 Environment 中填写：
   - OPENAI_API_KEY：你的 OpenAI API key（只放 Render Secret，不要放 GitHub）。
   - JCC_SESSION_TOKEN：自行生成的高强度随机字符串，至少 32 字符。
5. 等待服务部署完成，复制 HTTPS 服务地址。
6. 打开 https://你的服务地址/health，确认返回 ok=true 且 token_configured=true。

注意：Render free 服务会在空闲后休眠，冷启动会影响实时广播体验；这只是链路测试配置。正式使用需要常驻实例，可能产生托管费用。OpenAI API 按实际调用另行计费，ChatGPT 订阅不包含 API 额度。

## B. 配置网页指挥台

1. 打开 GitHub Pages 网站，进入“实时识别”。
2. API 地址填写 Render HTTPS 地址。
3. 会话 ID 填 iOS 辅助 App 显示的完整会话 ID。
4. 会话令牌填写与 Render 的 JCC_SESSION_TOKEN 完全相同的值。
5. 点击“连接实时识别”，等待 WebSocket 显示已连接。

## C. iOS 工程构建

仓库根目录的 project.yml 使用 XcodeGen 生成 Xcode 工程。GitHub Actions 会尝试在 macOS runner 上进行无签名构建。无签名构建成功不代表可以安装到 iPhone。

安装真机版本还需要：
- macOS + Xcode（可以由你本人或可信任的构建服务提供）。
- Apple Developer Program 团队签名。
- 在 Apple Developer 后台注册 App ID、Broadcast Extension App ID 和 App Group。
- 把两个 entitlements 文件及 Swift 源码中的 group.com.example.jcccommander 替换为真实 App Group。
- 把两个 bundle identifier 改成你团队名下的唯一 ID。
- 用同一个开发团队签名主 App 和 Broadcast Extension。

App Groups 是主 App 与广播扩展共享服务地址、会话 ID 和令牌的方式。没有正确的签名能力和配置，广播扩展无法正常工作。

## D. 当前链路边界

- iOS 扩展约每 1.5 秒采样一帧，JPEG 上传。
- 服务端做简单画面变化检测，减少重复视觉调用；明显画面变化或心跳超时才请求视觉模型。
- 目前只做屏幕视觉识别和结果推送，不读取麦克风、触摸事件，不会自动点击或控制游戏。
- 识别可能出错，置信度和 uncertain_fields 必须由网页显示；关键购买/刷新/升级仍由玩家确认。
- 生产环境还需要更强的用户登录、每设备令牌、限流、异常监控、成本上限和数据保留策略。
