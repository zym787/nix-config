# 这组设置随图形环境一起选用。具体会话和登录管理器由主机选择。
{pkgs, ...}: {
  imports = [
    ./audio.nix
    ./fonts.nix
    ./libinput.nix
    ./niri.nix
    ./dms-greeter.nix
  ];

  services.xserver.enable = true;
  environment.systemPackages = with pkgs; [
    firefox
    chromium
  ];
}
