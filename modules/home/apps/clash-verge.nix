# Clash Verge 用户级状态修正：
# 关闭应用内自动检查更新，版本更新走 nix flake update。
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.modules.home.apps.clash-verge;
in {
  options.modules.home.apps.clash-verge.enable =
    lib.mkEnableOption "Clash Verge user-side update policy";

  config = lib.mkIf cfg.enable {
    home.activation.clashVergeDisableAutoUpdate =
      lib.hm.dag.entryAfter ["writeBoundary"] ''
        cfg="$HOME/.local/share/io.github.clash-verge-rev.clash-verge-rev/verge.yaml"
        if [ -f "$cfg" ]; then
          ${pkgs.yq-go}/bin/yq -i '.auto_check_update = false' "$cfg" 2>/dev/null || true
        fi
      '';
  };
}
