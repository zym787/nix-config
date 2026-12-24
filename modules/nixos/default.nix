# 系统模块清单：显式列出所有 NixOS 模块，便于阅读和 agent 定位。
# 功能开关在 hosts/<host>/default.nix 中设置；base 模块始终启用。
{
  imports = [
    ./base/core.nix
    ./base/network.nix
    ./base/audio.nix
    ./base/fonts.nix
    ./base/packages.nix
    ./base/systemd.nix

    ./desktop/niri.nix
    ./desktop/dms-greeter.nix
    ./desktop/gnome.nix
    ./desktop/kde.nix
    ./desktop/hyprland.nix
    ./desktop/libinput.nix

    ./gaming.nix

    ./network/proxy.nix
    ./network/localsend.nix

    ./input/fcitx5.nix

    ./system/bluetooth.nix
    ./system/performance.nix
    ./system/flatpak.nix
    ./system/appimage.nix
  ];
}
