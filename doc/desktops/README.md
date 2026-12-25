# 桌面开关对照

在[主机入口](../../hosts/e490/default.nix)选系统会话，在[用户入口](../../users/drinkto/default.nix)选个人配置。默认是 Niri 和 DMS，另有 Steam 会话。登录界面由 [DMS Greeter](../../modules/nixos/desktop/dms-greeter.nix) 提供，登录界面使用的合成器和登录后的桌面可以不同。

| 会话 | 主机选项 | 用户选项 | 会话名 |
| --- | --- | --- | --- |
| [Niri](niri.md) | `modules.desktop.niri.enable` | `modules.home.desktop.niri.enable` 和 DMS | `niri` |
| [GNOME](gnome.md) | `services.desktopManager.gnome.enable` | `programs.gnome-shell.enable` 管理扩展 | `gnome` |
| [Plasma](kde.md) | `services.desktopManager.plasma6.enable` | 用系统设置管理 | `plasma` |
| [Hyprland](hyprland.md) | `programs.hyprland.enable`、`programs.hyprland.withUWSM` | `modules.home.desktop.hyprland.enable` 和 DMS | `hyprland` 或 `hyprland-uwsm` |
| [Steam](steam.md) | `modules.gaming.steam.enable` | 沿用 Steam 个人数据 | `steam` |

[桌面公共配置](../../modules/nixos/desktop/default.nix) 装入音频、字体、Xorg 输入和浏览器。Niri 的输出及缩放在 [E490 用户配置](../../hosts/e490/drinkto.nix)，键位在 [Niri 模块](../../modules/home/desktop/niri.nix)。DMS 的用户开关为 `programs.dank-material-shell.enable`。

## 切换流程

1. 在现有配置中修改选项，避免对同一属性赋值两次。切换到 GNOME 时关闭系统和用户两处 Niri。使用 Niri 或 Hyprland 快捷键时保留 DMS。
2. 在主机入口设置 `services.displayManager.defaultSession`，按下列命令核对会话名和构建结果。只在 Niri 用户配置启用时检查生成的 KDL。
3. 完成构建、经用户确认后，按[升级手册](../UPGRADE.md)应用。注销后选择目标会话。Greeter 会记住上次选择。

```bash
nix eval --json .#nixosConfigurations.e490.config.services.displayManager.sessionData.sessionNames
nix flake check --show-trace
nixos-rebuild build --flake .#e490
```

> **切换显示管理器（GDM ↔ DMS Greeter ↔ SDDM）时**：`nixos-rebuild switch` 不会自动
> 重启正在运行的 `display-manager.service`，旧会话和新的 greetd 可能争用 VT/DRM，
> 导致注销后停在 TTY1 控制台而没有登录界面。切换 DM 后请重启系统，或从 TTY 执行
> `sudo systemctl restart display-manager.service`，再用
> `systemctl status display-manager --no-pager` 确认指向预期服务。

Niri + DMS 和 Steam 默认启用，不需要额外操作。

## 通用回滚

- 恢复 `hosts/e490/default.nix`、`users/drinkto/default.nix` 的开关；
- 恢复 `services.displayManager.defaultSession = "niri"`；
- 重新 build/switch；
- 如果桌面无法登录，可在 DMS Greeter 选择 Steam（临时可用会话），或按
  `Ctrl+Alt+F2` 进 TTY 修复配置。

## 相关文档

- [Niri + DMS](niri.md)
- [GNOME](gnome.md)
- [KDE Plasma](kde.md)
- [Hyprland](hyprland.md)
- [Steam gamescope](steam.md)
- 全局维护：[../MAINTENANCE.md](../MAINTENANCE.md)
- 升级手册：[../UPGRADE.md](../UPGRADE.md)
- 架构规则：[../ARCHITECTURE.md](../ARCHITECTURE.md)
