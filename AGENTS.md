# YOLO Desktop 维护指南（AGENTS.md）

本仓库为公开 GitHub 仓库（`cyancity/yolo-desktop`），长期维护一套面向 Windows 11 x64 的极简桌面增强套件。任何参与开发、上游同步、缺陷修复与发版的维护者或 Agent，均须严格遵守以下产品偏好、架构边界与工程铁律。

> **隐私红线**：严禁在本仓库任何文件、提交记录、补丁、默认配置或构建产物中写入个人本机路径、用户名、邮箱、账号别名、签名私钥或任何凭据明文。

---

## 1. 组件边界

- **WinRust**：仅提供悬浮底栏（`topbar.exe`）、顶部灵动岛（内置于 `topbar.exe`）、独立 Rust 任务管理器（`rtaskmgr-win32.exe`）与原装 Oxid 设置（`oxid-settings.exe`）。
- **文件资源管理器**：**始终保留 Windows 原生 `explorer.exe`，绝不启用 `rust-explorer` 替换。**
- **台前调度（Stage Manager）**：独立 Go 进程（`StageManagerForWindows.exe`），仅负责主屏窗口停放与切换；由本仓库自主持续维护补丁（不被动等待上游吸收），确保与底栏交互零冲突。
- **桌面抽屉（DeskFold）**：独立 C# 进程（`DeskFold.exe`），负责底栏蓝文件夹入口、桌面图标分组与窗口居中缩放。
- **启动与更新器**：`DesktopControl.exe`，负责组件托管、更新检测与 RSA-SHA256 验签。

---

## 2. 底栏与液态玻璃偏好（体验不可退化）

- **悬浮液态玻璃胶囊底栏**：
  - 默认 `style=dock`（`config/WinRust/style.txt`），GPU 液态玻璃默认开启（`liquid=1`、`float=1`），底部保留 8~16px 悬浮间距、自适应宽度，跟随 Windows 系统浅深色自动切换（`appearance=2`，云白胶囊 / 夜色胶囊）。
  - 液态玻璃默认 `tint=14, clarity=62`（`config/WinRust/glass.txt`）：浅色模式保持明亮通透不发灰，深色模式质感克制；左右圆弧边缘阴影须按纵坐标连续平滑过渡，绝不出现垂直中线断层；无屏幕底边黑晕渗透、无 HiDPI 折射错位。
  - 图标悬停与激活态采用半透明玻璃光晕，禁止出现实心白块或贴边实心蓝块遮盖玻璃质感。
- **极简控件布局**：
  - 默认隐藏齿轮（`topbar-no-gear=1`）、搜索（`topbar-no-search=1`、`search=0`）、任务视图（`topbar-no-taskview=1`、`taskview=0`）、电源/重启按钮（`topbar-no-power=1`）、通知铃铛（`bell=0`）与蓝牙/外设电量（底栏模式下禁用 `DEV_I`，不占位、不绘制、不命中，且跳过后台蓝牙轮询）。
  - **主线程防卡死与句柄有界**：Wi-Fi 状态查询与音乐播放器进程兜底扫描均走单飞后台线程（单次快照合并扫描，绝不在 UI 线程同步阻塞），Show Desktop 走异步最小化并跳过假死窗，液态玻璃有缓存帧时 GPU 等待上限 30ms（超时复用旧帧并异步补刷，丢弃排队过期帧，`dock_scene` 在底层窗口未变化时跳过冗余二次采样）；图标缓存（`icon_contrast`、`EXE_ICONS`、`META`）保持有界并在销毁 `HICON` 前同步驱逐对比度变体，防止 GDI/USER 句柄泄漏。
  - 网络图标折叠进音量/系统组。
  - 右侧竖分隔线 `|` 后严格按从左到右排布：`[蓝文件夹] [常用托盘] [CPU 波形] [豆包输入法] [中/英] [音量] [紧凑时钟（去 YYYY）] [...]`（`...` 按钮位于整个底栏最右侧）。

---

## 3. 原生系统交互与托盘

- **原生系统面板优先**：
  - 点击音量、网络、电池或蓝牙设备电量：左键呼出 Windows 原生快捷设置（`Win+A`），右键直达对应系统设置页（`ms-settings:sound`、`ms-settings:network-wifi`、`ms-settings:powersleep`、`ms-settings:bluetooth`），不替代 Windows 原生硬件设置面板。
  - 保留原装 Oxid 设置入口与独立 Rust 任务管理器；任务管理器跟随系统浅深色主题，不劫持系统原生任务管理器快捷键。
