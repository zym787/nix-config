# 两种 Home Manager 入口都用这份配置。只在这里放 drinkto 使用 E490 时的差异。
{
  imports = [../../users/drinkto];

  modules.home.desktop.niri.outputConfig = ''
    output "eDP-1" {
        scale 1.25
    }
  '';

  programs.zsh.shellAliases = {
    nrs = "sudo nixos-rebuild switch --flake $HOME/Documents/nixos#e490";
    nrb = "sudo nixos-rebuild build --flake $HOME/Documents/nixos#e490";
  };
}
