# KDE Plasma（可选）

KDE Plasma 当前**默认关闭**。默认桌面是 Niri + Noctalia；Noctalia Greeter 作为显示管理器，
默认会话指向 Niri。KDE 通过 `services.desktopManager.plasma6.enable` 开关启用。

## 当前状态

- 桌面：KDE Plasma 6（可选）
- 显示管理器：Noctalia Greeter（greetd + noctalia-greeter；DMS Greeter 可选）
- 默认会话：Niri（`defaultSession = "niri"`）
- KDE 通过主机入口的官方选项 `services.desktopManager.plasma6.enable` 启用，默认关闭
- KDE 与 Steam 都可以在 Noctalia Greeter 选择；当前只默认启用 Niri + Steam

## 启用 KDE

编辑 `hosts/e490/default.nix`：

1. 关闭 Niri 并启用 KDE：
   ```nix
   modules.desktop.niri.enable = false;
   services.desktopManager.plasma6.enable = true;
   ```
2. 把默认会话改为：
   ```nix
   services.displayManager.defaultSession = "plasma";
   ```

编辑 `users/drinkto/default.nix`，关闭 Niri 用户模块和 Noctalia：

```nix
modules.home.desktop.niri.enable = false;
programs.noctalia.enable = false;
```

然后构建并切换：

```bash
nixos-rebuild build --flake .#e490
# 仅在构建成功且用户确认后执行切换
sudo nixos-rebuild switch --flake .#e490
```

注销，在 Noctalia Greeter 选择 **Plasma**。

> 不建议同时启用 KDE 和 GNOME。两者会争抢 SSH askpass/portal；
> 同时启用多个桌面时也会增加 portal、keyring 和闭包冲突。

### 可选：KDE 使用 SDDM

Noctalia Greeter 可以启动 Plasma，因此不需要为了 KDE 切换显示管理器。如果确实想用
SDDM 的主题/登录界面：

```nix
# hosts/e490/default.nix
services.displayManager.noctalia-greeter.enable = false;
services.displayManager.sddm.enable = true;
services.displayManager.defaultSession = "plasma";
```

两个显示管理器只能启用一个；如果启用了可选的 DMS Greeter，也要同时关闭
`modules.desktop.dms-greeter.enable`（模块内已有互斥断言）。

## 相关配置

```text
modules/nixos/desktop/             Niri / 可选 DMS Greeter / libinput
modules/nixos/desktop/audio.nix       PipeWire
modules/nixos/input/fcitx5.nix     fcitx5 + Rime
modules/home/desktop/niri.nix      Niri + Noctalia/DMS 用户配置
hosts/e490/default.nix             系统功能开关
```

KDE 运行时设置由 KDE 自己保存：

```text
~/.config/kcminputrc        鼠标/触摸板
~/.config/kwinrc            KWin
~/.config/kdeglobals        主题/字体
```

这些不是 NixOS 声明式配置；修改 Nix 不会覆盖当前 KDE 会话里的 KCM 设置。

## X11 / Wayland

`services.xserver.enable = true` 仍然保留，主要用于 XWayland 和需要 X11 的兼容
应用。登录时如果会话列表显示 X11 选项，可以用 **Plasma (X11)** 做兼容性排查；
日常使用 Wayland。

## 输入设备

`modules/nixos/desktop/libinput.nix` 的 `services.libinput` 是 X11/Xorg 的兜底配置。
KDE Wayland 下实际由 KDE 系统设置管理：

```text
系统设置 → 输入设备 → 鼠标和触摸板
```

Niri 默认会话下则使用 `modules/home/desktop/niri.nix` 的输入配置。

## 关闭 KDE

1. 注销到 Noctalia Greeter；
2. 选择 Niri 或 Steam；
3. 在 `hosts/e490/default.nix` 设置 `services.desktopManager.plasma6.enable = false;`，
   恢复 `modules.desktop.niri.enable = true;` 和 `defaultSession = "niri"`；
4. 在 `users/drinkto/default.nix` 恢复 `modules.home.desktop.niri.enable = true;`
   和 `programs.noctalia.enable = true;`（或改用 DMS 开关）；
5. 重新 build/switch。

KDE 用户数据不会自动删除。

## 故障排查

```bash
echo "$XDG_SESSION_TYPE"
echo "$XDG_CURRENT_DESKTOP"
journalctl -b -u display-manager --no-pager
journalctl --user -b | grep -i -E 'kwin|plasma|greetd'
cat ~/.config/kcminputrc
```

如果 KDE 登录失败，在 Noctalia Greeter 选择 Niri/Steam，或按 `Ctrl+Alt+F2` 进 TTY 修复。
