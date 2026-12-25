{
  description = "Drinkto's NixOS configuration";

  # 所有外部输入。升级版本时改这里，然后执行 `nix flake update`。
  inputs = {
    # 系统主体使用 nixos-unstable，走清华 Git 镜像。
    nixpkgs.url = "git+https://mirrors.tuna.tsinghua.edu.cn/git/nixpkgs.git?ref=nixos-unstable&shallow=1";

    # Home Manager：让它的 nixpkgs 跟随本 flake 的 nixpkgs，
    # 避免两套 nixpkgs 版本不一致导致包重复或 eval 冲突。
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # DankMaterialShell 已改名为 Dux Shell，但 Nix 模块仍叫
    # programs.dank-material-shell，CLI 仍是 dms。
    # 固定 revision 的原因和移除条件见 doc/WORKAROUNDS.md WA-001。
    dms = {
      url = "git+https://github.com/duxlabs-dev/dux-shell?rev=5b54dafa61400c839cf62aad2baeff3cf7438bdd";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # DMS Greeter / dux-greeter：与 Niri + DMS 配套的 greetd 登录界面。
    # 固定 revision 的原因和移除条件见 doc/WORKAROUNDS.md WA-007。
    dank-greeter = {
      url = "git+https://github.com/duxlabs-dev/dux-greeter?rev=ce1cd4a3574a953670a843cc2be93e3466b01700";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # 编码 agent 的最新打包（Codex / Claude Code / OpenCode），每日更新。
    # 更新：nix flake update llm-agents；版本由 flake.lock 锁定。
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
    };
  };

  outputs = {
    nixpkgs,
    home-manager,
    ...
  } @ inputs: let
    # 当前只支持 x86_64-linux；新增架构时在这里扩展。
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
    # 独立 Home Manager 配置需要单独允许 unfree 包。
    homePkgs = import nixpkgs {
      inherit system;
      config.allowUnfree = true;
    };

    # 全局数据与包分组；stateVersion 已按层放回 host/user。
    settings = import ./settings {inherit inputs;};
    theme = import ./settings/theme.nix;

    # 自动发现 hosts/ 下的主机目录；以 _ 开头的目录（如 _template）会被忽略。
    hostNames =
      builtins.filter
      (n: !(nixpkgs.lib.hasPrefix "_" n))
      (builtins.attrNames (builtins.readDir ./hosts));

    # 为一台主机生成 NixOS 配置：
    # - specialArgs 把 inputs/settings/theme 传给 NixOS 模块；
    # - home-manager 作为 NixOS module 挂载，switch 时一起部署用户配置。
    mkHost = host:
      nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = {inherit inputs settings theme;};
        modules = [
          ./hosts/${host}/default.nix
          home-manager.nixosModules.home-manager
          {
            # 用户级包使用系统 pkgs，避免重复实例化 nixpkgs。
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            # 用户模块也需要 inputs、settings 和 theme。
            home-manager.extraSpecialArgs = {inherit inputs settings theme;};
          }
        ];
      };

    # 生成 { e490 = <nixosSystem>; ... }
    configs = nixpkgs.lib.genAttrs hostNames mkHost;

    # 独立 Home Manager 输出：方便只改用户层时单独 switch。
    # 系统级 Niri/DMS Greeter/portal 等仍需 nixos-rebuild。
    mkHome = _host:
      home-manager.lib.homeManagerConfiguration {
        pkgs = homePkgs;
        extraSpecialArgs = {inherit inputs settings theme;};
        modules = [./users/drinkto];
      };

    e490 = configs.e490.config;
    homeDrinkto = e490.home-manager.users.drinkto;

    # 关键不变量：纯 eval，速度快，适合 CI。
    evalChecks = [
      {
        name = "hostname=e490";
        ok = e490.networking.hostName == "e490";
      }
      {
        name = "defaultSession=niri";
        ok = e490.services.displayManager.defaultSession == "niri";
      }
      {
        name = "niri-enabled";
        ok = e490.programs.niri.enable;
      }
      {
        name = "gnome-disabled";
        ok = !e490.services.desktopManager.gnome.enable;
      }
      {
        name = "gdm-disabled";
        ok = !e490.services.displayManager.gdm.enable;
      }
      {
        name = "system-generations-keep-10";
        ok =
          !e490.nix.gc.automatic
          && e490.boot.loader.systemd-boot.configurationLimit == 10
          && builtins.hasAttr "nix-gc-system-generations" e490.systemd.timers;
      }
      {
        name = "dms-greeter-enabled";
        ok = e490.programs.dms-greeter.enable && e490.services.greetd.enable;
      }
      {
        name = "dms-greeter-compositor=niri";
        ok = e490.programs.dms-greeter.compositor.name == "niri";
      }
      {
        name = "system-stateVersion";
        ok = e490.system.stateVersion == "25.05";
      }
      {
        name = "home-stateVersion";
        ok = homeDrinkto.home.stateVersion == "25.05";
      }
      {
        name = "clash-default-enabled";
        ok = e490.programs.clash-verge.enable;
      }
      {
        name = "other-proxy-backends-disabled";
        ok = !e490.services.dae.enable && !e490.services.v2ray.enable && !e490.services.sing-box.enable;
      }
      {
        name = "dms-enabled";
        ok = homeDrinkto.programs.dank-material-shell.enable;
      }
      {
        name = "coding-agents-enabled";
        ok = homeDrinkto.programs.claude-code.enable && homeDrinkto.programs.codex.enable && homeDrinkto.programs.opencode.enable;
      }
      {
        name = "home-niri-enabled";
        ok = homeDrinkto.modules.home.desktop.niri.enable;
      }
      {
        name = "xwayland-satellite-installed";
        ok = builtins.any (p: (p.pname or p.name or "") == "xwayland-satellite") e490.environment.systemPackages;
      }
    ];
    failedEvalChecks = builtins.filter (c: !c.ok) evalChecks;
  in {
    # flake 的 formatter 必须是“按 system 索引”的 attrset，
    # 不能直接是 derivation，否则 nix flake check 会把它当成 system 名。
    formatter.${system} = pkgs.alejandra;

    # 本地开发/维护工具，方便 agent 和人类运行统一检查。
    devShells.${system}.default = pkgs.mkShellNoCC {
      packages = with pkgs; [
        alejandra
        statix
        deadnix
        just
        jq
        git
        nix-output-monitor
      ];
    };

    # CI/本地检查：格式、配置不变量、Niri 配置语法。
    checks.${system} = let
      src = nixpkgs.lib.cleanSource ./.;
    in {
      formatting =
        pkgs.runCommand "check-formatting" {
          nativeBuildInputs = [pkgs.alejandra];
        } ''
          alejandra --check ${src}
          touch $out
        '';

      eval-tests = pkgs.runCommand "eval-tests" {} (
        if failedEvalChecks == []
        then "touch $out"
        else ''
          echo "eval tests failed: ${builtins.concatStringsSep ", " (map (c: c.name) failedEvalChecks)}" >&2
          exit 1
        ''
      );

      niri-config = pkgs.runCommand "niri-validate" {} ''
        ${pkgs.niri}/bin/niri validate -c ${homeDrinkto.xdg.configFile."niri/config.kdl".source}
        touch $out
      '';

      statix =
        pkgs.runCommand "check-statix" {
          nativeBuildInputs = [pkgs.statix];
        } ''
          statix check --config ${src}/statix.toml ${src}
          touch $out
        '';

      deadnix =
        pkgs.runCommand "check-deadnix" {
          nativeBuildInputs = [pkgs.deadnix];
        } ''
          deadnix --fail ${src}
          touch $out
        '';
    };

    # 通过 `nixos-rebuild --flake .#e490` 使用。
    nixosConfigurations = configs;
    homeConfigurations = {
      e490 = mkHome "e490";
    };
  };

  # nixConfig 是顶层属性，不能写在 outputs 的 attrset 里，
  # 否则 nix flake check 会报 unknown flake output 'nixConfig'。
  # 它只影响 flake 自身评估，不影响 nixos-rebuild 构建出来的系统；
  # 系统构建使用 modules/nixos/base/core.nix 的 nix.settings.substituters。
  nixConfig = {
    substituters = [
      "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store?priority=10"
      "https://mirror.sjtu.edu.cn/nix-channels/store"
      "https://mirrors.ustc.edu.cn/nix-channels/store"
      "https://mirrors.cernet.edu.cn/nix-channels/store"
      # flake 命令的官方兜底；系统级列表由 NixOS 默认值补上官方源。
      "https://cache.nixos.org"
    ];
    extra-substituters = [
      "https://cache.numtide.com"
    ];
    extra-trusted-public-keys = [
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
    ];
  };
}
