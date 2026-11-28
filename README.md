# AI Desktop Proxy Launcher (No-TUN)

轻量级 Windows 静默代理启动方案，让 **Google Antigravity** 与 **Claude Desktop** 在**不开 TUN 模式、不污染全局环境变量、不安装额外 GUI 启动器**的前提下，直接双击桌面/任务栏图标稳定走本地代理。

A zero-dependency, silent Windows launcher for **Google Antigravity** and **Claude Desktop** that dynamically injects your active Windows System Proxy into the app's process tree—no TUN mode, no global environment variables, no heavy launcher UI.

---

## 为什么需要它 / Why?

即使开启了 FlClash / Clash Verge / v2rayN 的「系统代理」，桌面 AI 客户端仍经常连接失败或触发地区风控：

| 应用 | 根本原因 | 本方案处理 |
|---|---|---|
| **Google Antigravity** | 底层 Go `language_server` **只读环境变量，不读 Windows 系统代理**，导致直连超时/断连 | 启动时动态读取系统代理，仅向当前进程树注入 `HTTP_PROXY` / `HTTPS_PROXY` / `ALL_PROXY` 及 `NO_PROXY` |
| **Claude Desktop** | Electron 主进程及子进程易漏读系统代理，且 Chromium 默认启用 **UDP/QUIC**，关掉 TUN 后易产生分流泄露触发「非支持地区」 | 同上注入环境变量，附带 `--proxy-server` + `--disable-quic`；支持新版 MSIX（`claude-desktop.exe`）与旧版安装路径 |
| **Clash / Mihomo 规则分流** | 第三方风控/校验域名或 `cdn.openai.com` 常被拆到 `Default Proxy` / `Download` / `DIRECT`，造成多地区 IP 混用 | 附带 [clash/ai-routing-override.js](clash/ai-routing-override.js) 覆写脚本模板，按 `PROCESS-NAME` + 完整域名锁死到固定策略组 |

### 核心特点
- **极简透明**：几 KB 纯文本脚本，无第三方依赖、无黑框闪烁、不常驻后台。
- **动态适配**：每次启动自动读取 Windows 注册表中的「系统代理」，换端口或换代理客户端无需改配置；系统代理关闭时自动直连。
- **不污染全局**：退出代理软件后，不会导致 `git` / `pip` / `Python` / `curl` 等命令行工具报错。
- **抗更新覆盖**：创建独立命名的快捷方式（`Antigravity (No-TUN)` / `Claude (No-TUN)`），应用升级不会覆盖快捷方式。

---

## 快速开始 / Quick Start

### 1. 下载并解压

1. 前往本仓库的 [Releases](https://github.com/1045736339-a11y/ai-desktop-proxy-launcher/releases) 页面下载最新的 **`Source code (zip)`**（或点击仓库首页右上角绿色 **`<> Code` → `Download ZIP`**）。
2. 将压缩包**完整解压**到本地任意目录（例如 `D:\ai-desktop-proxy-launcher`）。注意：**不要**直接在压缩软件预览窗口中双击运行脚本。

### 2. 运行安装脚本

打开解压后的文件夹，在空白处 **右键 → 在终端中打开**（或在文件夹地址栏输入 `powershell` 后按回车），运行：

```powershell
# 自动检测并同时为 Antigravity 和 Claude Desktop 创建免 TUN 快捷方式
powershell -ExecutionPolicy Bypass -File .\install.ps1

# 或仅安装其中一个
powershell -ExecutionPolicy Bypass -File .\install.ps1 -App Antigravity
powershell -ExecutionPolicy Bypass -File .\install.ps1 -App Claude

# 如果安装在自定义路径
powershell -ExecutionPolicy Bypass -File .\install.ps1 -App Antigravity -CustomPath "D:\Apps\antigravity\Antigravity.exe"
```

> 加上 `-ExecutionPolicy Bypass` 是为了避免 Windows 默认 PowerShell 执行策略拦截本地脚本；安装脚本会在 `%LOCALAPPDATA%\Programs\ai-desktop-proxy-launcher\` 放置 `launch-with-proxy.vbs`，并在桌面和开始菜单生成保留原版图标的快捷方式，同时自动执行 `--dry-run` 验证。安装完成后，解压的源码目录可按需保留（便于日后卸载）或删除。

### 3. 使用方式
1. 在代理客户端（如 FlClash）中**关闭 TUN 模式**，保持 **系统代理** 开启。
2. **完全退出**当前正在运行的 Antigravity / Claude 进程（检查右下角托盘或任务管理器，确保无残留旧进程，因为环境变量只在新建进程时继承）。
3. 双击桌面的 **Antigravity (No-TUN)** 或 **Claude (No-TUN)** 启动；确认正常后可右键固定到任务栏。

### 4. 配套 Clash / FlClash 覆写脚本（推荐用于 Claude & Codex）

如果使用 Claude Desktop 或 Codex CLI 仍遇到「非支持地区」或分流混乱：
1. 打开解压目录中的 [clash/ai-routing-override.js](clash/ai-routing-override.js)，将顶部的 `CLAUDE_GROUP`、`OPENAI_GROUP`、`FALLBACK_GROUP` 改成你订阅里对应的策略组名称。
2. 在 FlClash（**配置 → 扩展 → 脚本**）或 Clash Verge Rev 中新建覆写脚本并粘贴保存，重载配置。
3. 在代理页为 `Claude` / `OpenAI` 策略组选择**固定支持地区节点**（如美国/日本/英国固定 IP，避免香港及频繁切换节点的自动测速组）。

### 5. 卸载 / Uninstall

在解压后的目录中打开终端运行：

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

仅删除 `%LOCALAPPDATA%\Programs\ai-desktop-proxy-launcher` 与对应快捷方式，不留任何注册表或环境变量残留。

---

## 常见问题 / FAQ

- **Q：开了系统代理后，看国内直播时 FlClash 面板也有很高的网速，是不是走代理流量了？**
  不一定。开启系统代理后，浏览器流量会先经过本地 FlClash 内核再由规则分流；只要在 FlClash **「实时连接」** 页面看到该连接显示 **`DIRECT`**，就是走的本地宽带直连，不消耗代理流量。
- **Q：为什么改完快捷方式后第一次启动没生效？**
  Electron 应用采用单实例机制，如果右下角托盘里还有旧进程，新启动会直接复用旧进程（不会继承新环境变量）。请先彻底退出托盘进程再启动。

## License

MIT
