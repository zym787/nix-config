# Hyprland（可选）

Hyprland 是可选桌面，默认关闭。默认桌面是 Niri + DMS；配置在
`modules/home/desktop/hyprland.nix`，使用 DMS 作为启动器/通知/电源菜单。

## 启用

### 1. 系统级开关

编辑 `hosts/e490/default.nix`：

```nix
modules.desktop.niri.enable = false;      # 如果切到 Hyprland 为默认桌面
modules.desktop.hyprland.enable = true;
```

实现位于 `modules/nixos/desktop/hyprland.nix`。

如果只是临时增加一个 Hyprland 会话，可以保留 Niri 的系统开关；一次只运行一个
compositor。

### 2. Home Manager 开关

在 `users/drinkto/default.nix` 中启用：

```nix
modules.home.desktop.niri.enable = false;  # 如果不再需要 Niri 用户配置
modules.home.desktop.hyprland.enable = true;
```

DMS 已由默认配置启用（`programs.dank-material-shell.enable = true;`），Hyprland
配置复用同一份 DMS。

### 3. 构建和登录

```bash
sudo nixos-rebuild build --flake .#e490
sudo nixos-rebuild switch --flake .#e490
```

注销，在 DMS Greeter 选择 **Hyprland**。默认会话仍是 Niri；如果想让 Hyprland
默认登录：

```nix
services.displayManager.defaultSession = "hyprland";
```

## 当前键位

来自 `modules/home/desktop/hyprland.nix`：

| 快捷键 | 行动 |
| :--- | :--- |
| `Win+Enter` | Ghostty |
| `Win+Shift+Enter` | Kitty |
| `Win+D` | DMS 启动器 |
| `Win+Q` | 关闭窗口 |
| `Win+M` | 退出 Hyprland |
| `Win+V` | 浮动/平铺 |
| `Win+F` | 全屏 |
| `Win+Shift+F` | 全屏（模式 1） |
| `Win+方向键` | 聚焦窗口 |
| `Win+Shift+方向键` | 移动窗口 |
| `Win+1..5` | 工作区 1–5 |
| `Win+Shift+1..5` | 移动窗口到工作区 |
| `Win+X` | DMS 电源菜单 |
| `Win+N` | DMS 通知 |
| `Win+Alt+V` | DMS 剪贴板 |

## 配置结构

```text
modules/home/desktop/hyprland.nix          Hyprland 配置源
~/.config/hypr/hyprland.conf        Home Manager 生成的实际配置
modules/nixos/desktop/hyprland.nix    Hyprland 系统开关
users/drinkto/default.nix            用户层开关（modules.home.desktop.*）
```

DMS 由 Hyprland 的 `exec-once` 启动：

```text
exec-once = /nix/store/.../bin/dms run
```

## 验证

启用后可以在 TTY 或当前会话验证配置：

```bash
hyprland --verify-config -c ~/.config/hypr/hyprland.conf
```

查看日志：

```bash
journalctl --user -b | grep -i -E 'hyprland|dms|portal'
```

## 关闭

注销到 DMS Greeter，选择 Niri，然后把以下开关设为 `false`：

- `hosts/e490/default.nix` 中 `modules.desktop.hyprland.enable = false;`（恢复 Niri 时同时恢复 Niri 开关）；
- `users/drinkto/default.nix` 中 `modules.home.desktop.hyprland.enable = false;`。

DMS 配置保留给 Niri 使用。重新 build/switch。Hyprland/DMS 用户数据不会自动删除。

## 注意

- 不要同时启动 Hyprland 和 Niri/GNOME/KDE 会话；一次只运行一个 compositor。
- Hyprland 的 `withUWSM = true` 依赖系统 UWSM/systemd 集成。
- 如果 DMS 没启动，可先运行 `dms run` 排查；构建时需要启用
  `programs.dank-material-shell`，否则 `modules/home/desktop/hyprland.nix` 会找不到
  `programs.dank-material-shell.package`。
- Hyprland 与 Niri 共用 DMS 时，一次只运行一个 compositor；两者可以同时存在于
  DMS Greeter 会话列表，注销后切换即可。