- **抽屉与托盘体验**：
  - DeskFold 蓝色文件夹常驻底栏：悬停展开分组、内置回收站入口，退出时恢复原桌面快捷方式。
  - 常驻收藏托盘（`Bar/topbar-favorites.txt`）支持热重载、精确菜单屏幕坐标与别名组整体去重（某行别名组已命中并固定在底栏时，该行其余别名图标不再重复进入 `...` 面板）。
  - `...` 悬浮液态玻璃托盘面板为纯净托盘模式（仅展示剩余可见托盘图标，不重复绘制 CPU/输入法/语言/音量/日期）：按 `topbar-tray.txt` 顺序优先、其余按小写 exe 名与 uid 字典序稳定排齐（仅超过单行容量时才出现 `^` 溢出）；支持中键/Ctrl+左键置顶排序、右键直开原生托盘菜单且不抢占前台焦点。
  - 网易云音乐与汽水音乐在缺少可见原生托盘图标时提供进程级兜底，且严格去重，不得出现重复图标。
  - 彻底移除 Cindy 图标与相关恢复逻辑；保留 `config/WinRust/Tray/panel.ico`。

---

## 4. 灵动岛、全屏、多屏与资源管理器保护

- **全屏与灵动岛**：
  - 全屏自动隐藏底栏（`autohide=2`，隐藏延迟 `topbar-hide-delay=110` ms）；全屏状态下按 `Win` 打开开始菜单时，底栏必须立即弹出显示。
  - 全屏时顶部灵动岛自动收起为细横条（`topbar-island-slim=1`）。
  - 灵动岛媒体播放控制仅作用于已验证的音乐播放器（本机 `Bar/topbar-verified-players.txt`），不得误控后台暂停的浏览器视频。
  - 歌词优先读取本地 LRC；公开默认配置关闭在线歌词联网（`lrclib=0`）。
- **台前调度与底栏交互分工铁律**：
  - 台前调度仅在主显示器启用，副屏保留原生桌面与任务栏。
  - **最小化永远归底部 Dock**：默认 `minimizeToStrip: false`（`config/Stage/settings.json`），点击窗口最小化按钮、`Win+Down` 或点击底栏当前激活应用图标均真正最小化到底部 Dock，绝不被台前调度劫持或强弹上一个舞台；当前舞台最后一个窗口最小化后直接清台至干净桌面（若结算期间用户主动切换到未停放新应用，则立即跟进前台切换）。
  - **左侧舞台专职工作区切换与双击开关**：切换其他应用或双击桌面空白收起窗口至左侧舞台；**双击桌面空白为「收起 ↔ 还原」Toggle 开关**（有窗时收起并记住当前组，舞台为空时再次双击将上次收起且仍存活的应用组弹回舞台并激活）；底栏唤醒停放应用时，台前调度前景防抖缩短至 25ms，同时底栏 `dock_wake` 读取 `%LOCALAPPDATA%\YoloDesktop\Stage\parked-windows.json` 等待飞行动效落位（仅超时仍卡屏外时兜底拉回），绝不与台前调度抢位导致二次跳动。
  - **Chromium/Electron 合成器防假死**：
    - `ChatGPT.exe` / `Codex.exe`（`Chrome_WidgetWin_1`）走原生最小化停放（`prefersMinimizePark`），绝不移到屏外且不写入 `parked-windows.json`；用户经底栏或 `Alt+Tab` 直接恢复后立即 `Forget` 其停放记录，平滑淡出旧舞台且不叠加幽灵飞卡。
    - 其余停放窗口在 `handover.takeOff()` 绝不在屏外提前激活，等待 `handover.land()` 归位至可见屏幕后再激活；且任意路径（`land()` / `Unpark`）将 `Chrome_WidgetWin_1` 移回桌面后须触发即刻及 45ms 延迟 `winapi.Redraw`，强制唤醒被遮挡挂起的 DirectComposition GPU 合成器与命中树。
  - **副屏最小化原屏还原**：唤醒已最小化窗口时按 `GetWindowPlacement.rcNormalPosition` 判断原显示器，保留副屏原位，不得误拖回主屏。
  - 支持单击桌面空白移焦、窗口 `Ctrl+Alt+滚轮` 缩放与中键复原；不劫持系统原生 `Win+方向键` 快捷键；保留 Chrome 多 Profile 识别与独立图标分组。
- **原生文件资源管理器双层保护**：
  - 底栏 `hidden_window_of` 禁止唤醒 `explorer.exe` 及系统内部辅助类；`collect()` 对 `explorer.exe` 实行窗口类白名单，仅放行 `CabinetWClass`、`ExploreWClass`、`#32770`、`OperationStatusWindow`。
  - 台前调度 `internal/catalog` 排除系统内部辅助类，并对 `explorer.exe` 仅放行 `CabinetWClass`、`ExploreWClass`。
  - 绝不允许 `MiracastConnectionWindow`、`MS_WebcheckMonitor`、`TabletPenServiceHelperClass`、`SystemTray_Main`、`Progman`、`WorkerW` 等内部辅助窗被拉到前台、显示在底栏或被台前调度接管。

---

## 5. 配置隔离、粉丝同款与更新通道

