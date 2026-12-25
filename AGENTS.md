# 在这份 NixOS 配置里工作

目标是让下一位读者能从入口找到定义，用命令核对结果。默认主机为 `e490`，用户为 `drinkto`。基线分支是 `main`，新实验从基线建立独立分支。

## 开始前

1. 执行 `git status --short --branch`，核对已有改动和本次负责的文件。并行协作时约定每个文件的编辑者，共享清单和 `flake.lock` 由一人整合。
2. 改配置前读[架构](doc/ARCHITECTURE.md)和[升级手册](doc/UPGRADE.md)。先用一句话说明预期变化和验证方法。只读讲解或审查时保持工作区原状。
3. 从下表定位选项，沿 `imports` 核实实现。文档与代码不一致时，用锁定版本的求值结果核实，并修正相关说明。

| 需求 | 优先打开 |
| --- | --- |
| 设备、权限、服务、官方系统选项 | [主机入口](hosts/e490/default.nix) |
| 只在 E490 生效的个人设置 | [本机用户配置](hosts/e490/drinkto.nix) |
| 个人程序、Git、软件列表 | [用户入口](users/drinkto/default.nix)、[个人包](users/drinkto/packages.nix) |
| 共享行为、桌面、代理 | [系统模块](modules/nixos/default.nix)、[用户模块](modules/home/default.nix)、[桌面](doc/desktops/README.md)、[代理](doc/PROXY.md) |
| 主题、缓存、检查 | [主题数据](settings/theme.nix)、[系统设置](settings/default.nix)、[检查](checks.nix) |

## 编辑原则

- 单一软件优先使用官方 `programs.*`、`services.*`、`hardware.*` 等选项。简单安装用包列表。多个配置需一起生效、有互斥约束或缺少官方模块时，再定义有说明的选项。用显式导入，新增文件确认由哪个入口加载。同步更新涉及的文档、选项说明和必要检查。
- Codex、Claude Code 和 OpenCode 使用官方 Home Manager 开关，非敏感设置在 `modules/home/agents/`。
- 主机参数留在 `hosts/`，个人选择留在 `users/`，公共模块不绑定当前机器或账户。共用颜色、字体和光标统一取自主题。通过 `${pkgs.xxx}/相对路径` 引用包，禁止硬编码 `/nix/store` 路径。历史配置交给 Git。
- 只在升级任务中用 `nix flake update <input>` 逐个更新，禁止手改锁文件。重构保持两个 `stateVersion` 和依赖版本。固定版本、补丁、例外与兼容处理在[临时方案](doc/WORKAROUNDS.md)写明原因和移除条件。
- 密钥、认证、订阅和真实节点留在运行环境，避免进入 Git、Nix store 和交接记录。代理默认保留 Clash Verge。切换前先准备并验证替代后端。
- 保留已有改动。先看 `git diff`，只暂存自己负责的改动。新文件先按路径暂存再用 flake，提交前看 `git diff --cached`。钩子可能重新暂存整个 Nix 文件，部分暂存时先核对。重构按独立可验证的阶段提交，使用 `type(scope): subject`。

## 验证与交接

每次修改完成后执行以下命令。涉及用户配置时另按升级手册验证独立输出。用一条针对目标的求值或产物比较说明改动确实生效。

```bash
git diff --check HEAD
nix flake check --show-trace
nixos-rebuild build --flake .#e490
```

构建成功后，只有用户明确确认才能执行系统切换，包括 `just switch` 和 `nrs`。报告中分清求值、构建、切换和实际登录验证。失败时给出第一个相关错误与影响。交接注明分支、文件、变更理由、验证结果和剩余问题。

可复制的任务示例见[学习路线与提示词](doc/GUIDE.md#给-agent-的任务示例)。
