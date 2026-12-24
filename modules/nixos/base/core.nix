# 所有主机共享的系统级基础配置。
# 主机特有硬件、hostName、用户列表放在 hosts/<host>/default.nix。
{settings, ...}: {
  # 允许 unfree 软件；只放行确实需要的不安全包。
  nixpkgs.config = {
    allowUnfree = true;
    permittedInsecurePackages = settings.permittedInsecurePackages;
  };

  # Nix 守护进程设置：
  # - 启用 flakes / nix 命令；
  # - drinkto 可以用 flake 的 nixConfig 指定 substituters；
  # - 国内镜像在 settings/default.nix，官方源由 NixOS 默认值补上。
  nix.settings = {
    experimental-features = ["nix-command" "flakes"];
    trusted-users = ["drinkto"];
    substituters = settings.substituters;
    extra-substituters = settings.extraSubstituters;
    extra-trusted-public-keys = settings.extraTrustedPublicKeys;
  };

  # 自动清理旧代际，并定期去重/优化 store。
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };
  nix.optimise.automatic = true;

  # systemd-boot：保留最近 10 个代际，避免 boot 分区无限增长。
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.systemd-boot.configurationLimit = 10;

  time.timeZone = "Asia/Shanghai";

  # 系统 locale；中文输入法在 modules/nixos/input/fcitx5.nix。
  i18n = {
    defaultLocale = "zh_CN.UTF-8";
    supportedLocales = [
      "en_US.UTF-8/UTF-8"
      "zh_CN.UTF-8/UTF-8"
      "zh_CN.GB18030/GB18030"
      "zh_CN.GBK/GBK"
      "zh_CN/GB2312"
    ];
  };

  # 保留 X11/XWayland 兼容；Niri 使用 xwayland-satellite，DMS Greeter 走 Wayland。
  services.xserver.enable = true;
}
