# Niri + Noctalia

Niri 是**当前默认桌面**，使用 **Noctalia** 作为桌面 Shell（面板、启动器、通知、
控制中心、锁屏、剪贴板和壁纸）。登录界面使用与 Niri + Noctalia 配套的
**Noctalia Greeter**（`greetd` + `noctalia-greeter`），登录界面选择 **Niri** 即可进入；
Steam 是第二个常驻游戏会话。

DMS（Dux Shell）和 DMS Greeter 仍保留在仓库中，默认关闭，作为可选的替代方案。

## 当前状态

- 桌面：Niri（Wayland 可滚动平铺窗口管理器）
- 桌面 Shell：Noctalia，由 Niri 的 `spawn-at-startup` 启动
- 显示管理器：Noctalia Greeter（`services.displayManager.noctalia-greeter`）
- 默认会话目标：
  ```nix
  services.displayManager.defaultSession = "niri";
  ```
  `defaultSession` 供 NixOS 自动登录/会话校验使用；Noctalia Greeter 的默认会话
  也在 `hosts/e490/default.nix` 设为 `Niri`，并会记住上次选择。
- 系统开关在 `hosts/e490/default.nix`：
  ```nix
  services.displayManager.noctalia-greeter.enable = true;
  modules.desktop.niri.enable = true;
  ```
  Niri 系统会话实现：`modules/nixos/desktop/niri.nix`；Noctalia Greeter 直接使用
  NixOS 官方选项，配置了键盘布局 `us`、光标主题和 `passwordlessSyncUsers = ["drinkto"]`。
- 用户开关在 `users/drinkto/default.nix`：
  `modules.home.desktop.niri.enable = true;`
  以及 `programs.noctalia.enable = true;`。
  Noctalia 的 Polkit 认证代理和 Greeter 自动同步（`shell.greeter_sync.auto_sync`）
  也在该入口声明。
- Niri KDL 配置源：`modules/home/desktop/niri.nix` → Home Manager 生成
  `~/.config/niri/config.kdl`。

## 组成与文件

```text
hosts/e490/drinkto.nix              内屏输出和缩放
modules/home/desktop/niri.nix       Niri KDL 配置、Noctalia/DMS 启动和键位
~/.config/niri/config.kdl           Home Manager 生成的实际配置
~/.config/noctalia/config.toml      Noctalia 声明式配置（Home Manager 管理）
modules/nixos/desktop/{niri,dms-greeter}.nix Niri 系统开关 / 可选 DMS Greeter
hosts/e490/default.nix              Noctalia Greeter 和 UPower 配置
users/drinkto/default.nix           Noctalia/DMS/Niri 模块开关
modules/home/base/appearance.nix    通用 GTK/光标外观（theme.nix）
```

Noctalia 由 Niri 的 `spawn-at-startup` 启动，没有单独的 systemd 用户服务。
Niri 25.08+ 会自动集成 `PATH` 中的 `xwayland-satellite`，所以配置里不需要
手写 `DISPLAY` 或手动启动 XWayland；Steam 和旧 X11 应用会按需启动它。

`programs.niri.useNautilus = false` 表示不安装 Nautilus，文件选择器走
`xdg-desktop-portal-gtk`；Niri 模块同时提供 `xdg-desktop-portal-gnome` 用于
屏幕录制等集成。

Noctalia Greeter 需要 `accountsservice` 和 Polkit 来显示头像及处理权限，相关服务
由 NixOS 模块和 Niri 提供；UPower 在主机入口启用，供 Noctalia 的电池/电源面板使用。

## 构建与登录

```bash
nixos-rebuild build --flake .#e490
# 仅在构建成功且用户确认后执行切换
sudo nixos-rebuild switch --flake .#e490
```

首次从 DMS Greeter 切换过来时，`nixos-rebuild switch` 不会自动重启
`display-manager.service`；建议重启系统（或从 TTY 执行
`sudo systemctl restart display-manager.service`）。重启后在 Noctalia Greeter
登录 **Niri**。

验证 Niri 配置和 Noctalia 配置：

