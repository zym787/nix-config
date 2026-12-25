# Niri + DMS

Niri 是**当前默认桌面**，使用 **Niri + DankMaterialShell（DMS，Dux Shell）**。
登录界面使用与 Niri + DMS 配套的 **DMS Greeter**（`greetd` + `dux-greeter`），
登录界面选择 **Niri** 即可进入；Steam 是第二个常驻游戏会话。DMS 的 Nix 模块名
仍叫 `programs.dank-material-shell`，命令行是 `dms`。

## 当前状态

- 桌面：Niri（Wayland 可滚动平铺窗口管理器）
- 桌面 Shell：DMS，由 Niri 的 `spawn-at-startup` 启动
- 显示管理器：DMS Greeter（greetd + dux-greeter，使用 Niri 作为 greeter compositor）
- 默认会话目标：
  ```nix
  services.displayManager.defaultSession = "niri";
  ```
  `defaultSession` 供 NixOS 自动登录/会话校验使用；DMS Greeter 会记住上次选择的
  会话，首次登录时选择 Niri 即可。
- 系统开关在 `hosts/e490/default.nix`：
  ```nix
  modules.desktop.dms-greeter.enable = true;
  modules.desktop.niri.enable = true;
  ```
  对应实现：`modules/nixos/desktop/niri.nix`、`modules/nixos/desktop/dms-greeter.nix`。
  DMS Greeter 从 `programs.dms-greeter.configHome = "/home/drinkto";` 同步 DMS
  主题、壁纸和设置到 `/var/lib/dms-greeter`。
- 用户开关在 `users/drinkto/default.nix`：
  `modules.home.desktop.niri.enable = true;`
  以及 `programs.dank-material-shell.enable = true;`。
- Niri KDL 配置源：`modules/home/desktop/niri.nix` → Home Manager 生成
  `~/.config/niri/config.kdl`。

## 组成与文件

```text
hosts/e490/drinkto.nix              内屏输出和缩放
modules/home/desktop/niri.nix       Niri KDL 配置、DMS 启动、键位
~/.config/niri/config.kdl           Home Manager 生成的实际配置
~/.config/dms/settings.json         DMS 用户配置（DMS 模块管理）
modules/nixos/desktop/{niri,dms-greeter}.nix Niri / DMS Greeter / XWayland 系统开关
users/drinkto/default.nix           DMS/Niri imports 和模块开关
modules/home/base/appearance.nix    通用 GTK/光标外观（theme.nix）
```

DMS 由 Niri 的 `spawn-at-startup` 启动，没有单独的 DMS systemd 服务。
Niri 25.08+ 会自动集成 `PATH` 中的 `xwayland-satellite`，所以配置里不需要
手写 `DISPLAY` 或手动启动 XWayland；Steam 和旧 X11 应用会按需启动它。

`programs.niri.useNautilus = false` 表示不安装 Nautilus，文件选择器走
`xdg-desktop-portal-gtk`；Niri 模块同时提供 `xdg-desktop-portal-gnome` 用于
屏幕录制等集成。

## 构建与登录

```bash
nixos-rebuild build --flake .#e490
# 仅在构建成功且用户确认后执行切换
sudo nixos-rebuild switch --flake .#e490
```

切换后注销/重启，在 DMS Greeter 选择 **Niri**（首次或缓存清空后；greeter
会记住上次会话）。默认会话配置已经是 Niri，正常登录即可。

验证 Niri 配置（配置有误时构建后先检查）：

```bash
niri validate -c ~/.config/niri/config.kdl
```

## Niri 的核心概念

Niri 是**可滚动平铺窗口管理器**：

- 窗口按横向列排列；
- 新窗口出现在当前列右侧；
- 左右切换列，上下切换同列窗口；
- 工作区是动态的；
- 用 Overview 总览窗口和工作区；
- 配置里的 `Mod` 在默认配置中等于 **Super（Windows）键**。

## 默认快捷键

这些键位来自 `modules/home/desktop/niri.nix`。

### 启动与 DMS

