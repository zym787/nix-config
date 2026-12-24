# 常用命令入口；没有 nix develop 时也可直接运行对应 nix 命令。
default:
    @just --list

fmt:
    nix fmt

check:
    nix flake check --show-trace

build host="e490":
    nixos-rebuild build --flake .#{{host}}

switch host="e490":
    sudo nixos-rebuild switch --flake .#{{host}}

eval-config host="e490":
    nix eval --raw .#nixosConfigurations.{{host}}.config.system.build.toplevel.drvPath

proxy-status:
    systemctl status clash-verge --no-pager -n 5

niri-check:
    niri validate -c ~/.config/niri/config.kdl
