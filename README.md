# 射界 SEKTRA · iOS 客户端封装工程

基于 iOS 原生 **Swift + WKWebView** 封装《射界 SEKTRA》官方网页版（`https://cs2web.playfan.online/`），支持通过 **GitHub Actions 免费 macOS 云端构建**直接导出未签名 `.ipa` 安装包（无需本地 Mac）。

## 已针对《射界》做的原生优化

- **原生横屏全屏**：锁定横屏且铺满异形屏安全区（`viewport-fit=cover`），无 Safari 地址栏与工具栏干扰。
- **FPS 边缘防误触**：开启 `preferredScreenEdgesDeferringSystemGestures = .all` 与状态栏隐藏，并禁用左右滑返回与长按预览，避免搓屏瞄准时误滑出桌面或控制中心。
- **启用 Service Worker 缓存（~520MB 素材）**：配置 `WKAppBoundDomains`（涵盖 `cs2web.playfan.online`、`playfan.online`、`live.playfan.online`、`files.playfan.online`、`assets.playfan.cloud`）与 `limitsNavigationsToAppBoundDomains = true`，让 iOS `WKWebView` 正常启用 Service Worker 和持久登录态。
- **局内语音权限**：内置 `NSMicrophoneUsageDescription` 并通过 `WKUIDelegate` 自动授权同源麦克风请求，支持局内开麦与麦克风测试。
- **防息屏与外链隔离**：游戏运行时自动保持屏幕常亮（适配蓝牙手柄）；外部链接（夸克网盘、QQ 群、Steam 等）自动用系统内置 `SFSafariViewController` 打开，不打断游戏页。
- **iOS 内存重载恢复**：监听 `webViewWebContentProcessDidTerminate`，WebKit 进程偶发内存回收时自动恢复或提示清理缓存。
- **零遮挡隐藏工具菜单**：任意位置 **三指静止长按 2 秒**（不阻塞三指/四指搓屏操作）可呼出菜单，支持刷新、回大厅、打开 PlayFan 商店页、清理素材缓存（保留登录）或重置全部数据。
- **官方高清图标**：内置官方 `1024×1024` 无透明通道 RGB 图标与深色启动页（`#0B0D10`），启动无白屏闪烁。

---

## 系统要求

- iOS / iPadOS **16.4 及以上**（与官方网页版最低要求一致）

---

## 在 Windows 上通过 GitHub 云端打包 `.ipa`（免费、无需 Mac）

### 方式一：直接网页上传（无需安装 Git）

1. 登录 [GitHub](https://github.com)，右上角点 **+** → **New repository**，新建一个仓库（例如 `sektra-ios`，公开或私有均可）。
2. 进入新建好的空仓库，点击页面上的 **uploading an existing file**。
3. 把本目录里的所有文件和文件夹（特别注意包含 `.github` 文件夹）拖进网页，点 **Commit changes** 提交到 `main` 分支。
   > 如果网页拖拽看不到隐藏文件夹 `.github`，可改用下方的 **方式二（Git / GitHub Desktop）**，或在网页上手动新建文件 `.github/workflows/build-ipa.yml` 把内容粘贴进去。
4. 点击仓库顶部的 **Actions** 标签页，等待 **Build Sektra iOS IPA** 运行完成（约 1～2 分钟变绿）。
5. 点进该次构建记录，拉到底部 **Artifacts** 区域，点击 **`Sektra-iOS-unsigned-ipa`** 下载压缩包，解压即可得到 **`Sektra-iOS-unsigned.ipa`**。

> 也可以在 **Actions → Build Sektra iOS IPA → Run workflow** 手动触发，并直接自定义桌面名称、Bundle ID 和版本号。

### 方式二：Git 命令行 / GitHub Desktop 推送

```bash
git init -b main
git add .
git commit -m "Initial Sektra iOS WKWebView project"
git remote add origin https://github.com/<你的用户名>/sektra-ios.git
git push -u origin main
```

推送后同样在 GitHub 仓库的 **Actions** 页面下载构建好的 `Sektra-iOS-unsigned.ipa`。

---

## 如何安装 `.ipa` 到 iPhone / iPad

云端编译产出的是**未签名 `.ipa`**，按你的设备情况任选一种常见方式安装：

- **巨魔（TrollStore）**：直接把 `Sektra-iOS-unsigned.ipa` 分享到巨魔安装（永久有效、免续签）。
- **电脑自签（Sideloadly / AltStore / 爱思助手）**：用数据线连电脑，选择 `Sektra-iOS-unsigned.ipa` 填入 Apple ID 签名安装（免费 Apple ID 需每 7 天续签一次）。
- **企业证书 / 个人开发者证书（轻松签 / 全能签等）**：导入 `.ipa` 使用自有证书签名安装。

---

## iOS 游玩防闪退小建议

由于 iOS 强制所有 App 内嵌浏览器使用系统 WebKit 内核，若小内存机型在对局中出现黑屏或自动重载：
1. 玩之前清理手机后台应用；
2. 在游戏内 **设置** 中关闭 **其他玩家皮肤显示** 并适当降低画质；
3. 需要清理缓存时，在任意界面 **三指静止长按 2 秒** → 选择「清理素材缓存（保留登录）」。
