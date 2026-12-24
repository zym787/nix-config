# Codex CLI：使用 Home Manager 官方 programs.codex。
# 启用开关在用户层（programs.codex.enable）；这里只声明非敏感设置。
# 登录态/API key 由 codex login 保存在用户目录，不进入 Nix store 或 git。
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: {
  config = lib.mkIf config.programs.codex.enable {
    programs.codex = {
      # 使用 llm-agents.nix 的每日更新包，而不是等待 nixpkgs 跟进。
      package = lib.mkDefault inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.codex;

      # 保留用户/Codex 自己写入的配置，仅合并下面声明的最小安全默认值。
      mutableSettings = true;
      settings = {
        approval_policy = "on-request";
        sandbox_mode = "workspace-write";
      };
    };
  };
}
