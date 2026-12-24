# OpenCode：TUI + OpenCode Desktop。没有单独的官方桌面组合模块，
# 因此以功能开关统一安装两者；配置仍使用官方 programs.opencode。
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.modules.home.apps.opencode;
in {
  options.modules.home.apps.opencode.enable =
    lib.mkEnableOption "OpenCode TUI and OpenCode Desktop";

  config = lib.mkIf cfg.enable {
    programs.opencode.enable = true;
    home.packages = [pkgs.opencode-desktop];
  };
}
