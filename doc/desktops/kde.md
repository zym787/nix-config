# KDE Plasma（可选）

KDE Plasma 当前**默认关闭**。默认桌面是 Niri + DMS；GDM 作为显示管理器，
默认会话指向 Niri。KDE 仅作为注释开关保留。

## 当前状态

- 桌面：KDE Plasma 6（可选）
- 显示管理器：GDM
- 默认会话：Niri（`defaultSession = "niri"`）
- KDE 系统级开关在 `common/nixos/desktop.nix` 中注释
- KDE 与 Steam 都可以在 GDM 选择；当前只默认启用 Niri + Steam

## 启用 KDE

编辑 `common/nixos/desktop.nix`：

1. 关闭 Niri：
   ```nix
   # programs.niri.enable = true;
   # programs.niri.useNautilus = false;
   ```
2. 取消 KDE 注释：
   ```nix
   services.desktopManager.plasma6.enable = true;
   ```
3. 把默认会话改为：
   ```nix
   services.displayManager.defaultSession = "plasma";
   ```

编辑 `users/drinkto/default.nix`，如果当前启用了 Niri + DMS，切换到 KDE 时
建议注释掉 Niri/DMS 相关模块：

```nix
# inputs.dms.homeModules.dank-material-shell
# ./niri.nix
```

```nix
# programs.dank-material-shell = {
#   enable = true;
#   ...
# };
```

然后构建并切换：

```bash
sudo nixos-rebuild build --flake .#e490
sudo nixos-rebuild switch --flake .#e490
```

注销，在 GDM 选择 **Plasma**。

> 不建议同时启用 KDE 和 GNOME。两者会争抢 SSH askpass/portal；
> 同时启用多个桌面时也会增加 portal、keyring 和闭包冲突。

### 可选：KDE 使用 SDDM

GDM 可以启动 Plasma，因此不需要为了 KDE 切换显示管理器。如果确实想用
SDDM 的主题/登录界面：

```nix
services.displayManager.gdm.enable = false;
services.displayManager.sddm.enable = true;
services.displayManager.defaultSession = "plasma";
```

两个显示管理器只能启用一个。

## 相关配置

```text
common/nixos/desktop.nix     GDM / Niri / KDE 开关 / libinput
common/nixos/audio.nix       PipeWire
common/nixos/ime.nix         fcitx5 + Rime
users/drinkto/niri.nix       Niri + DMS 配置
users/drinkto/default.nix    用户级配置
```

KDE 运行时设置由 KDE 自己保存：

```text
~/.config/kcminputrc        鼠标/触摸板
~/.config/kwinrc            KWin
~/.config/kdeglobals        主题/字体
```

这些不是 NixOS 声明式配置；修改 Nix 不会覆盖当前 KDE 会话里的 KCM 设置。

## X11 / Wayland

`services.xserver.enable = true` 仍然保留，主要用于 GDM/XWayland 和需要 X11
的兼容应用。登录时如果 GDM 显示 X11 选项，可以用 **Plasma (X11)** 做兼容性
排查；日常使用 Wayland。

## 输入设备

`common/nixos/desktop.nix` 的 `services.libinput` 是 X11/Xorg 的兜底配置。
KDE Wayland 下实际由 KDE 系统设置管理：

```text
系统设置 → 输入设备 → 鼠标和触摸板
```

Niri 默认会话下则使用 `users/drinkto/niri.nix` 的输入配置。

## 关闭 KDE

1. 注销到 GDM；
2. 选择 Niri 或 Steam；
3. 注释 `services.desktopManager.plasma6.enable`；
4. 恢复 `programs.niri.enable = true`、`programs.niri.useNautilus = false` 和
   `defaultSession = "niri"`；
5. 在 `users/drinkto/default.nix` 恢复 DMS/niri imports 和
   `programs.dank-material-shell`；
6. 重新 build/switch。

KDE 用户数据不会自动删除。

## 故障排查

```bash
echo "$XDG_SESSION_TYPE"
echo "$XDG_CURRENT_DESKTOP"
journalctl -b -u display-manager --no-pager
journalctl --user -b | grep -i -E 'kwin|plasma|gdm'
cat ~/.config/kcminputrc
```

如果 KDE 登录失败，GDM 选择 Niri/Steam，或按 `Ctrl+Alt+F2` 进 TTY 修复。