```bash
niri validate -c ~/.config/niri/config.kdl
noctalia config validate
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

这些键位来自 `modules/home/desktop/niri.nix`。当前默认启用 Noctalia；切回 DMS 时，
启动器和电源/通知/剪贴板/锁屏键位会自动改用 DMS 的 IPC。

### 启动与 Noctalia

| 快捷键 | 行动 |
| :--- | :--- |
| `Win+Enter` | Ghostty |
| `Win+Shift+Enter` | Kitty |
| `Win+D` | Noctalia 启动器 |
| `Win+Space` | Noctalia 启动器备用 |
| `Win+S` | Noctalia 控制中心 |
| `Win+Shift+Comma` | Noctalia 设置 |
| `Win+X` | Noctalia 电源/会话菜单 |
| `Win+N` | Noctalia 通知中心 |
| `Win+Alt+V` | Noctalia 剪贴板 |
| `Super+Alt+L` | Noctalia 锁屏 |
| `Alt+Tab` / `Alt+Shift+Tab` | Noctalia 窗口切换器 |

音量、麦克风静音和亮度快捷键由 Noctalia IPC 处理（带 OSD）；未启用 Noctalia 时
回退到 Niri 直接调用 `wpctl`。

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

## Noctalia

Noctalia 提供：

- 顶栏和系统托盘
- 启动器、控制中心
- 通知中心、Do Not Disturb
- 电源/会话菜单、锁屏
- 剪贴板历史
- 壁纸、主题和设置窗口
- 音量/亮度 OSD、Polkit 认证代理

检查 Noctalia：

```bash
pgrep -af noctalia
noctalia msg panel-toggle launcher
noctalia config validate
journalctl --user -b | grep -i -E 'niri|noctalia'
tail -n 50 ~/.cache/noctalia/noctalia.log
```

如果 Noctalia 没启动，先在终端运行：

```bash
noctalia
```

能启动说明包正常，再检查 Niri 的 `spawn-at-startup` 和会话环境。

Noctalia 的一些设置会被图形界面写入 `~/.local/state/noctalia/settings.toml`；
该文件优先级高于 Home Manager 生成的 `~/.config/noctalia/config.toml`。要恢复
声明式配置，检查并移除冲突的 state 设置后重启 Noctalia。

### 保留 DMS 选项

DMS 和 DMS Greeter 默认关闭，但 flake 输入、Home Manager 模块和
`modules/nixos/desktop/dms-greeter.nix` 仍然保留。需要切回 DMS 时：

1. 在 `users/drinkto/default.nix` 交换两个 Shell 开关：
   ```nix
   programs.noctalia.enable = false;
   programs.dank-material-shell.enable = true;
   ```
2. 在 `hosts/e490/default.nix` 关闭 Noctalia Greeter 并启用 DMS Greeter：
   ```nix
   services.displayManager.noctalia-greeter.enable = false;
   modules.desktop.dms-greeter.enable = true;
   ```
3. 重新执行 `nix flake check`、build，确认后 switch。

Noctalia 与 DMS 只能启用一个；Noctalia Greeter 与 DMS Greeter 也只能启用一个。
Niri/Hyprland 配置会根据当前启用的 Shell 自动生成启动命令和快捷键。

DMS 检查：

```bash
pgrep -af dms
dms ipc call spotlight toggle
journalctl --user -b | grep -i -E 'niri|dms|quickshell'
```

DMS 由 `inputs.dms.homeModules.dank-material-shell` 和 `programs.dank-material-shell`
管理；DMS Greeter 使用 `inputs.dank-greeter` 和 `modules/nixos/desktop/dms-greeter.nix`。
固定 revision 的原因和复查条件见[兼容记录](../WORKAROUNDS.md) WA-001、WA-007。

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
2. 在 Noctalia Greeter 选择目标会话，或按 `Ctrl+Alt+F2` 进 TTY 修改配置；
3. 在 `hosts/e490/default.nix` 设置 `modules.desktop.niri.enable = false;`，
   按[桌面开关对照](README.md)选择目标会话。
4. 在 `users/drinkto/default.nix` 设置 `modules.home.desktop.niri.enable = false;`
   （以及目标桌面的用户模块开关 / Noctalia 或 DMS 开关）；
5. 设置 `services.displayManager.defaultSession`，重新 `nix flake check`、build/switch。

Niri/Noctalia 的用户数据不会自动删除。Niri 与 GNOME/KDE/Hyprland 不要同时作为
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
旧 GDM/会话仍占用 VT/DRM，新的 greetd/Noctalia Greeter 启动失败。处理方式：重启系统，
或从 TTY 执行 `sudo systemctl restart display-manager.service` 后重新登录。

### X11 应用无法启动

Niri 通过 `xwayland-satellite` 支持 XWayland。确认系统包里有
`xwayland-satellite`，并查看 Niri 日志是否出现 X11 socket：

```bash
command -v xwayland-satellite
journalctl --user-unit=niri -b | grep -i -E 'X11|xwayland'
```

### `Win+D` 没反应

```bash
pgrep -af noctalia
noctalia msg panel-toggle launcher
```

如果第二条命令能打开启动器，检查 Niri 配置是否被覆盖。若当前启用的是 DMS，
则用 `pgrep -af dms` 和 `dms ipc call spotlight toggle` 排查。

### Noctalia 依赖

Niri 的 `spawn-at-startup` 使用 Noctalia 包路径；需要启用
`users/drinkto/default.nix` 中的 `programs.noctalia.enable`（Home Manager 官方模块）。
如果两个 Shell 同时启用，Niri/Hyprland 模块的断言会阻止构建。

### Noctalia Greeter 登录界面

默认登录界面由 `hosts/e490/default.nix` 的
`services.displayManager.noctalia-greeter` 配置；它启用 `greetd`、Polkit 和
AccountsService，并将 greeter 默认会话设为 `Niri`。检查状态：

```bash
systemctl status greetd --no-pager
journalctl -b -u greetd --no-pager
ls -l /var/lib/noctalia-greeter/
```

登录界面的配置位于 `/var/lib/noctalia-greeter/greeter.toml`，同步的主题、壁纸、
布局和最近会话位于同目录的 `sync.toml`。在 Noctalia 的
**设置 → 锁屏 → Noctalia Greeter** 可以执行 **Sync Now**；当前已启用自动同步，
修改壁纸、配色、主题模式或字体后会自动更新登录界面。`drinkto` 在
`passwordlessSyncUsers` 中，因此同步不需要输入管理员密码。
