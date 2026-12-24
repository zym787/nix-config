# 代理方案选择。
#
# 默认保留 Clash Verge Rev（Mihomo）：桌面 GUI、订阅管理、系统代理和 TUN 都已
# 可用，是当前能直接上网的基线。可选方案需要用户提供各自配置后再切换。
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.modules.network.proxy;
  jsonFormat = pkgs.formats.json {};
in {
  options.modules.network.proxy = {
    enable = lib.mkEnableOption "proxy stack";

    backend = lib.mkOption {
      type = lib.types.enum ["clash-verge" "dae" "v2ray" "sing-box"];
      default = "clash-verge";
      description = ''
        当前启用的代理后端。一次只能选择一个，避免多个 TUN/透明代理互相冲突：
        - clash-verge：默认，Clash Verge Rev + Mihomo，带 GUI/TUN；
        - dae：eBPF 透明代理，需要 modules.network.proxy.dae.config 或 configFile；
        - v2ray：v2ray-core，需要 modules.network.proxy.v2ray.config 或 configFile；
        - sing-box：sing-box，需要 modules.network.proxy.sing-box.settings。
      '';
    };

    clash-verge = {
      serviceMode = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Clash Verge 服务模式（TUN 需要）。";
      };
      tunMode = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Clash Verge TUN 模式。";
      };
      autoStart = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "登录桌面后自动启动 Clash Verge。";
      };
      group = lib.mkOption {
        type = lib.types.str;
        default = "wheel";
        description = "可访问 Clash Verge service socket 的用户组。";
      };
    };

    dae = {
      configFile = lib.mkOption {
        type = lib.types.nullOr lib.types.path;
        default = null;
        description = "dae 配置文件路径（.dae）；与 dae.config 二选一。";
      };
      config = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "dae 配置文本；注意会明文进入 Nix store，与 dae.configFile 二选一。";
      };
    };

    v2ray = {
      configFile = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "v2ray 配置 JSON 路径；与 v2ray.config 二选一。";
      };
      config = lib.mkOption {
        type = lib.types.nullOr jsonFormat.type;
        default = null;
        description = "v2ray 配置 attrset；与 v2ray.configFile 二选一。";
      };
    };

    sing-box = {
      settings = lib.mkOption {
        type = lib.types.attrsOf lib.types.anything;
        default = {};
        description = "sing-box settings，格式见 sing-box 官方配置文档。";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion =
          cfg.backend
          != "dae"
          || (cfg.dae.config != null) != (cfg.dae.configFile != null);
        message = "modules.network.proxy.backend = \"dae\" 时必须且只能设置 dae.config 或 dae.configFile 之一。";
      }
      {
        assertion =
          cfg.backend
          != "v2ray"
          || (cfg.v2ray.config != null) != (cfg.v2ray.configFile != null);
        message = "modules.network.proxy.backend = \"v2ray\" 时必须且只能设置 v2ray.config 或 v2ray.configFile 之一。";
      }
      {
        assertion = cfg.backend != "sing-box" || cfg.sing-box.settings != {};
        message = "modules.network.proxy.backend = \"sing-box\" 时必须在 sing-box.settings 提供配置。";
      }
    ];

    programs.clash-verge = lib.mkIf (cfg.backend == "clash-verge") {
      enable = true;
      serviceMode = cfg.clash-verge.serviceMode;
      tunMode = cfg.clash-verge.tunMode;
      autoStart = cfg.clash-verge.autoStart;
      group = cfg.clash-verge.group;
    };

    # Clash Verge 的 mihomo 在 TUN 模式需要监听 53 端口做 DNS 接管。
    # NixOS 模块给的 CapabilityBoundingSet 不含 CAP_NET_BIND_SERVICE，
    # 会导致日志出现 "Start DNS server(TCP/UDP) error: listen :53: bind: permission denied"。
    systemd.services = lib.mkIf (cfg.backend == "clash-verge") {
      clash-verge.serviceConfig = {
        CapabilityBoundingSet = ["CAP_NET_BIND_SERVICE"];
        AmbientCapabilities = ["CAP_NET_BIND_SERVICE"];
      };
    };

    services.dae = lib.mkIf (cfg.backend == "dae") {
      enable = true;
      inherit (cfg.dae) configFile config;
    };

    services.v2ray = lib.mkIf (cfg.backend == "v2ray") {
      enable = true;
      inherit (cfg.v2ray) configFile config;
    };

    services.sing-box = lib.mkIf (cfg.backend == "sing-box") {
      enable = true;
      inherit (cfg.sing-box) settings;
    };
  };
}
