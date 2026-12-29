# GNOME（可选）

GNOME 当前**默认关闭**。默认桌面是 Niri + Noctalia；默认显示管理器是 Noctalia Greeter
（greetd + noctalia-greeter），`defaultSession` 指向 Niri。GNOME 的系统开关、Home
Manager 外观/扩展配置都作为可选模块保留，需要时手动启用并 build。

## 当前状态

- 桌面：Niri + Noctalia（默认；DMS 保留为可选 Shell）
- 显示管理器：Noctalia Greeter（greetd + noctalia-greeter；DMS Greeter 可选）
- 默认会话：Niri（`services.displayManager.defaultSession = "niri"`）
- GNOME 系统模块默认关闭（`services.desktopManager.gnome.enable`，默认 `false`）；
- GNOME 用户扩展模块默认关闭（`programs.gnome-shell.enable`，默认 `false`）；
- GTK/光标外观由 `modules/home/base/appearance.nix` 和 `settings/theme.nix` 提供，
  Niri 和 GNOME 都可使用。

## 启用 GNOME

> 系统模块禁止同时启用 GNOME 和 Niri 会话。关闭 Niri 会话后仍可保留 Noctalia Greeter。

编辑 `hosts/e490/default.nix`：

1. 关闭 Niri 并启用 GNOME：
   ```nix
   modules.desktop.niri.enable = false;
   services.desktopManager.gnome.enable = true;
   ```
2. 把默认会话改为：
   ```nix
   services.displayManager.defaultSession = "gnome";
   ```
3. 保持 `services.displayManager.noctalia-greeter.enable = true`；Noctalia Greeter
   可以启动 GNOME 会话。如果确实要改用 GNOME 官方 GDM，关闭 Noctalia Greeter
   （若启用了可选的 DMS Greeter 也一并关闭）后启用官方选项：
   ```nix
   services.displayManager.noctalia-greeter.enable = false;
   services.displayManager.gdm.enable = true;
   ```
   两个显示管理器互斥，不能同时启用。

编辑 `users/drinkto/default.nix`：

1. 关闭 Niri 用户配置和 Noctalia：
   ```nix
   modules.home.desktop.niri.enable = false;
   programs.noctalia.enable = false;
   ```
2. 启用 GNOME 扩展模块：
   ```nix
   programs.gnome-shell.enable = true;
   ```
3. 构建并切换：
   ```bash
   nix flake check --show-trace
   nixos-rebuild build --flake .#e490
   # 仅在构建成功且用户确认后执行切换
   sudo nixos-rebuild switch --flake .#e490
   ```
4. 注销，在 Noctalia Greeter 选择 **GNOME**。

## 设计说明

- 默认显示管理器是 **Noctalia Greeter**（greetd + noctalia-greeter），使用自己的
  Wayland compositor；它可以从会话菜单启动 GNOME，不要求登录界面本身是 GNOME Shell；
  DMS Greeter 作为可选模块保留，默认关闭；
- 如果切换到 **GDM**（`services.displayManager.gdm.enable = true`），登录界面由
  GNOME Shell 提供，GDM 和 GNOME 会话都使用 Wayland；此时必须关闭
  `services.displayManager.noctalia-greeter.enable`（以及可选的 DMS Greeter）；
- `services.xserver.enable = true` 仍然保留，用于 XWayland 和 X11 兼容应用；
- GNOME 的 XDG Portal、GNOME Keyring、GNOME Settings Daemon 由 NixOS
  模块自动安装；
- GNOME 输入法仍使用系统的 fcitx5/Rime，不使用 IBus 作为默认输入法；
- `modules/home/base/appearance.nix` 统一设置 Adwaita 光标/图标和 GTK dark 主题。

## 光标/图标主题（灰色方块问题）

如果鼠标指针显示为灰色方块、没有箭头，通常是光标主题不存在导致的。
历史配置里可能保留过 KDE 的 Breeze 设置：

```text
dconf: org.gnome.desktop.interface cursor-theme = 'breeze_cursors'
dconf: org.gnome.desktop.interface icon-theme   = 'breeze-dark'
```

KDE 停用后这些主题不在 GNOME 会话的 `XDG_DATA_DIRS` 中，GTK/GNOME 找不到
光标文件，就会显示灰色方块或空指针。当前由 `modules/home/base/appearance.nix`
统一设置 Adwaita：

```nix
home.pointerCursor = {
  enable = true;
  name = "Adwaita";
  package = pkgs.adwaita-icon-theme;
  size = 24;
  gtk.enable = true;
  x11.enable = true;
};

gtk = {
  enable = true;
  font = { name = "Fira Code"; size = 10; };
  iconTheme = {
    name = "Adwaita";
    package = pkgs.adwaita-icon-theme;
  };
  colorScheme = "dark";
};
```

Home Manager 会写入：

- `~/.icons/Adwaita` 和 `~/.icons/default/index.theme`
- `~/.config/gtk-3.0/settings.ini`、`~/.config/gtk-4.0/settings.ini`
- dconf 的 `cursor-theme`、`cursor-size`、`icon-theme`

