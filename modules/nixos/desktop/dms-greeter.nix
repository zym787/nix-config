# DMS Greeter（dux-greeter）：保留为可选的 greetd 登录界面。
# 默认登录界面是 services.displayManager.noctalia-greeter；切回本模块时
# 由主机入口的 programs.dms-greeter.configHome 提供用户主题同步路径。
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
      {
        assertion = !(config.services.displayManager.noctalia-greeter.enable or false);
        message = "modules.desktop.dms-greeter 与 Noctalia Greeter 不能同时启用。";
      }
    ];
  };
}
