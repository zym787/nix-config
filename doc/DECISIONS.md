# 架构与维护决策记录

本文记录当前版本采用的结构性决策，避免后续修改重新引入过度设计或临时方案。
详细目录和开关规则以 `doc/ARCHITECTURE.md` 与 `AGENTS.md` 为准。

## D-001：采用标准 NixOS/Home Manager modules，而非自定义开关框架

- **状态**：adopted
- **背景**：Koru 的 `modules-enables.nix` 在小型单机配置中直观，但需要维护自定义发现、
  漂移断言和依赖表；Nyx 的 profiles/roles/custom module tree 对当前单机过重。
- **决策**：
  - 基础设施放在 `modules/nixos/base/`，用户按需导入 `modules/home/base/` 中的 shell 和外观。
  - 复合功能使用 `modules.<domain>.<feature>.enable`（`lib.mkEnableOption`）；
  - 单一软件优先使用官方 `programs.*.enable`、`services.*.enable`；
  - 显式 `default.nix` imports，不使用隐藏自动扫描；
  - 只为真正跨配置组合的功能加自定义开关。
- **代价**：某些用户要查看不同 namespace 的开关；文档和 eval tests 负责导航和验证。
- **复查触发**：应用数量大幅增长、需要独立用户 profile 或多台主机时再评估。

## D-002：显式 import + 文件路径对应 option 路径

- **状态**：adopted
- **决策**：
  - `modules/nixos/desktop/niri.nix` → `modules.desktop.niri.enable`；
  - `modules/home/apps/clash-verge.nix` → `modules.home.apps.clash-verge.enable`；
  - `modules/home/agents/{codex,claude-code,opencode}.nix` 跟随官方
    `programs.codex` / `programs.claude-code` / `programs.opencode`，不另造同义开关；
  - `modules/nixos/default.nix` 与 `modules/home/default.nix` 显式列出 imports。
- **原因**：方便人类和 agent 通过路径/grep 定位；避免自动扫描的隐式行为。
- **复查触发**：模块数量超过单文件维护舒适度时再使用目录/default.nix 分组。

## D-003：默认保留 Clash Verge，代理后端可切换

- **状态**：adopted
- **决策**：
  - 默认 `modules.network.proxy.backend = "clash-verge"`，保证开箱可上网；
  - 同时支持 `dae`、`v2ray`、`sing-box`，通过同一个总开关和 enum 切换；
  - 每个非 Clash 后端必须提供自己的配置，缺失时 evaluation assertion 阻止静默失败。
- **原因**：Clash Verge GUI 和订阅管理成熟；dae/v2ray/sing-box 适合配置即代码/高级场景，
  但不能在无配置时替代默认方案。
- **复查触发**：nixpkgs 中 Clash Verge 维护状态、DMS/网络环境变化或代理方案迁移时。

## D-004：主题与状态版本分层

- **状态**：adopted
- **决策**：
  - `settings/theme.nix` 只放颜色、字体、光标等纯数据，通过 specialArgs 传入；
  - `system.stateVersion` 在 `hosts/e490/default.nix`，`home.stateVersion` 在
    `users/drinkto/default.nix`；不从全局 settings 继承；
  - 不在迁移中改变 stateVersion 的值。
- **原因**：主题改一处即可影响多应用；stateVersion 属于主机/用户兼容性边界。

## D-005：CI 验证配置不变量，不自动部署

- **状态**：adopted
- **决策**：
  - `nix flake check` 检查格式、eval tests 和 Niri 配置；
  - CI 只做评估/构建检查，不执行 `nixos-rebuild switch`；
  - 本地使用 `just` 或文档命令构建，最终由用户确认切换。
- **参考**：Misterio77/ryan4yin 的 eval tests 与“不自动部署个人设备”实践。

## D-006：先稳定单机结构，不提前引入多机框架

- **状态**：adopted
- **决策**：当前不引入 flake-parts、haumea、Colmena、deploy-rs、独立 `profile/`。
  等出现第二台主机、多系统或明显 output 膨胀时再迁移，并保留现有路径作为基础。
- **原因**：参考仓库 ryan4yin 的文档也指出，复杂 outputs 结构是为大量机器准备的；
  当前单机更适合短 flake 和显式结构。

## D-007：显示管理器使用与 Niri + DMS 配套的 DMS Greeter

- **状态**：adopted
- **背景**：GDM 依赖 GNOME Shell 登录界面，与 Niri + DMS 的视觉/主题不统一；
  DMS 上游提供 dux-greeter（Nix 模块名 `programs.dms-greeter`），基于 greetd，
  以 Niri 作为 greeter compositor，并可从用户 DMS 配置同步主题/壁纸。
- **决策**：
  - 默认显示管理器由 GDM 切换为 DMS Greeter（`modules.desktop.dms-greeter.enable`）；
    `greetd` 启动 `dms-greeter`，compositor 为 `niri`；
  - `programs.dms-greeter.configHome = "/home/drinkto"` 在 greetd preStart 同步
    DMS 主题、壁纸和会话配置到 `/var/lib/dms-greeter`；
  - DMS Greeter 与 GDM/SDDM 互斥；需要 GDM 时关闭 dms-greeter 并直接启用 NixOS
    官方 `services.displayManager.gdm.enable`；
  - 不再保留自定义 `modules.desktop.gdm` 模块，GNOME/KDE/Hyprland 仍通过 enable
    开关可选。
- **代价**：`dank-greeter` 需要与 DMS 版本配套并固定 rev（WA-007）；
  登录界面依赖 Niri 作为 greeter compositor。
- **复查触发**：DMS Greeter 登录失败或与 DMS 主题同步不兼容；上游提供稳定
  release 可跟随、或改用其他 greetd greeter 时。

## D-008：编码 agent 包使用 llm-agents.nix

- **状态**：adopted
- **背景**：Codex、Claude Code、OpenCode 更新频率高于 nixpkgs 合并速度；继续用
  nixpkgs 包会长期滞后。
- **决策**：
  - 新增 flake input `llm-agents`（`github:numtide/llm-agents.nix`，上游每日更新）；
  - `modules/home/agents/{codex,claude-code,opencode}.nix` 用 `programs.*.package`
    覆盖为 `inputs.llm-agents.packages.${system}.*`，官方 Home Manager 模块其余选项不变；
  - Numtide 二进制缓存通过 `nixConfig` 和系统 `nix.settings` 同时配置；
  - agent 版本单独用 `nix flake update llm-agents` 更新，与 nixpkgs 更新分离。
- **代价**：flake 多一个 input 及一套 nixpkgs 求值；依赖第三方二进制缓存（公钥已在
  `settings/default.nix`/`flake.nix` 中固定）。更新前仍按 `doc/WORKAROUNDS.md`
  复查兼容性。
- **复查触发**：nixpkgs 能稳定跟上版本、llm-agents 停止维护或缓存不可用、或需要
  完全自建时。

## D-009 显式声明输出，独立维护检查

主机目录扫描会把普通文件误当作主机，旧的独立用户构造函数也没有使用主机参数。现在 [flake.nix](../flake.nix) 明确列出两个输出，共享模块参数。[checks.nix](../checks.nix) 集中验证 e490 默认值及两种用户入口的身份。新增主机需要手动注册，扩展时按[计划](GUIDE.md)验证新旧输出。
