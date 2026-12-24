# GDM 显示管理器。Niri 和 Steam 会话由 GDM 统一展示。
{
  config,
  lib,
  ...
}: let
  cfg = config.modules.desktop.gdm;
in {
  options.modules.desktop.gdm.enable = lib.mkEnableOption "GDM display manager";

  config = lib.mkIf cfg.enable {
    services.displayManager.gdm.enable = true;
    services.displayManager.sddm.enable = false;
  };
}
