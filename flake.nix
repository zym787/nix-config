{
  description = "Drinkto's NixOS configuration";

  # 所有外部输入。按需执行 `nix flake update <input>`。
  inputs = {
    # 系统主体使用 nixos-unstable，走清华 Git 镜像。
    nixpkgs.url = "git+https://mirrors.tuna.tsinghua.edu.cn/git/nixpkgs.git?ref=nixos-unstable&shallow=1";

    # Home Manager：让它的 nixpkgs 跟随本 flake 的 nixpkgs，
    # 避免两套 nixpkgs 版本不一致导致包重复或 eval 冲突。
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # 可选 DMS：DankMaterialShell 已改名为 Dux Shell，但 Nix 模块仍叫
    # programs.dank-material-shell，CLI 仍是 dms。默认使用 Noctalia，
    # 本 input 保留用于切回 DMS。固定 revision 的原因和移除条件见
    # doc/WORKAROUNDS.md WA-001。
    dms = {
      url = "git+https://github.com/duxlabs-dev/dux-shell?rev=5b54dafa61400c839cf62aad2baeff3cf7438bdd";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # 可选 DMS Greeter / dux-greeter：与可选 DMS 配套的 greetd 登录界面。
    # 默认登录界面是 nixpkgs 中的 Noctalia Greeter。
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
    # 系统和两种 Home Manager 用法共享同一组模块参数。
    moduleArgs = {
      inherit inputs;
      settings = import ./settings;
      theme = import ./settings/theme.nix;
    };

    e490 = nixpkgs.lib.nixosSystem {
      inherit system;
      specialArgs = moduleArgs;
      modules = [
        ./hosts/e490
        home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.extraSpecialArgs = moduleArgs;
        }
      ];
    };

    # 独立输出沿用 e490 这个名称，直接指定它管理的用户。
    standaloneHome = home-manager.lib.homeManagerConfiguration {
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      extraSpecialArgs = moduleArgs;
      modules = [./hosts/e490/drinkto.nix];
    };
  in {
    nixosConfigurations.e490 = e490;
    homeConfigurations.e490 = standaloneHome;

    checks.${system} = import ./checks.nix {
      inherit pkgs;
      inherit (nixpkgs) lib;
      src = nixpkgs.lib.cleanSource ./.;
      e490 = e490.config;
      standalone = standaloneHome.config;
    };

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
