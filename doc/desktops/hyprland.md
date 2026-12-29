# Hyprland（可选）

Hyprland 是可选桌面，默认关闭。默认桌面是 Niri + Noctalia；配置在
`modules/home/desktop/hyprland.nix`，使用当前启用的桌面 Shell（默认 Noctalia，
DMS 保留为可选）作为启动器/通知/电源菜单。

## 启用

在 [主机入口](../../hosts/e490/default.nix) 增加一个 Hyprland 会话，保留 Niri 作为默认桌面。

```nix
programs.hyprland = {
  enable = true;
  withUWSM = true;
};
```

在 [用户入口](../../users/drinkto/default.nix) 启用 `modules.home.desktop.hyprland.enable = true;`，
保留默认 Noctalia（或按[桌面总览](README.md#切回-dms可选)切换到 DMS）。按[切换流程](README.md)
验证，确认后应用并注销。可用会话名为 `hyprland` 和 `hyprland-uwsm`。

要替换 Niri，关闭系统和用户两处 Niri 开关，同时设置 `services.displayManager.defaultSession = "hyprland";`。切回时恢复默认会话。

## 当前键位

来自 `modules/home/desktop/hyprland.nix`（当前默认 Noctalia；切回 DMS 时对应键位自动改用 DMS IPC）：

| 快捷键 | 行动 |
| :--- | :--- |
| `Win+Enter` | Ghostty |
| `Win+Shift+Enter` | Kitty |
| `Win+D` | Noctalia 启动器 |
| `Win+Space` | Noctalia 启动器备用 |
| `Win+S` | Noctalia 控制中心 |
| `Win+Q` | 关闭窗口 |
| `Win+M` | 退出 Hyprland |
| `Win+V` | 浮动/平铺 |
| `Win+F` | 全屏 |
| `Win+Shift+F` | 全屏（模式 1） |
| `Win+方向键` | 聚焦窗口 |
| `Win+Shift+方向键` | 移动窗口 |
| `Win+1..5` | 工作区 1–5 |
| `Win+Shift+1..5` | 移动窗口到工作区 |
| `Win+X` | Noctalia 电源/会话菜单 |
| `Win+N` | Noctalia 通知中心 |
| `Win+Alt+V` | Noctalia 剪贴板 |

## 配置结构

```text
modules/home/desktop/hyprland.nix          Hyprland 配置源
~/.config/hypr/hyprland.conf        Home Manager 生成的实际配置
hosts/e490/default.nix    Hyprland 系统开关
users/drinkto/default.nix            用户层开关（modules.home.desktop.*）
```

Hyprland 用 `exec-once` 启动当前 Shell，生成时会把 Noctalia 或 DMS 换成绝对路径
（默认是 `exec-once = noctalia`，切回 DMS 时为 `exec-once = dms run`）。

## 验证

启用后可以在 TTY 或当前会话验证配置：

```bash
hyprland --verify-config -c ~/.config/hypr/hyprland.conf
```

查看日志：

```bash
journalctl --user -b | grep -i -E 'hyprland|noctalia|dms|portal'
```

## 关闭

注销到 Noctalia Greeter，选择 Niri，然后把以下开关设为 `false`：

- `hosts/e490/default.nix` 中 `programs.hyprland.enable = false;`（恢复 Niri 时同时恢复 Niri 开关）；
- `users/drinkto/default.nix` 中 `modules.home.desktop.hyprland.enable = false;`。

Noctalia/DMS 配置保留给 Niri 使用。重新 build/switch。Hyprland 用户数据不会自动删除。

## 注意

- 不要同时启动 Hyprland 和 Niri/GNOME/KDE 会话；一次只运行一个 compositor。
- Hyprland 的 `withUWSM = true` 依赖系统 UWSM/systemd 集成。
- 不要同时启用 `programs.noctalia` 和 `programs.dank-material-shell`；构建断言会阻止
  同时启动两个桌面 Shell。
- 如果 Shell 没启动，可先在终端运行 `noctalia`（或启用 DMS 时运行 `dms run`）排查；
  构建时用户入口必须启用当前选择的 Shell。
- Hyprland 与 Niri 共用当前 Shell 时，一次只运行一个 compositor；两者可以同时存在于
  Noctalia Greeter 会话列表，注销后切换即可。
