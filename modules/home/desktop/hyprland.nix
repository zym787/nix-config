# Hyprland 可选配置：默认关闭，启用说明见 doc/desktops/hyprland.md。
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.modules.home.desktop.hyprland;
  dmsEnabled = config.programs.dank-material-shell.enable or false;
  noctaliaEnabled = config.programs.noctalia.enable;
  dms = "${config.programs.dank-material-shell.package}/bin/dms";
  noctalia =
    if config.programs.noctalia.package != null
    then lib.getExe config.programs.noctalia.package
    else "noctalia";
  ghostty = "${pkgs.ghostty}/bin/ghostty";
  kitty = "${pkgs.kitty}/bin/kitty";

  shellExec =
    lib.optionalString dmsEnabled ''
      exec-once = ${dms} run
    ''
    + lib.optionalString (noctaliaEnabled && !config.programs.noctalia.systemd.enable) ''
      exec-once = ${noctalia}
    '';

  shellBinds =
    lib.optionalString dmsEnabled ''
      bind = $mod, D, exec, ${dms} ipc call spotlight toggle
      bind = $mod, X, exec, ${dms} ipc call powermenu toggle
      bind = $mod, N, exec, ${dms} ipc call notifications toggle
      bind = $mod ALT, V, exec, ${dms} ipc call clipboard toggle
    ''
    + lib.optionalString noctaliaEnabled ''
      bind = $mod, D, exec, ${noctalia} msg panel-toggle launcher
      bind = $mod, Space, exec, ${noctalia} msg panel-toggle launcher
      bind = $mod, S, exec, ${noctalia} msg panel-toggle control-center
      bind = $mod, X, exec, ${noctalia} msg panel-toggle session
      bind = $mod, N, exec, ${noctalia} msg panel-toggle control-center notifications
      bind = $mod ALT, V, exec, ${noctalia} msg panel-toggle clipboard
    '';
in {
  options.modules.home.desktop.hyprland.enable =
    lib.mkEnableOption "Hyprland user configuration";

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !(dmsEnabled && noctaliaEnabled);
        message = "programs.dank-material-shell 和 programs.noctalia 不能同时启用；请只保留一个桌面 Shell。";
      }
    ];

    xdg.configFile."hypr/hyprland.conf".text = ''
      monitor=,preferred,auto,1
      ${shellExec}
      $mod = SUPER

      bind = $mod, Return, exec, ${ghostty}
      bind = $mod SHIFT, Return, exec, ${kitty}
      ${shellBinds}
      bind = $mod, Q, killactive,
      bind = $mod, M, exit,
      bind = $mod, V, togglefloating,
      bind = $mod, F, fullscreen, 0
      bind = $mod SHIFT, F, fullscreen, 1

      bind = $mod, left, movefocus, l
      bind = $mod, right, movefocus, r
      bind = $mod, up, movefocus, u
      bind = $mod, down, movefocus, d
      bind = $mod SHIFT, left, movewindow, l
      bind = $mod SHIFT, right, movewindow, r
      bind = $mod SHIFT, up, movewindow, u
      bind = $mod SHIFT, down, movewindow, d

      bind = $mod, 1, workspace, 1
      bind = $mod, 2, workspace, 2
      bind = $mod, 3, workspace, 3
      bind = $mod, 4, workspace, 4
      bind = $mod, 5, workspace, 5
      bind = $mod SHIFT, 1, movetoworkspace, 1
      bind = $mod SHIFT, 2, movetoworkspace, 2
      bind = $mod SHIFT, 3, movetoworkspace, 3
      bind = $mod SHIFT, 4, movetoworkspace, 4
      bind = $mod SHIFT, 5, movetoworkspace, 5
    '';
  };
}
