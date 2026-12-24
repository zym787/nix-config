# 桌面配置总览

本目录按桌面分别记录 **Niri、GNOME、KDE、Hyprland 和 Steam** 的启用方式、
配置位置与注意事项。

## 当前默认状态

| 会话 | 默认 | 说明 |
| :--- | :---: | :--- |
| **Niri + DMS** | ✅ | 默认桌面，GDM 登录；Niri 负责窗口管理，DMS 提供 bar/启动器/通知 |
| **Steam** | ✅ | gamescope + Steam Big Picture 游戏会话 |
| GNOME | ⬜ | 注释开关，需要时手动启用并导入 `common/home/gnome.nix` |
| KDE Plasma | ⬜ | 注释开关，需要时手动启用 |
| Hyprland | ⬜ | 注释开关，需要时手动启用 |

显示管理器继续使用 **GDM**；默认会话为 **Niri**，Steam 作为第二个会话保留。

```nix
# common/nixos/desktop.nix
services.displayManager.gdm.enable = true;
services.displayManager.sddm.enable = false;
services.displayManager.defaultSession = "niri";
programs.niri.enable = true;
programs.niri.useNautilus = false;
```

当前**没有**运行时“一键切换”脚本。切换方式是修改 Nix 配置注释开关，
然后手动 build/switch。切换不同桌面时注意：

- 可选桌面和 Niri 不要同时作为默认桌面；
- 退出 Niri 前先注销；
- 不要在同一个用户会话里同时启动多个 compositor；
- DMS 由 `users/drinkto/niri.nix` 的 `spawn-at-startup` 启动。

```bash
sudo nixos-rebuild build --flake .#e490
sudo nixos-rebuild switch --flake .#e490
```

注销后在 GDM 会话菜单选择目标桌面。

## 配置入口

| 配置 | 位置 |
| :--- | :--- |
| Niri / GDM / 输入设备 | `common/nixos/desktop.nix` |
| Niri 键位/DMS 启动 | `users/drinkto/niri.nix` |
| DMS 模块与开关 | `users/drinkto/default.nix`、`flake.nix` 的 `dms` input |
| 通用 GTK/光标外观 | `common/home/appearance.nix` |
| GNOME 可选开关 | `common/nixos/desktop.nix` + `users/drinkto/default.nix` 的 `gnome.nix` import |
| GNOME 外观 / Shell 扩展 | `common/home/gnome.nix`（仅在启用 GNOME 时导入） |
| KDE 可选开关 | `common/nixos/desktop.nix` + 关闭 Niri |
| Hyprland 可选开关 | `common/nixos/desktop.nix` + `users/drinkto/default.nix` |
| Steam 游戏会话 | `common/nixos/gaming.nix` |
| Zsh/Starship | `common/home/shell.nix` |
| Flatpak / AppImage | `common/nixos/flatpak.nix`、`common/nixos/appimage.nix` |
| Obsidian AppImage | `users/drinkto/obsidian-appimage.nix` |

## 切换桌面通用流程

1. 打开 `common/nixos/desktop.nix`。
2. 关闭当前 Niri（`programs.niri.enable = false`），取消目标桌面注释块。
3. 到 `users/drinkto/default.nix`：
   - 注释 `inputs.dms.homeModules.dank-material-shell`、`./niri.nix` 和
     `programs.dank-material-shell` 块（如果目标桌面不需要 DMS）；
   - 如需 GNOME，取消 `../../common/home/gnome.nix` 的注释；
   - 如需 Hyprland，取消 `./hyprland.nix` 的注释，DMS 仍可复用。
4. 把 `services.displayManager.defaultSession` 改为目标会话名。
5. 执行：
   ```bash
   sudo nixos-rebuild build --flake .#e490
   sudo nixos-rebuild switch --flake .#e490
   ```
6. 注销，在 GDM 会话菜单中选择桌面。

Niri + DMS 和 Steam 默认启用，不需要额外操作。

## 通用回滚

- 恢复 `programs.niri.enable = true`、DMS/niri imports 和
  `defaultSession = "niri"`；
- 注释掉其他桌面块，重新 build/switch；
- 不会删除已有用户数据；
- 如果桌面无法登录，可在 GDM 选择 Steam（临时可用会话），或按
  `Ctrl+Alt+F2` 进 TTY 修复配置。

## 相关文档

- [Niri + DMS](niri.md)
- [GNOME](gnome.md)
- [KDE Plasma](kde.md)
- [Hyprland](hyprland.md)
- [Steam gamescope](steam.md)
- 全局维护：[../MAINTENANCE.md](../MAINTENANCE.md)
- 架构规则：[../ARCHITECTURE.md](../ARCHITECTURE.md)
