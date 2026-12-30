# 两种 Home Manager 入口都用这份配置。只在这里放 drinkto 使用 E490 时的差异。
{
  imports = [../../users/drinkto];

  modules.home.desktop.niri.outputConfig = ''
    output "HDMI-A-1" {
        position x=0 y=0
        focus-at-startup
    }

    output "eDP-1" {
        position x=1920 y=0
        scale 1.25
    }
  '';

  programs.zsh.shellAliases = {
    nrs = "sudo nixos-rebuild switch --flake $HOME/Documents/nixos#e490";
    nrb = "sudo nixos-rebuild build --flake $HOME/Documents/nixos#e490";
  };
}