- **路径 100% 隔离**：
  - 全部运行配置与状态目录固定在 `%LOCALAPPDATA%\YoloDesktop`（`Bar\`、`WinRust\`、`Stage\`、`Drawer\`、`Wallpaper\`），Rust 任务管理器配置位于 `%APPDATA%\YoloDesktop\rtaskmgr`。
  - 绝不读写 `%PROGRAMDATA%\WinRust` 或其他全局共享目录。
- **粉丝同款与配置守门**：
  - 公开默认配置与维护者实机验收配置保持一致，通过 `defaults.nsh` 显式文件清单与 `Check-Defaults.ps1` 严格守门。
  - 配套壁纸同步与确认替换：配套深蓝暗色壁纸经无损清除 EXIF 后存放于 `config/Wallpaper/default-wallpaper.jpg`，随安装包同步至 `%LOCALAPPDATA%\YoloDesktop\Wallpaper\default-wallpaper.jpg` 并纳入 `Check-Defaults.ps1` SHA-256 校验；安装器在组件页提供默认不勾选的可选组件，首次非静默交互安装且未勾选时仅弹出一次确认框，经用户同意才调用 `DesktopControl.exe --set-wallpaper` 替换（填充模式，不删除原壁纸），确认后写入 `%LOCALAPPDATA%\YoloDesktop\wallpaper-asked.on`，静默安装（`/S`）与后续升级绝不弹窗或覆盖用户壁纸。
  - 禁止递归打包本机配置目录；本机设备坐标、账号别名（`Drawer/preferences.local.txt`）、个人程序列表、歌词缓存、联网授权与 `preview.on` 严禁入库。
  - 安装包升级采用只补缺失文件策略，保留既有用户自定义调整。
- **更新通道**：
  - 自动更新请求携带防缓存参数，且仅跟随 `cyancity/yolo-desktop` 的 GitHub Release。
  - Gitee 镜像默认暂停，未经明确指令不推送代码或发行版。

---

## 6. 上游跟进节奏与冲突解决铁律

- **只追稳定 Release**：仅跟进 `Lemxy/WinRust` 与 `e1roy/stage-manager-for-windows` 的正式稳定 Release，不追未发布的大重构 `main` 分支。
- **跟进频率**：常规每周同步一次；若上游修复崩溃、安全隐患、严重回归或直接吸收我方核心痛点，立即安排跟进。
- **冲突以上游为主**：合并冲突时优先采用上游原生实现。若某补丁或其中部分逻辑已被上游原生吸收，直接删除或精简我方旧补丁，不做冗余叠加。
- **体验守恒**：无论补丁如何精简、合并或重构，最终呈现的视觉质感、默认配置行为与日常交互体验必须与当前实机验收通过的版本完全一致，不得静默退化。
- **通用修复回馈上游**：可独立剥离的通用 Bug 修复标记在 `patches/winrust-main/manifest.json` 的 `core_candidates`，优先向上游提交 PR，持续缩小本地补丁栈。

---

## 7. 开发、验证与发版底线

- **本地修改与验证**：
  - 所有 WinRust 与 Stage Manager 源码改动均通过纯 LF 补丁管理，同步更新 `Build.ps1` 中的期望 Git 树哈希与 `patches/winrust-main/manifest.json`。
  - 改动后必须依次通过：
    1. `pwsh -NoProfile -File .\Check-Defaults.ps1`
    2. `pwsh -NoProfile -File .\Build.ps1 -CheckOnly`
    3. `pwsh -NoProfile -File .\Build.ps1 -Maker 'C:\Program Files (x86)\NSIS\makensis.exe'`（覆盖 Rust 单元测试、Go 测试、`go vet` 与 NSIS 打包）
  - 涉及视觉或核心交互改动，须在实机覆盖安装核对效果后再提交；开发构建期间不得擅自结束或重启本机正在运行的桌面组件。
- **发版纪律**：
  - 已发布到 GitHub 的正式版本绝不覆盖或替换同版本资产；每次新发版必须递增 `VERSION`。
  - 先提交并通过快进推送 `main`（严禁 force push），再使用本机 CNG 密钥运行 `pwsh -NoProfile -File .\Sign.ps1` 生成 `dist/update.txt` 并用 `launcher/public.xml` 独立验签。
  - GitHub Release 仅上传 `dist/YOLO-Desktop.exe`、`dist/SHA256SUMS.txt`、`dist/update.txt` 三个资产（不上传旧源码包或临时文件）。
  - 发布完成后必须执行线上核验：直接请求 `https://github.com/cyancity/yolo-desktop/releases/latest/download/update.txt?channel=stable&ts=<timestamp>` 与 `SHA256SUMS.txt` 核对版本、哈希与 RSA-SHA256 签名，并运行 `.\Install.ps1 -Source GitHub -VerifyOnly` 确认端到端通过。
