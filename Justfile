# 常用命令入口；just 已加入用户环境，也可在 nix develop 中运行。
default:
    @just --list

fmt:
    nix fmt .

check:
    nix flake check --show-trace

build host="e490":
    nixos-rebuild build --flake .#{{host}}

switch host="e490":
    sudo nixos-rebuild switch --flake .#{{host}}

eval-config host="e490":
    nix eval --raw .#nixosConfigurations.{{host}}.config.system.build.toplevel.drvPath

update-agents:
    nix flake update llm-agents

proxy-status:
    systemctl status clash-verge --no-pager -n 5

niri-check:
    niri validate -c ~/.config/niri/config.kdl
