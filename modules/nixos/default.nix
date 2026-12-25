# 通用配置和组合功能。图形环境由桌面主机另行导入。
{
  imports = [
    ./base/core.nix
    ./base/packages.nix

    ./desktop/niri.nix
    ./desktop/dms-greeter.nix
    ./gaming.nix
    ./network/proxy.nix
    ./input/fcitx5.nix
    ./system/performance.nix
    ./system/flatpak.nix
  ];
}
