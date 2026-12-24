# LocalSend（可选）：局域网文件传输，自动开放 53317/TCP+UDP。
{
  config,
  lib,
  ...
}: let
  cfg = config.modules.network.localsend;
in {
  options.modules.network.localsend.enable = lib.mkEnableOption "LocalSend";

  config = lib.mkIf cfg.enable {
    programs.localsend = {
      enable = true;
      openFirewall = true; # 53317/TCP+UDP
    };
  };
}
