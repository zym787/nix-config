# drinkto 的个人 Home Manager 配置。
{
  settings,
  inputs,
  pkgs,
  lib,
  ...
}: let
  # 包分组来自 settings/packages.nix；system 组由 core.nix 安装到系统。
  packages = settings.packages {inherit pkgs;};
in {
  # 所有用户共享的 git/外观/shell/home-manager 基础。
  # 当前默认桌面为 Niri + DMS；Hyprland 和 GNOME 为可选模块。
  imports = [
    ../../common/home
    ./obsidian-appimage.nix
    inputs.dms.homeModules.dank-material-shell
    ./niri.nix
    # ./hyprland.nix
    # ../../common/home/gnome.nix
  ];

  # 当前默认：Niri + DMS。DMS 由 users/drinkto/niri.nix 的
  # spawn-at-startup 启动；可选 Hyprland 也复用同一份 DMS 配置。
  programs.dank-material-shell = {
    enable = true;
    enableSystemMonitoring = true;
    enableCalendarEvents = false;
  };

  home = {
    username = "drinkto";
    homeDirectory = "/home/drinkto";
    # 与系统 stateVersion 保持同一个来源，避免两边不一致。
    stateVersion = settings.stateVersion;
  };

  # 个人用户级软件：GUI、CLI、开发工具、媒体等。
  home.packages =
    packages.core
    ++ packages.networking
    ++ packages.dev
    ++ packages.office
    ++ packages.ai
    ++ packages.desktop
    ++ packages.utils
    ++ packages.media
    ++ packages.messaging
    ++ packages.systemTools
    ++ packages.nixTools
    ++ packages.cloud;

  # git 身份属于个人配置，放在用户目录而不是 common/home。
  programs.git.settings.user = {
    name = "drinkto";
    email = "z_one787@163.com";
  };

  # Rime 用户级配置：选择雾凇拼音 rime_ice，并把候选词页设为 9 个。
  # rime-ice 的数据由 common/nixos/ime.nix 的 fcitx5-rime.override 提供，
  # 这里只放用户覆盖文件，避免把整个 Rime 数据目录写死。
  xdg.dataFile."fcitx5/rime/default.custom.yaml".text = ''
    patch:
      schema_list:
        - schema: rime_ice
      menu/page_size: 9
      ascii_composer/switch_key:
        Shift_L: commit_code
        Shift_R: commit_text
        Control_L: noop
        Control_R: noop
      key_binder/bindings:
        - { when: paging, accept: comma, send: Page_Up }
        - { when: has_menu, accept: period, send: Page_Down }
  '';

  # Ghostty 的官方 desktop 文件设置 DBusActivatable=true，桌面环境会通过
  # systemd 的 app-com.mitchellh.ghostty.service 启动它。systemd 262 使用
  # Type=notify-reload 并要求 SIGUSR2，而 Ghostty 1.3.1 不处理该信号，
  # 所以首次启动失败、第二次才成功。用用户级 desktop 覆盖为直接 Exec 启动。
  xdg.dataFile."applications/com.mitchellh.ghostty.desktop".text = ''
    [Desktop Entry]
    Version=1.0
    Type=Application
    Name=Ghostty
    GenericName=Terminal Emulator
    Comment=A terminal emulator
    Exec=${pkgs.ghostty}/bin/ghostty --gtk-single-instance=true
    Icon=com.mitchellh.ghostty
    Terminal=false
    Categories=System;TerminalEmulator;
    Keywords=terminal;tty;pty;
    StartupNotify=true
    StartupWMClass=com.mitchellh.ghostty
    DBusActivatable=false
    X-GNOME-UsesNotifications=true

    [Desktop Action new-window]
    Name=New Window
    Exec=${pkgs.ghostty}/bin/ghostty --gtk-single-instance=true
  '';

  # Flatpak：优先使用上海交大 Flathub 镜像；首次安装百度网盘。
  # Flatpak 应用本身不在 Nix store 中，这是用户级运行态；activation 只负责
  # 补齐 remote 和缺失的应用。
  home.activation.flatpakChinaMirror = lib.hm.dag.entryAfter ["writeBoundary"] ''
    if [ -x ${pkgs.flatpak}/bin/flatpak ]; then
      ${pkgs.flatpak}/bin/flatpak remote-add --user --if-not-exists flathub https://mirror.sjtu.edu.cn/flathub/flathub.flatpakrepo >/dev/null 2>&1 || true
      ${pkgs.flatpak}/bin/flatpak remote-modify --user --url=https://mirror.sjtu.edu.cn/flathub flathub >/dev/null 2>&1 || true
      if ! ${pkgs.flatpak}/bin/flatpak list --user --app --columns=application 2>/dev/null | grep -qx 'com.baidu.NetDisk'; then
        ${pkgs.flatpak}/bin/flatpak install --user -y flathub com.baidu.NetDisk >/dev/null 2>&1 || true
      fi
    fi
  '';

  # Clash Verge 的“自动检查更新”是应用自身状态，NixOS 没有对应选项。
  # 这里在 Home Manager activation 时尽力关闭；应用运行时如果从 GUI
  # 重新打开，会以 GUI 状态为准（它会重写 verge.yaml）。
  # 版本更新应走 nix flake update，而不是 GUI 自更新。
  home.activation.clashVergeDisableAutoUpdate = lib.hm.dag.entryAfter ["writeBoundary"] ''
    cfg="$HOME/.local/share/io.github.clash-verge-rev.clash-verge-rev/verge.yaml"
    if [ -f "$cfg" ]; then
      ${pkgs.yq-go}/bin/yq -i '.auto_check_update = false' "$cfg" 2>/dev/null || true
    fi
  '';
}
