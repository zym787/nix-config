# 游戏功能组合：Steam + GameMode + MangoHud + gamescope。
# 一个开关管理相互依赖的组件，避免出现只装一半的状态。
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.modules.gaming.steam;
in {
  options.modules.gaming.steam.enable =
    lib.mkEnableOption "Steam / GameMode / MangoHud / gamescope bundle";

  config = lib.mkIf cfg.enable {
    programs.steam = {
      enable = true;

      # 专用游戏会话：登录界面会多一个 “Steam” 会话，
      # 使用 gamescope + Steam Big Picture，一键进入游戏环境。
      # 日常仍默认 Niri，工作和游戏会话分离。
      gamescopeSession = {
        enable = true;
        # Steam 桌面版 Big Picture 没有 Steam Deck 的“性能”菜单；
        # 在游戏会话里默认启用 MangoHud，游戏中按 Shift_R+F12 切换。
        env = {
          MANGOHUD = "1";
        };
      };

      # 这些工具需要出现在 Steam 的 FHS 环境里，启动项才能直接调用。
      extraPackages = with pkgs; [
        gamemode
        gamescope
        mangohud
      ];
    };

    # 提供普通桌面会话里的 gamescope 命令（Steam 启动项可选用）。
    programs.gamescope.enable = true;
    # gamemoderun 可自动提升游戏进程优先级/CPU governor。
    programs.gamemode.enable = true;

    # 诊断和监控工具（vulkaninfo、mangohud）。
    environment.systemPackages = with pkgs; [
      vulkan-tools
      mangohud
    ];
  };
}
