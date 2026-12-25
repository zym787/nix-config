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
  # - 国内镜像在 settings/default.nix，官方源由 NixOS 默认值补上。
  nix.settings = {
    experimental-features = ["nix-command" "flakes"];
    substituters = settings.substituters;
    extra-substituters = settings.extraSubstituters;
    extra-trusted-public-keys = settings.extraTrustedPublicKeys;
  };

  # 使用 NixOS 内置的 nix.gc：每月清理 90 天前（约三个月）的旧代际。
  # 对磁盘不敏感时保留更长回滚窗口；定期去重/优化 store 仍然保留。
  nix.gc = {
    automatic = true;
    dates = "monthly";
    options = "--delete-older-than 90d";
  };
  nix.optimise.automatic = true;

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
}
