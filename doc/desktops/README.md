# 桌面配置总览

本目录按桌面分别记录 **Niri、GNOME、KDE、Hyprland 和 Steam** 的启用方式、
配置位置与注意事项。所有桌面切换都通过 NixOS/Home Manager 的 `enable` 开关完成，
不再使用注释代码块。

## 当前默认状态

| 会话 | 默认 | 说明 |
| :--- | :---: | :--- |
| **Niri + DMS** | ✅ | 默认桌面，DMS Greeter 登录；Niri 负责窗口管理，DMS 提供 shell |
| **Steam** | ✅ | gamescope + Steam Big Picture 游戏会话 |
| GNOME | ⬜ | `modules.desktop.gnome.enable` + `modules.home.desktop.gnome.enable` |
| KDE Plasma | ⬜ | `modules.desktop.kde.enable` |
| Hyprland | ⬜ | `modules.desktop.hyprland.enable` + `modules.home.desktop.hyprland.enable` |

显示管理器：**DMS Greeter**（greetd + dux-greeter，Niri compositor）；默认会话：**Niri**；Steam 作为第二个会话保留。

系统开关在 `hosts/e490/default.nix`：

```nix
modules = {
  desktop = {
    dms-greeter.enable = true;
    niri.enable = true;
    libinput.enable = true;
  };
  gaming.steam.enable = true;
  ...
};
```

主机入口还配置 DMS Greeter 的主题同步来源：

```nix
programs.dms-greeter.configHome = "/home/drinkto";
```

用户配置在 `users/drinkto/default.nix`：

```nix
modules.home.desktop.niri.enable = true;
programs.dank-material-shell.enable = true;
```

## 配置入口

| 配置 | 位置 |
| :--- | :--- |
| Niri 系统开关 | `modules/nixos/desktop/niri.nix` |
| DMS Greeter 开关 | `modules/nixos/desktop/dms-greeter.nix` |
| DMS Greeter 输入 | `flake.nix` 的 `dank-greeter`（固定 rev，见 `doc/WORKAROUNDS.md` WA-007） |
| Niri 用户配置/键位 | `modules/home/desktop/niri.nix` |
| DMS 模块与开关 | `users/drinkto/default.nix`、`flake.nix` 的 `dms` input |
| 通用 GTK/光标外观 | `modules/home/base/appearance.nix`、`settings/theme.nix` |
| GNOME 可选开关 | `modules/nixos/desktop/gnome.nix` + `modules/home/desktop/gnome.nix` |
| KDE 可选开关 | `modules/nixos/desktop/kde.nix` |
| Hyprland 可选开关 | `modules/nixos/desktop/hyprland.nix` + `modules/home/desktop/hyprland.nix` |
| Steam 游戏会话 | `modules/nixos/gaming.nix` |
| Zsh/Starship | `modules/home/base/shell.nix` |
| Flatpak / AppImage | `modules/nixos/system/{flatpak,appimage}.nix` |
| Obsidian AppImage | `modules/home/apps/obsidian.nix` |

## 切换桌面通用流程

1. 在 `hosts/e490/default.nix` 只保留目标桌面的系统开关：
   - Niri：`modules.desktop.niri.enable = true;`
   - GNOME：`modules.desktop.niri.enable = false; modules.desktop.gnome.enable = true;`
   - KDE：`modules.desktop.niri.enable = false; modules.desktop.kde.enable = true;`
   - Hyprland：`modules.desktop.niri.enable = false; modules.desktop.hyprland.enable = true;`
2. 在 `users/drinkto/default.nix` 设置对应的 `modules.home.desktop.*.enable`，
   并在需要时启用/关闭 DMS。
3. 设置 `services.displayManager.defaultSession` 为目标会话名（`niri` / `gnome` / `plasma` / `hyprland`）。
4. 执行：
   ```bash
   nix flake check --show-trace
   nixos-rebuild build --flake .#e490
   sudo nixos-rebuild switch --flake .#e490
   ```
5. 注销，在 DMS Greeter 登录界面选择目标桌面（greeter 会记住上次选择）。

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
