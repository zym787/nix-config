# Claude Code：使用 Home Manager 官方 programs.claude-code。
# 启用开关在用户层（programs.claude-code.enable）；这里只声明非敏感设置。
# 现有 ~/.claude/settings.json 中的认证/env 由用户自己维护，mutableSettings
# 会在激活时合并声明的设置并保留已有字段，不把 token 写进仓库。
{
  config,
  lib,
  pkgs,
  ...
}: {
  config = lib.mkIf config.programs.claude-code.enable {
    programs.claude-code = {
      mutableSettings = true;
      settings = {
        theme = "dark";
      };
    };

    # Claude Code 用量监控工具，随 Claude Code 一起安装。
    home.packages = [pkgs.claude-monitor];
  };
}
