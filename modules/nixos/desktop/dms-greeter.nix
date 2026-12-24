# DMS Greeter（dux-greeter）：与 Niri + DMS 配套的 greetd 登录界面。
# 负责启用 greetd 并以 Niri 作为 greeter compositor；用户主题同步路径
# 由主机入口的 programs.dms-greeter.configHome 提供。
{
  config,
  lib,
  inputs,
  ...
}: let
  cfg = config.modules.desktop.dms-greeter;
in {
  imports = [inputs.dank-greeter.nixosModules.default];

  options.modules.desktop.dms-greeter.enable =
    lib.mkEnableOption "DMS Greeter (greetd) display manager";

  config = lib.mkIf cfg.enable {
    programs.dms-greeter = {
      enable = true;
      compositor.name = "niri";
    };

    assertions = [
      {
        assertion = !(config.services.displayManager.gdm.enable or false);
        message = "modules.desktop.dms-greeter 与 GDM 不能同时启用。";
      }
      {
        assertion = !(config.services.displayManager.sddm.enable or false);
        message = "modules.desktop.dms-greeter 与 SDDM 不能同时启用。";
      }
    ];
  };
}
