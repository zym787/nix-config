# drinkto 的个人 Home Manager 配置。
# 这里只保留用户身份、个人开关和个人设置；软件配置在各 modules/home 模块中。
{inputs, ...}: {
  imports = [
    ../../modules/home/base/appearance.nix
    ./packages.nix
    ../../modules/home/base/shell.nix
    ../../modules/home
    inputs.dms.homeModules.dank-material-shell
  ];

  home = {
    username = "drinkto";
    homeDirectory = "/home/drinkto";
    stateVersion = "25.05";
  };

  # 用户层可选开关：默认保持当前 Niri + DMS 配置。
  modules.home = {
    desktop.niri.enable = true;

    apps = {
      clash-verge.enable = true;
      obsidian.enable = true;
    };

    input.rime.enable = true;
  };

  # 简单软件优先使用 Home Manager 官方 enable 开关。
  programs.kitty.enable = true;
  programs.ghostty.enable = true;

  # 插入 U 盘 / 内存卡自动挂载；不需要托盘图标。
  services.udiskie = {
    enable = true;
    tray = "never";
  };

  # 编码 agent：非敏感配置集中在 modules/home/agents/。
  programs.claude-code.enable = true;
  programs.codex.enable = true;
  programs.opencode.enable = true;

  # DMS 由 flake 的 dms input 提供，Niri/Hyprland 共用。
  programs.dank-material-shell = {
    enable = true;
    enableSystemMonitoring = true;
    enableCalendarEvents = false;
  };

  # eza 和 bat 随个人软件清单安装。
  programs.zsh.shellAliases = {
    ls = "eza";
    ll = "eza -l";
    la = "eza -la";
    lt = "eza --tree";
    cat = "bat";
    g = "git";
  };

  programs.git.enable = true;
  programs.git.settings.user = {
    name = "drinkto";
    email = "z_one787@163.com";
  };
}
