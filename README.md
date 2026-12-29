# NixOS 配置

[![flake-check](https://github.com/zym787/nix-config/actions/workflows/flake_evaltests.yml/badge.svg?branch=main)](https://github.com/zym787/nix-config/actions/workflows/flake_evaltests.yml)
[![last commit](https://img.shields.io/github/last-commit/zym787/nix-config?label=last%20commit)](https://github.com/zym787/nix-config/commits/main)
[![NixOS](https://img.shields.io/badge/NixOS-unstable-5277C3?logo=nixos&logoColor=white)](https://nixos.org)
[![platform](https://img.shields.io/badge/platform-x86__64--linux-blue)](#支持平台)
[![built with Nix](https://img.shields.io/static/v1?logo=nixos&logoColor=white&label=&message=Built%20with%20Nix&color=41439a)](https://builtwithnix.org)

这份配置管理一台 ThinkPad E490 和用户 `drinkto`。打开[主机入口](hosts/e490/default.nix)看机器提供哪些服务，打开[用户入口](users/drinkto/default.nix)看个人软件和设置。

## 从这里开始

| 目标 | 阅读顺序 |
| --- | --- |
| 第一次读 Nix | [查一个值，读懂模块，再完成一次小改动](doc/GUIDE.md) |
| 已有明确的修改目标 | [按任务找入口](doc/ARCHITECTURE.md#按任务找入口) → [验证与回滚](doc/UPGRADE.md) |
| 交给编码工具协助 | [协作约定](AGENTS.md) → [四个可复制的提示词](doc/GUIDE.md#给-agent-的任务示例) |
| 了解为何这样拆分 | [架构取舍与依据](doc/DECISIONS.md) → [扩展计划](doc/GUIDE.md#扩展计划) |
| 处理运行问题 | [维护手册](doc/MAINTENANCE.md)、[桌面](doc/desktops/README.md)、[代理](doc/PROXY.md) |
| 查已知限制 | [待办](doc/BACKLOG.md)、[兼容措施与移除条件](doc/WORKAROUNDS.md) |

在启用 flakes 的 NixOS 主机上，从仓库根目录运行以下命令。新增文件需要先按路径加入 Git。构建成功后在 `result` 查看产物，切换系统需要用户确认。

```bash
git status --short --branch
nix flake check --show-trace
nixos-rebuild build --flake .#e490
```

系统代际由 NixOS 内置的 `nix.gc` 每月自动清理 90 天前的旧代际；`configurationLimit = 10` 只限制 systemd-boot 启动菜单条目，不负责删除 profile 代际。需要立即按数量保留最新 10 个时：

```bash
sudo nix-env -p /nix/var/nix/profiles/system --delete-generations +10
sudo nix-collect-garbage
```

## 支持平台

当前仅配置 `x86_64-linux`。规划中的 `a200i-dk`、`bikini` 和用户 `drinkto-dev`、`sega` 尚无对应输出。接入前请按[扩展计划](doc/GUIDE.md#第二台主机的接入顺序)核对硬件与权限。

## 技术栈

| 项目 | 值 |
| :--- | :--- |
| 系统通道 | `nixos-unstable`（清华 Git 镜像） |
| 桌面环境 | Niri + Noctalia；DMS 保留为可选 Shell；GNOME/KDE/Hyprland 为可选 enable 开关 |
| 显示管理 | Noctalia Greeter（greetd）；DMS Greeter 保留为可选；默认 Niri，另保留 Steam 游戏会话 |
| 终端 | Ghostty + Kitty + zsh + oh-my-zsh + starship |
| Agent 工具 | Codex CLI + Claude Code + OpenCode TUI/Desktop（配置在 `modules/home/agents/`） |
| 音频 | PipeWire（PulseAudio 兼容层） |
| 输入法 | fcitx5 + Rime（雾凇拼音 rime-ice），启用 Wayland 前端 |
| 引导 | systemd-boot（启动菜单保留最近 10 项） |
| 文件系统 | Btrfs（`root` / `home` / `nix` 子卷，zstd 压缩） |
| 打印 | CUPS + brlaser（Brother DCP-7057） |
| 蓝牙 | BlueZ + `bluetoothctl`（Realtek RTL8822BE） |
| 代理 | 默认 Clash Verge Rev（Mihomo，TUN）；可选 dae / v2ray / sing-box |
| GPU | Intel UHD 620 + AMD Radeon 540X/550X（amdgpu + Mesa RADV） |
| 游戏 | Steam + GameMode + MangoHud + gamescope（按需） |
| 应用分发 | AppImage（appimage-run + binfmt）+ Flatpak |
| 性能 | zram + sysctl 调优 + fstrim；PPD 默认 balanced（E490 不使用 thermald） |

## 桌面会话

默认登录 **Niri + Noctalia**；Noctalia Greeter 中另保留 **Steam** 游戏会话。
GNOME、KDE、Hyprland 默认关闭，官方选项见[桌面配置总览](doc/desktops/README.md)。
Niri 配置在 `modules/home/desktop/niri.nix`，Noctalia 通过 Home Manager 官方
`programs.noctalia` 管理（声明式配置生成 `~/.config/noctalia/config.toml`）。
登录界面由 NixOS 官方 `services.displayManager.noctalia-greeter` 提供，默认会话为
Niri，Noctalia 会自动把主题、壁纸和布局同步到登录界面。
DMS 和 DMS Greeter 的 flake input、Home Manager 模块与系统模块仍保留，默认关闭：
在用户入口把 `programs.noctalia.enable` 改为 `false`、启用
`programs.dank-material-shell.enable`，并在主机入口交换 Noctalia Greeter 与
`modules.desktop.dms-greeter.enable` 即可切回。两个 Shell 或两个 Greeter 不能同时启用。
GNOME 扩展（AppIndicator、kimpanel）随 GNOME 默认关闭，仅在启用 GNOME 时生效。

每套桌面的启用步骤、键位、配置位置和故障排查见：

- [桌面配置总览](doc/desktops/README.md)
- [Niri + Noctalia](doc/desktops/niri.md)
- [GNOME](doc/desktops/gnome.md)
- [KDE Plasma](doc/desktops/kde.md)
- [Hyprland](doc/desktops/hyprland.md)
- [Steam gamescope](doc/desktops/steam.md)

## 编码 Agent

默认启用三个编码 agent：

```bash
codex               # OpenAI Codex CLI
claude              # Claude Code
opencode            # OpenCode TUI
opencode-desktop    # OpenCode Desktop
```

- 开关在 `users/drinkto/default.nix`，直接使用官方 `programs.codex.enable`、
  `programs.claude-code.enable`、`programs.opencode.enable`；
- 包来自 flake input `llm-agents`（每日更新，版本由 `flake.lock` 锁定），
  不等待 nixpkgs 跟进；更新命令：
  ```bash
  nix flake update llm-agents
  just update-agents    # 等价快捷命令
  ```
- 非敏感配置统一在 `modules/home/agents/`：
  - `codex.nix`：声明 `~/.codex/config.toml` 的最小安全设置；
  - `claude-code.nix`：声明 Claude Code 非敏感设置并安装 `claude-monitor`；
  - `opencode.nix`：在 `programs.opencode.enable` 下安装 `opencode-desktop`；
- 登录态/API key（如 `~/.codex/auth.json`、`~/.claude/settings.json` 中的 env）
  和 OpenCode 的 MCP/插件配置保持在用户目录，不进入 Nix store 或 git；
- 版本更新跟随 `nix flake update`，不是应用内自更新。

## 代理

默认使用 Clash Verge Rev（Mihomo 内核），已启用；同时支持 dae、v2ray、
sing-box 作为可选后端（互斥），配置入口：

```nix
# hosts/e490/default.nix
modules.network.proxy = {
  enable = true;
  backend = "clash-verge"; # clash-verge | dae | v2ray | sing-box
};
```

详见 [doc/PROXY.md](doc/PROXY.md)。Clash 默认行为：

- 系统服务模式：`systemctl status clash-verge`
- TUN 透明代理：需要特权，模块已处理 capabilities 和 reverse path
- 登录后自动启动：首次打开 GUI 后导入订阅/节点

```bash
clash-verge                 # 打开 GUI
systemctl status clash-verge --no-pager
```

如果 Clash Verge 右上角最小化/最大化/关闭按钮点不动：这是 Tauri 在
Wayland 下使用系统标题栏的上游问题。打开 **设置 → 界面设置**，关闭
**“优先使用系统标题栏”**，改用应用自绘标题栏即可；这不是 X11 通病。

配置和订阅通常保存在 `~/.local/share/io.github.clash-verge-rev.clash-verge-rev/`。
建议关闭 Clash Verge 的 **DNS 覆写**，让机场订阅自带的 DNS 策略生效；
否则全局 DNS 可能覆盖 `nameserver-policy`，导致节点域名解析失败。
如果更想要无 GUI、eBPF 透明代理，可把 `modules.network.proxy.backend` 设为 `"dae"` 并配置 `modules.network.proxy.dae`，详见 `doc/PROXY.md`。

Steam 下载也会被 TUN 接管。建议在订阅的规则编辑器里把 Steam
下载 CDN 域名设为 `DIRECT`，避免下载走代理节点；商店/社区仍按订阅规则走代理。
如果仍然慢，在 Steam **设置 → 下载 → 下载区域**换一个就近区域再试。

## AppImage 与 Flatpak

两者都是 NixOS 之外的软件分发方式，更新不由 NixOS 管理：

### AppImage

已启用 `programs.appimage` 和 binfmt 注册：

```bash
# 给 AppImage 执行权限后可直接运行
chmod +x SomeApp.AppImage
./SomeApp.AppImage

# 也可以显式通过 appimage-run 启动
appimage-run ./SomeApp.AppImage
```

如果 AppImage 因 FUSE/挂载问题启动失败，可以临时解包运行：

```bash
APPIMAGE_EXTRACT_AND_RUN=1 ./SomeApp.AppImage
```

AppImage 统一放在：

```text
~/Applications/AppImages/
```

需自行放置官方 Obsidian AppImage。nixpkgs 的 `obsidian` 包在该
Electron/沙箱环境下无法稳定启动，因此已从 Nix 包列表移除；使用：
`modules/home/apps/obsidian.nix` 生成启动器和桌面快捷方式。

```bash
ls ~/Applications/AppImages/
~/Applications/AppImages/Obsidian-*.AppImage
```

桌面菜单中的名称是 **Obsidian**。

### Flatpak

已启用 `services.flatpak`；Niri 模块配置 `xdg-desktop-portal-gnome` 与
`xdg-desktop-portal-gtk` 提供 XDG Desktop Portal。
默认使用 **上海交大 Flathub 镜像**：

```text
https://mirror.sjtu.edu.cn/flathub
```

系统级 remote 由 `modules/nixos/system/flatpak.nix` 的 systemd 服务维护；
不再在 Home Manager activation 中联网安装应用，失败会直接显示在命令输出中。

百度网盘（`com.baidu.NetDisk`）需要时手动安装：

```bash
# 如需创建用户级 remote（已有可跳过）
flatpak remote-add --user --if-not-exists flathub \
  https://mirror.sjtu.edu.cn/flathub/flathub.flatpakrepo
flatpak remote-modify --user --url=https://mirror.sjtu.edu.cn/flathub flathub

flatpak install --user -y flathub com.baidu.NetDisk
flatpak list --user --app | grep -i baidu
flatpak run com.baidu.NetDisk
flatpak update --user com.baidu.NetDisk
```

其他应用：

```bash
flatpak remote-ls --user flathub
flatpak install --user -y flathub <应用 ID>
flatpak run <应用 ID>
flatpak update --user
```

检查国内源是否生效：

```bash
flatpak remotes --columns=name,url
```

Flathub 应用数据在 `~/.var/app/<应用 ID>/`，桌面菜单由 Flatpak 自动生成；
NixOS 不会更新 Flatpak 应用，需要单独 `flatpak update`。

### 可移动介质

系统启用 `services.udisks2` 和 NTFS/exFAT/VFAT 支持，用户级由 Home Manager
`services.udiskie` 自动挂载插入的 U 盘或内存卡（不显示托盘图标），默认挂载在
`/run/media/drinkto/<label>`。查看、手动挂载和卸载：

```bash
lsblk -f
udisksctl mount -b /dev/sdX1
udisksctl unmount -b /dev/sdX1
sync
```

固定内置硬盘 `Document` / `BigData` 由 `hosts/e490/storage.nix` 按 UUID 配置为
开机自动挂载到 `/mnt/Document`、`/mnt/BigData`，使用 `ntfs3` 和 `nofail`；
不要和可移动介质的自动挂载混在一起。

## 游戏与独显

硬件是双显卡：

- Intel UHD 620：主显示/桌面合成
- AMD Radeon 540X/550X（Lexa PRO，2GB）：独显

AMD 使用内核 `amdgpu` + Mesa RADV，不需要闭源驱动。Steam/Proton
需要 32-bit 图形库，已在 `hosts/e490/graphics.nix` 开启。
`services.switcherooControl` 让桌面可以提供“使用独立显卡运行”。

### 独显启动方式

- KDE 应用菜单右键 → “使用独立显卡运行”（仅在启用 KDE 时）
- Niri 会话建议使用下面的命令行：

```bash
switcherooctl list
switcherooctl launch -g 1 <程序>
```

Steam 游戏可在 **属性 → 启动选项** 使用：

```bash
# OpenGL 游戏走独显
DRI_PRIME=1 gamemoderun mangohud %command%

# Vulkan 游戏强制 AMD 独显（vendor:device）
MESA_VK_DEVICE_SELECT=1002:699f gamemoderun mangohud %command%
```

用 `vulkaninfo --summary` 可以确认 AMD 设备是否可见。

如果游戏启动后白屏/黑屏，先在 Niri 里用上面的启动项测试，
并在 Steam 属性里打开 `PROTON_LOG=1`，日志会写到
`~/steam-<appid>.log`。这台机器只有 2GB 显存，像
*Little Nightmares Enhanced Edition* 这类新游戏不要开 Ultra/光追：
改用 1280x720、Low、关闭 RT/FSR，并确认使用的是 AMD 独显。
低于游戏推荐配置时，即使能启动也可能严重掉帧或显存不足。

### Steam 与 gamescope

已启用 NixOS 自带的 **Steam gamescope 会话**：

- Noctalia Greeter 登录界面会多一个 “Steam” 会话
- 一键进入 gamescope + Steam Big Picture，适合专门玩游戏
- 日常使用 Niri 会话，工作和游戏环境分离
- 普通桌面里也可以按需使用 `gamescope`：

```bash
gamescope -W 1920 -H 1080 -f -r 60 -- gamemoderun mangohud %command%
```

首次使用建议先在 **Niri 会话**里完成 Steam 登录、Steam Play/Proton、
游戏下载、手柄和界面设置；这些数据与 Steam 会话共享。

Steam 桌面版 Big Picture 没有 Steam Deck 的“性能”菜单。本配置在专用
会话里设置 `MANGOHUD=1`，进入游戏后按 `Shift_R+F12` 切换 MangoHud
帧率/CPU/GPU 覆盖层；也可以在单个游戏的启动项里加 `MANGOHUD=1`。

专用会话没有桌面环境，所以 Big Picture 的“退出到桌面/切换到桌面”
不会回到 Niri，只会留下黑屏。请使用 **Steam 按钮 → 电源 → 退出
Steam**；如果只退出了游戏或界面卡住，按 `Ctrl+Alt+F2` 到 TTY，
执行 `loginctl list-sessions` 和 `loginctl terminate-session <id>`。

Wi-Fi 要在 Steam 会话里自动连接，NetworkManager 的 PSK 必须是
**系统级存储**（`psk-flags=0`），不能只由桌面 keyring/secret agent 管理：

```bash
nmcli -g 802-11-wireless-security.psk-flags connection show '<Wi-Fi 名称>'
# 如果是 1：
nmcli connection modify '<Wi-Fi 名称>' wifi-sec.psk-flags 0
nmcli connection up '<Wi-Fi 名称>'
```

退出 Steam 会话：Big Picture 里 **Steam 按钮 → 电源 → 退出**。
如果界面没有退出项或卡死，按 `Ctrl+Alt+F2` 切到 TTY，登录后执行：

```bash
loginctl list-sessions
loginctl terminate-session <session-id>
```

然后回 Noctalia Greeter 选 Niri。如果不想保留专用会话，把
`modules/nixos/gaming.nix` 的 `gamescopeSession.enable` 改为 `false`。

专用会话更适合电视/手柄/Steam Deck 式体验；日常办公使用 Niri。

## 蓝牙与性能

```bash
# 蓝牙状态 / 配对
systemctl status bluetooth --no-pager
bluetoothctl
# Niri 下用 bluetoothctl；可选 GNOME 可用控制中心

# 查看 zram 和 TRIM
zramctl
systemctl status fstrim.timer --no-pager

# 电源配置（默认 balanced）
powerprofilesctl get
powerprofilesctl set performance   # 需要高性能时
powerprofilesctl set balanced      # 恢复
```

性能调优在 `modules/nixos/system/performance.nix`：zram 压缩交换、`vm.swappiness=10`、
`vm.vfs_cache_pressure=50`、SSD 定期 TRIM。没有强制 `performance` governor，
避免笔记本发热和续航变差。

E490 上 **不启用 thermald**：该机的 `thinkpad_acpi dytc_lapmode` 会让 thermald
报 `Unsupported cpu model or platform` 并退出；温度/频率由 `intel_pstate` +
`power-profiles-daemon` 管理。

## 镜像与网络

- **Git 源**：`https://mirrors.tuna.tsinghua.edu.cn/git/nixpkgs.git`
- **二进制缓存**：清华 / 上交 / 中科大 / CERNET / 官方，以及 `llm-agents` 使用的 Numtide 缓存（在 `settings/default.nix`、`flake.nix` 中配置）
- **代理**：如需为 `nix-daemon` 配置代理，参考下方 `systemd.services.nix-daemon.environment` 示例

> 注意：`flake.nix` 中的 `nixConfig` 只影响 flake 自身评估，`sudo nixos-rebuild` 构建时使用系统 `nix.settings.substituters`。

## 常见问题

### 构建报 `Refusing to evaluate package ... is marked as insecure`

先确认依赖来源，优先升级或替换。确需例外时在 `settings/default.nix` 限定具体版本，并在[临时方案](doc/WORKAROUNDS.md)记录原因与移除条件。

### 构建报 `Failed to connect` / `i/o timeout`

1. 检查 `substituters` 是否包含国内镜像
2. 如果卡在 GitHub 或特定软件源，为 `nix-daemon` 配置代理：

   ```nix
   systemd.services.nix-daemon.environment = {
     https_proxy = "http://127.0.0.1:7897";
   };
   ```

### 报 `The option ... does not exist`

选项层级写错了。系统级选项（如 `services.*`、`boot.*`）不能写在 `users/` 里。
查选项：`https://search.nixos.org/options` 和 `https://nix-community.github.io/home-manager/options.xhtml`

### 软件已从配置删除，但开机仍自启

检查命令式残留：

```bash
ls ~/.config/autostart/ | grep -i 软件名
```

删除对应 `.desktop` 文件后注销重新登录。

### Avahi 过时选项警告

警告来自 `services.ipp-usb`：它内部仍设置旧的 `services.avahi.publish.enable`。
`hosts/e490/printing.nix` 现在保留 `ipp-usb`（同时保留 sane/扫描功能），
用 `lib.mkForce null` 清空旧选项，并以 `services.avahi.settings.publish.*` 等价表达，
因此警告消失。仅设置 `settings.publish.*` 而不清空旧选项是无效的。

## 设计与参考

[决策记录](doc/DECISIONS.md) 说明当前结构的取舍、代价和复查条件。

- NixOS 选项搜索：https://search.nixos.org/options
- Home Manager 选项：https://nix-community.github.io/home-manager/options.xhtml
- NixOS Wiki：https://wiki.nixos.org