立即恢复：

```bash
gsettings set org.gnome.desktop.interface cursor-theme 'Adwaita'
gsettings set org.gnome.desktop.interface cursor-size 24
gsettings set org.gnome.desktop.interface icon-theme 'Adwaita'
```

检查：

```bash
gsettings get org.gnome.desktop.interface cursor-theme
gsettings get org.gnome.desktop.interface cursor-size
ls -l ~/.icons/Adwaita/cursors/default
```

如果仍然异常，确认没有其他配置把主题改回未安装的 Breeze：

```bash
dconf read /org/gnome/desktop/interface/cursor-theme
grep -n -i cursor ~/.config/gtk-3.0/settings.ini ~/.config/gtk-4.0/settings.ini
```

## GNOME Shell 扩展（可选）

GNOME 扩展只在 `programs.gnome-shell.enable = true` 时生效。
实现在 `modules/home/desktop/gnome.nix`，使用 Home Manager 的 `programs.gnome-shell`：

```nix
programs.gnome-shell = {
  enable = true;
  extensions = [
    { package = pkgs.gnome51Extensions."appindicatorsupport@rgcjonas.gmail.com"; }
    { package = pkgs.gnome51Extensions."kimpanel@kde.org"; }
  ];
};
```

Home Manager 会：

- 把扩展包安装到用户 profile；
- 写入 dconf：
  ```text
  org.gnome.shell.disable-user-extensions = false
  org.gnome.shell.enabled-extensions = [
    appindicatorsupport@rgcjonas.gmail.com
    kimpanel@kde.org
  ]
  ```

> 当前 nixpkgs 的 GNOME Shell 是 51.1，所以使用 `gnome51Extensions`。
> `gnomeExtensions` 是 GNOME 49/50/51 的联合集，升级时可能选到其他 Shell
> 版本对应的扩展；如果以后 GNOME 升级，需要同步改到对应的 `gnome5xExtensions`
> 并检查扩展 `metadata.json` 的 `shell-version`。

不要用 Extensions 应用手工启用/禁用这两个扩展：下次 Home Manager activation
会按 Nix 列表重写 `enabled-extensions`。要新增扩展，在列表里加对应包并 rebuild；
先确认包的 `metadata.json` 中 `shell-version` 包含 `51`。

`modules/home/desktop/gnome.nix` 还包含一个一次性迁移清理：如果旧的用户目录里仍有手工
安装的 `kimpanel@kde.org`，首次导入该模块时会改名为
`kimpanel@kde.org.manual-backup.<时间戳>`。检查扩展：

```bash
gnome-extensions list --enabled
gsettings get org.gnome.shell enabled-extensions
```

### 状态栏显示后台应用图标

GNOME 顶栏默认不显示系统托盘/后台应用图标。启用 GNOME 时通过
**AppIndicator and KStatusNotifierItem Support** 扩展恢复：

- Clash Verge、Steam、Telegram 等使用 StatusNotifierItem/AppIndicator 的应用
  会出现在顶栏右侧；
- 旧式 tray 图标也由该扩展兼容；
- 若图标没出现，先确认应用本身有托盘功能，再到
  **Extensions → AppIndicator** 的设置里检查。

如果只是想要“运行中应用的 Dock 图标”，那是 Dash to Dock/Ubuntu Dock 的
功能，不是 AppIndicator。

## 关闭 GNOME / 切回 Niri

1. 注销，Noctalia Greeter 选择 Steam 或按 `Ctrl+Alt+F2` 进 TTY；
2. 在 `hosts/e490/default.nix` 关闭 `services.desktopManager.gnome.enable`，
   启用 `modules.desktop.niri.enable = true`；
3. 把 `defaultSession` 改为 `"niri"`；
4. 在 `users/drinkto/default.nix` 关闭 `programs.gnome-shell.enable`，
   启用 `modules.home.desktop.niri.enable = true` 并恢复
   `programs.noctalia.enable = true`（若改用 DMS 则只启用 DMS）；
5. 重新 build/switch。

GNOME 用户数据不会自动删除。

## 常见问题

### 登录后回到登录界面

查看日志：

```bash
journalctl -b -u greetd --no-pager
journalctl -b -u display-manager --no-pager
journalctl --user -b | grep -i -E 'gnome|greetd|noctalia-greeter|portal'
```

如果改用了 GDM，则改为查看 `journalctl -b -u gdm --no-pager`。

### 无法登录时

在 Noctalia Greeter 选择 **Steam**（如果只是想进入可用会话），或按 `Ctrl+Alt+F2`
进入 TTY 修复；也可以切回 Niri（见 Niri 文档）。

### 文件选择器/截图异常

确认 XDG Portal：

```bash
systemctl --user status xdg-desktop-portal
```

GNOME 的 portal 由桌面模块提供；Niri 下则由 Niri 模块提供，不需要手工安装。
