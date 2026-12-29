# 桌面开关对照

在[主机入口](../../hosts/e490/default.nix)选系统会话，在[用户入口](../../users/drinkto/default.nix)选个人配置。默认是 Niri + Noctalia，另有 Steam 会话。登录界面由 NixOS 官方 `services.displayManager.noctalia-greeter` 提供，登录界面使用的合成器和登录后的桌面可以不同。

| 会话 | 主机选项 | 用户选项 | 会话名 |
| --- | --- | --- | --- |
| [Niri](niri.md) | `modules.desktop.niri.enable` | `modules.home.desktop.niri.enable` + Noctalia（默认）或 DMS | `niri` |
| [GNOME](gnome.md) | `services.desktopManager.gnome.enable` | `programs.gnome-shell.enable` 管理扩展 | `gnome` |
| [Plasma](kde.md) | `services.desktopManager.plasma6.enable` | 用系统设置管理 | `plasma` |
| [Hyprland](hyprland.md) | `programs.hyprland.enable`、`programs.hyprland.withUWSM` | `modules.home.desktop.hyprland.enable` + Noctalia（默认）或 DMS | `hyprland` 或 `hyprland-uwsm` |
| [Steam](steam.md) | `modules.gaming.steam.enable` | 沿用 Steam 个人数据 | `steam` |

[桌面公共配置](../../modules/nixos/desktop/default.nix) 装入音频、字体、Xorg 输入和浏览器。Niri 的输出及缩放在 [E490 用户配置](../../hosts/e490/drinkto.nix)，键位在 [Niri 模块](../../modules/home/desktop/niri.nix)。默认 Shell 的用户开关为 `programs.noctalia.enable`；DMS 作为可选替代，开关为 `programs.dank-material-shell.enable`，两者只能启用一个。

## 切换流程

1. 在现有配置中修改选项，避免对同一属性赋值两次。切换到 GNOME 时关闭系统和用户两处 Niri，并关闭默认 Noctalia；使用 Niri 或 Hyprland 快捷键时保留一个 Shell（Noctalia 或 DMS）。
2. 在主机入口设置 `services.displayManager.defaultSession`，按下列命令核对会话名和构建结果。只在 Niri 用户配置启用时检查生成的 KDL。
3. 完成构建、经用户确认后，按[升级手册](../UPGRADE.md)应用。注销后选择目标会话。Greeter 会记住上次选择。

```bash
nix eval --json .#nixosConfigurations.e490.config.services.displayManager.sessionData.sessionNames
nix flake check --show-trace
nixos-rebuild build --flake .#e490
```

> **切换显示管理器（GDM ↔ Noctalia Greeter ↔ DMS Greeter ↔ SDDM）时**：`nixos-rebuild switch` 不会自动
> 重启正在运行的 `display-manager.service`，旧会话和新的 greetd 可能争用 VT/DRM，
> 导致注销后停在 TTY1 控制台而没有登录界面。切换 DM 后请重启系统，或从 TTY 执行
> `sudo systemctl restart display-manager.service`，再用
> `systemctl status display-manager --no-pager` 确认指向预期服务。

Niri + Noctalia 和 Steam 默认启用，不需要额外操作。

## 切回 DMS（可选）

DMS 和 DMS Greeter 保留为可选方案，默认关闭。切换时两个开关分别互斥：

```nix
# users/drinkto/default.nix
programs.noctalia.enable = false;
programs.dank-material-shell.enable = true;
```

```nix
# hosts/e490/default.nix
services.displayManager.noctalia-greeter.enable = false;
modules.desktop.dms-greeter.enable = true;
```

保留 `programs.dms-greeter.configHome = "/home/drinkto";`。Niri/Hyprland 模块会按当前
启用的 Shell 自动生成启动命令和键位。Noctalia 与 DMS 不要同时启用；切回后按[切换流程](#切换流程)
重新验证并切换。

## 通用回滚

- 恢复 `hosts/e490/default.nix`、`users/drinkto/default.nix` 的开关；
- 恢复 `services.displayManager.defaultSession = "niri"`；
- 重新 build/switch；切换显示管理器后重启系统；
- 如果桌面无法登录，可在 Noctalia Greeter 选择 Steam（临时可用会话），或按
  `Ctrl+Alt+F2` 进 TTY 修复配置。

## 相关文档

- [Niri + Noctalia](niri.md)
- [GNOME](gnome.md)
- [KDE Plasma](kde.md)
- [Hyprland](hyprland.md)
- [Steam gamescope](steam.md)
- 全局维护：[../MAINTENANCE.md](../MAINTENANCE.md)
- 升级手册：[../UPGRADE.md](../UPGRADE.md)
- 架构规则：[../ARCHITECTURE.md](../ARCHITECTURE.md)
