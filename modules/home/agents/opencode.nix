# OpenCode：TUI 由 Home Manager 官方 programs.opencode.enable 启用；
# 本模块在同一官方开关下安装 OpenCode Desktop。
# 插件、MCP 和会话数据属于应用运行态配置，保留在 ~/.config/opencode。
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: let
  agentPkgs = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in {
  config = lib.mkIf config.programs.opencode.enable {
    # TUI 和桌面版都跟随 llm-agents.nix 的每日更新包。
    programs.opencode.package = lib.mkDefault agentPkgs.opencode;
    home.packages = [agentPkgs.opencode-desktop];
  };
}
