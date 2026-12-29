# 主机 e490 的入口：组合硬件、共享系统模块、用户和 Home Manager。
{
  pkgs,
  theme,
  ...
}: {
  networking.hostName = "e490";
  nix.settings.trusted-users = ["drinkto"];

  # 共享系统配置；主机特有硬件和开关在本文件控制。
  imports = [
    ./hardware-configuration.nix
    ./graphics.nix
    ./printing.nix
    ./storage.nix
    ../../modules/nixos/desktop
    ../../modules/nixos
  ];

  # systemd-boot：启动菜单最多显示最近 10 项，避免 boot 分区无限增长。
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.systemd-boot.configurationLimit = 10;

  # gamescope 使用本机的内屏分辨率和刷新率。
  programs.steam.gamescopeSession.args = ["-W" "1920" "-H" "1080" "-f" "-r" "60"];

  # 状态版本属于主机自身，不从全局 settings 继承。
  system.stateVersion = "25.05";

  # NixOS 自带的选项可直接查手册。LocalSend 需要局域网入站端口。
  networking.networkmanager.enable = true;
  programs.localsend = {
    enable = true;
    openFirewall = true;
  };
  programs.appimage = {
    enable = true;
    binfmt = true;
  };
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings.General.Enable = "Source,Sink,Media,Socket";
  };
  # Noctalia 的电池/电源面板依赖 UPower。
  services.upower.enable = true;

  # 默认登录界面：Noctalia Greeter（greetd）；DMS Greeter 保留为可选模块。
  services.displayManager.noctalia-greeter = {
    enable = true;
    passwordlessSyncUsers = ["drinkto"];
    cursorTheme = {
      package = pkgs.adwaita-icon-theme;
      name = theme.cursorName;
    };
    settings = {
      cursor.size = theme.cursorSize;
      keyboard.layout = "us";
      session.default = "Niri";
    };
  };

  # 本机手动刷新固件元数据。
  systemd.services.fwupd-refresh.enable = false;
  systemd.timers.fwupd-refresh.enable = false;

  # 仓库内的组合功能，各自的依赖和约束见 modules/nixos。
  modules = {
    # 旧的 DMS Greeter 保留为可选，与 Noctalia Greeter 互斥。
    # 切回时启用 modules.desktop.dms-greeter.enable 并关闭上面的 Noctalia Greeter。
    desktop.niri.enable = true;
    gaming.steam.enable = true;
    input.fcitx5.enable = true;
    network.proxy = {
      enable = true;
      backend = "clash-verge";
    };
    system.performance.enable = true;
    system.flatpak.enable = true;
  };

  # DMS Greeter 仅在切换回 modules.desktop.dms-greeter 时使用。
  programs.dms-greeter.configHome = "/home/drinkto";

  # 系统级 zsh；用户的 .zshrc/插件由 Home Manager 管理。
  programs.zsh.enable = true;

  # 系统级用户：Home Manager 挂载前必须先存在。
  users.users.drinkto = {
    isNormalUser = true;
    description = "drinkto";
    home = "/home/drinkto";
    # ghostty/kitty 都默认启动这个 shell；Home Manager 负责 .zshrc。
    shell = pkgs.zsh;
    # 远程登录用公钥；私钥只在客户端。
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIIN0efXDzfUMXzuI26CiV2xTAkxp/b4HIphsUVQXxU4 drinkto4nixos"
    ];
    # networkmanager 管理网络；wheel 允许 sudo；
    # video/render 用于 Intel/AMD GPU 和 Steam/Proton 的 DRM/Vulkan 访问。
    extraGroups = ["networkmanager" "wheel" "video" "render"];
  };

  # 该主机启用 drinkto 的 Home Manager 配置。
  # 首次登录 zsh 时用户可能已生成 ~/.zshrc；保留原文件并让 HM 接管。
  home-manager.backupFileExtension = "hm-backup";
  home-manager.users.drinkto = ./drinkto.nix;
}