| 快捷键 | 行动 |
| :--- | :--- |
| `Win+Enter` | Ghostty |
| `Win+Shift+Enter` | Kitty |
| `Win+D` | DMS 启动器 |
| `Win+Space` | DMS 启动器备用 |
| `Win+X` | DMS 电源菜单 |
| `Win+N` | DMS 通知中心 |
| `Win+Alt+V` | DMS 剪贴板 |
| `Super+Alt+L` | DMS 锁屏 |

### 窗口与列

| 快捷键 | 行动 |
| :--- | :--- |
| `Win+Left` / `Win+H` | 聚焦左列 |
| `Win+Right` / `Win+L` | 聚焦右列 |
| `Win+Up` / `Win+K` | 聚焦上方窗口 |
| `Win+Down` / `Win+J` | 聚焦下方窗口 |
| `Win+Ctrl+方向键` | 移动列/窗口 |
| `Win+Q` / `Alt+F4` | 关闭窗口 |
| `Win+F` | 最大化当前列 |
| `Win+Shift+F` | 全屏窗口 |
| `Win+V` | 浮动/平铺切换 |
| `Win+W` | 当前列标签页显示 |
| `Win+R` | 循环列宽 |
| `Win+Shift+R` | 反向循环列宽 |
| `Win+C` | 居中当前列 |

### 工作区

| 快捷键 | 行动 |
| :--- | :--- |
| `Win+O` | Overview |
| `Win+1` … `Win+9` | 切换工作区 |
| `Win+Ctrl+1` … `Win+Ctrl+9` | 把当前列移到工作区 |
| `Win+PageDown` / `PageUp` | 下一个/上一个工作区 |
| `Win+Ctrl+PageDown` / `PageUp` | 移动列到下一个/上一个工作区 |
| `Win+滚轮` | 切换工作区 |
| `Win+Ctrl+滚轮` | 移动列到工作区 |

### 截图/退出

| 快捷键 | 行动 |
| :--- | :--- |
| `Print` | 区域截图 |
| `Ctrl+Print` | 全屏截图 |
| `Alt+Print` | 当前窗口截图 |
| `Win+Shift+Slash` | 快捷键帮助 |
| `Win+Escape` | 暂停/恢复 Niri 快捷键 |
| `Win+Shift+E` | 退出 Niri（确认） |

## DMS

DMS 提供：

- 启动器
- 通知中心
- 控制中心
- 电源/锁屏
- 剪贴板
- 系统监控

检查 DMS：

```bash
pgrep -af dms
dms ipc call spotlight toggle
journalctl --user -b | grep -i -E 'niri|dms|quickshell'
```

如果 DMS 没启动，先在终端运行：

```bash
dms run
```

能启动说明包正常，再检查 Niri 的 `spawn-at-startup` 和会话环境。

## 修改 Niri 配置

实际配置文件：

```text
~/.config/niri/config.kdl
```

它由 Home Manager 从 `modules/home/desktop/niri.nix` 生成；颜色/字体来自
`settings/theme.nix`。修改源文件后：

```bash
nix flake check --show-trace
nixos-rebuild build --flake .#e490
# 仅在构建成功且用户确认后执行切换
sudo nixos-rebuild switch --flake .#e490
niri validate -c ~/.config/niri/config.kdl
```

Niri 通常会自动重载配置；没有生效时注销重新登录。

查看设备/窗口/工作区：

```bash
niri msg outputs
niri msg windows
niri msg workspaces
journalctl --user-unit=niri -b
```

## 输入法

输入法仍是系统级 fcitx5 + Rime，Wayland 前端由 `modules/nixos/input/fcitx5.nix` 启用。
Niri 下不需要 GNOME Shell 扩展的 kimpanel：`modules/home/desktop/gnome.nix` 的
AppIndicator/kimpanel 只在启用 `programs.gnome-shell.enable` 后生效，不会影响 Niri。

## 输入与触摸板

Niri 直接读取 libinput，KDE/GNOME 的触摸板设置 **不会**自动作用于 Niri。
输入设置在 `modules/home/desktop/niri.nix` 的 `input` 段：

