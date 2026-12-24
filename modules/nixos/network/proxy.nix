# 代理：Clash Verge Rev（Mihomo 内核）默认方案。
{
  config,
  lib,
  ...
}: let
  cfg = config.modules.network.proxy;
in {
  options.modules.network.proxy.enable = lib.mkEnableOption "proxy stack";

  config = lib.mkIf cfg.enable {
    programs.clash-verge = {
      enable = true;
      serviceMode = true;
      tunMode = true;
      autoStart = true;
      group = "wheel";
    };

    # TUN DNS 绑定 53 端口所需能力；详见 doc/WORKAROUNDS.md。
    systemd.services.clash-verge.serviceConfig = {
      CapabilityBoundingSet = ["CAP_NET_BIND_SERVICE"];
      AmbientCapabilities = ["CAP_NET_BIND_SERVICE"];
    };
  };
}
