# 系统响应性/性能调优。
# E490 不启用 thermald；温度由 intel_pstate + PPD 管理。
{
  config,
  lib,
  ...
}: let
  cfg = config.modules.system.performance;
in {
  options.modules.system.performance.enable =
    lib.mkEnableOption "zram / sysctl / fstrim / power-profiles-daemon tuning";

  config = lib.mkIf cfg.enable {
    # zram：用压缩内存做优先 swap，减少磁盘 swap 抖动。
    # 24G 内存取 25% ≈ 6G；磁盘 swap（24G）仍保留为后备。
    zramSwap = {
      enable = true;
      memoryPercent = 25;
      priority = 5;
    };

    # 尽量保留 RAM 和文件缓存，减少不必要的换出和脏页回写。
    boot.kernel.sysctl = {
      "vm.swappiness" = 10;
      "vm.vfs_cache_pressure" = 50;
      "vm.dirty_background_ratio" = 5;
      "vm.dirty_ratio" = 15;
    };

    # SSD 定期 TRIM，维持长期写入性能。
    services.fstrim.enable = true;

    # 默认保持 balanced，不在这里强制 performance。
    services.power-profiles-daemon.enable = true;
  };
}