```kdl
input {
    keyboard { xkb { layout "us" } numlock }
    touchpad { tap; natural-scroll; dwt; }
    mouse { accel-profile "adaptive"; }
}
```

如果误触或拖拽异常，可以先删除 `tap`，只使用物理点击；必要时调整
`accel-profile`。

## 关闭或切换 Niri

1. 注销；
2. 在 DMS Greeter 选择目标会话，或按 `Ctrl+Alt+F2` 进 TTY 修改配置；
3. 在 `hosts/e490/default.nix` 设置 `modules.desktop.niri.enable = false;`，
   按[桌面开关对照](README.md)选择目标会话。
4. 在 `users/drinkto/default.nix` 设置 `modules.home.desktop.niri.enable = false;`
   （以及目标桌面的用户模块开关 / DMS 开关）；
5. 设置 `services.displayManager.defaultSession`，重新 `nix flake check`、build/switch。

Niri/DMS 的用户数据不会自动删除。Niri 与 GNOME/KDE/Hyprland 不要同时作为
默认会话；一次只运行一个 compositor，注销后再切换。

## 故障排查

### 登录后黑屏/回登录界面

```bash
journalctl --user -b | grep -i niri
journalctl --user-unit=niri -b
journalctl -b -u greetd --no-pager
niri validate -c ~/.config/niri/config.kdl
```

配置错误时从 TTY 修改 `modules/home/desktop/niri.nix`，或按 `Ctrl+Alt+F2` 登录修复。

### 注销后停在 TTY1 控制台

如果屏幕停在 TTY1 的系统控制台日志（例如最后一行是 `Started Power Profiles daemon`），
先检查是否刚切换过显示管理器：

```bash
journalctl -b -u display-manager --no-pager
journalctl -b -u greetd --no-pager
systemctl status display-manager --no-pager
loginctl list-sessions
```

常见原因是 `nixos-rebuild switch` 更换 DM 时不会重启运行中的
`display-manager.service`（日志会出现 `NOT restarting ... display-manager.service`），
旧 GDM/Niri 会话仍占用 VT/DRM，新的 `greetd`/DMS Greeter 启动失败。此时旧会话的
Niri 注销流程通常已经执行（可看到 `niri: quitting as requested`），问题不在 DMS
注销事件传递。处理方式：重启系统，或从 TTY 执行
`sudo systemctl restart display-manager.service` 后重新登录。

### X11 应用无法启动

Niri 通过 `xwayland-satellite` 支持 XWayland。确认系统包里有
`xwayland-satellite`，并查看 Niri 日志是否出现 X11 socket：

```bash
command -v xwayland-satellite
journalctl --user-unit=niri -b | grep -i -E 'X11|xwayland'
```

### `Win+D` 没反应

```bash
pgrep -af dms
dms ipc call spotlight toggle
```

如果第二条命令能打开启动器，检查 Niri 配置是否被覆盖。

### DMS 依赖

Niri 的 `spawn-at-startup` 使用 DMS 包路径；如果未导入
`inputs.dms.homeModules.dank-material-shell` 或未启用
`programs.dank-material-shell.enable`，Niri 配置会引用不到 DMS，构建或
启动会失败。DMS 输入固定在 flake 的 `dms` rev，升级时手动更新并验证。

### DMS Greeter 登录界面

DMS Greeter 的系统开关是 `modules.desktop.dms-greeter.enable`，对应
`modules/nixos/desktop/dms-greeter.nix`；它启用 `greetd`、
`programs.dms-greeter` 并把 greeter compositor 设为 Niri。检查状态：

```bash
systemctl status greetd --no-pager
journalctl -b -u greetd --no-pager
```

登录界面主题由 `programs.dms-greeter.configHome` 指定的用户目录提供；如果主题
没有同步，确认 `/home/drinkto/.config/dms/settings.json` 存在并重启 greetd。
`dank-greeter` input 固定在 flake 中，升级时按 `doc/WORKAROUNDS.md` WA-007 复查。
