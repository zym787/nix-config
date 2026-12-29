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

  # 可移动介质：udisks2 提供 DBus 挂载接口，udiskie 在用户会话自动挂载。
  services.udisks2.enable = true;
  boot.supportedFilesystems = ["ntfs3" "exfat" "vfat"];

  environment.systemPackages = with pkgs; [
    firefox
    chromium
  ];
}
