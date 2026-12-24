# OpenCode：TUI 由 Home Manager 官方 programs.opencode.enable 启用；
# 本模块在同一官方开关下安装 OpenCode Desktop。
# 插件、MCP 和会话数据属于应用运行态配置，保留在 ~/.config/opencode。
{
  config,
  lib,
  pkgs,
  ...
}: {
  config = lib.mkIf config.programs.opencode.enable {
    home.packages = [pkgs.opencode-desktop];
  };
}
