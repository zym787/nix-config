# AppImage 支持：注册 binfmt 并安装 appimage-run。
{
  config,
  lib,
  ...
}: let
  cfg = config.modules.system.appimage;
in {
  options.modules.system.appimage.enable = lib.mkEnableOption "AppImage support";

  config = lib.mkIf cfg.enable {
    programs.appimage = {
      enable = true;
      binfmt = true;
    };
  };
}
