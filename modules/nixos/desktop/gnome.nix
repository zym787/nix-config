# GNOME 桌面（可选）。默认桌面是 Niri；启用前先关闭 Niri，
# 并在 Home Manager 启用 modules.home.desktop.gnome.enable。
{
  config,
  lib,
  ...
}: let
  cfg = config.modules.desktop.gnome;
in {
  options.modules.desktop.gnome.enable = lib.mkEnableOption "GNOME desktop";

  config = lib.mkIf cfg.enable {
    services.desktopManager.gnome.enable = true;
  };
}
