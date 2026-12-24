# KDE Plasma（可选）。
{
  config,
  lib,
  ...
}: let
  cfg = config.modules.desktop.kde;
in {
  options.modules.desktop.kde.enable = lib.mkEnableOption "KDE Plasma desktop";

  config = lib.mkIf cfg.enable {
    services.desktopManager.plasma6.enable = true;
  };
}
