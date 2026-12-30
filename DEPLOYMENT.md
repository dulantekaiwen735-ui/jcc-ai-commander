# 铲铲 AI 指挥官：实时识别链路部署

仓库包含网页指挥台、FastAPI 视觉网关、ReplayKit Broadcast Upload Extension 和 ReplayKit Broadcast Setup UI Extension。

## A. 部署视觉网关（测试环境）

1. 登录 Render，选择 New → Blueprint。
2. 连接 GitHub 仓库 dulantekaiwen735-ui/jcc-ai-commander，选择 main 分支。
3. Render 读取根目录 render.yaml。
4. 在服务 Environment 中填写 OPENAI_API_KEY 和 JCC_SESSION_TOKEN。
5. 部署完成后打开 /health，确认 ok=true 且 token_configured=true。

Render 免费服务会在空闲后休眠；这是链路测试环境。OpenAI API 按实际调用另行计费，ChatGPT 订阅不包含 API 额度。不要把 API Key 放进 iOS App、网页或 GitHub。

## B. 网页指挥台

打开 https://dulantekaiwen735-ui.github.io/jcc-ai-commander/，进入“实时识别”：
- API 地址：Render HTTPS 服务地址
- 会话 ID：稍后在 iOS 广播配置页填写的同一个 ID
- 会话令牌：与 Render 的 JCC_SESSION_TOKEN 完全一致
点击“连接实时识别”。

## C. iOS 工程与个人签名

项目使用 XcodeGen。GitHub Actions 在 macOS runner 上生成 Xcode 工程、尝试无签名构建，并在成功后上传完整 App bundle 压缩包（包含两个 ReplayKit 扩展）。

当前版本采用 ReplayKit Broadcast Setup UI，在系统开始广播时收集 HTTPS 地址、会话令牌和会话 ID，并通过 ReplayKit setupInfo 交给上传扩展。这样不再要求 App Groups entitlement，适合进一步适配个人证书签名工具。

签名注意事项：
- 主 App、Broadcast Upload Extension、Broadcast Setup UI Extension 必须一起打包。
- 两个扩展都必须保留在主 App 的 PlugIns 目录中，并与主 App 使用一致的签名身份/匹配的配置。
- 把 project.yml 中的 com.example.jcccommander、com.example.jcccommander.broadcast、com.example.jcccommander.setup 替换成你自己的唯一 Bundle ID；同时把 ios/ContentView.swift 中 preferredExtension 改成新的 Broadcast Upload Extension Bundle ID。
- 不需要 App Groups。不要把之前的示例 App Group entitlement 加回去。
- 无签名编译成功不等于已经签名、可安装或真机可运行。必须实际安装并测试 ReplayKit 广播。

## D. 当前链路边界

- iOS 扩展约每 1.5 秒抽样一帧，转成 JPEG 上传。
- 服务端进行简单画面变化检测，尽量减少重复视觉调用。
- 只处理屏幕视觉，不读取麦克风、触摸事件，不会自动点击或控制游戏。
- 识别结果可能出错；购买、刷新、升级和站位等操作由玩家确认。
- 正式使用前还需增加设备级身份、限流、异常监控、成本上限和数据保留策略。
