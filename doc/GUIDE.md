# 什么时候扩展架构

日常修改从[架构说明](ARCHITECTURE.md)开始。下面按实际需求选择下一步，各项可以独立完成。

## 下一次维护

| 触发条件 | 改动范围 | 如何验收 |
| --- | --- | --- |
| 更新软件 | 按[升级手册](UPGRADE.md)一次更新一个 input，检查[临时方案](WORKAROUNDS.md) | 比较新旧系统闭包，验证独立用户输出，保留可回滚代际 |
| 下次改 Flatpak 初始化 | 在用户激活脚本中报告失败，提供重试方式 | 离线能判断缺了哪个应用，联网重试后再次运行不会重复安装 |
| 下次改可选桌面或代理 | 把对应分支的求值检查加入 [checks.nix](../checks.nix)，保留 e490 默认值检查 | 默认组合通过，冲突组合给出可定位的错误，测试不需要真实订阅 |
| 多人经常部分暂存同一文件 | 将 pre-commit 的整文件重新暂存改为只检查并提示格式问题 | 同一文件只暂存一处改动，提交后另一处仍留在工作区 |

## 新增第二个用户

1. 在 `users/` 下创建用户入口，填写自己的身份、家目录、Git 设置和兼容版本。按需导入用户模块和 DMS。
2. 在目标主机定义 `users.users` 和 `home-manager.users`。逐项决定组、SSH 公钥和 Nix 信任权限。登录界面的 `configHome` 只指向选定的主题来源。
3. 需要单独构建时，再在 flake 中显式添加独立输出。可用 `用户名@主机名` 区分新组合，保留已有 `homeConfigurations.e490`。分别核对用户名、家目录和状态版本。

## 新增第二台机器

1. 新建 `hosts/` 子目录，在目标机生成硬件配置，独立设置主机名、引导、GPU、打印和账户。复用 [系统模块清单](../modules/nixos/default.nix)。
2. 在 [flake.nix](../flake.nix) 显式注册新主机。仅创建目录不会生成输出。两台机器的组装代码确实重复时，再提取只接收必要参数的函数。
3. 检查 Niri 输出名、缩放、shell 别名和用户软件是否适用于目标机器。把差异放回主机入口。新平台还需检查包支持、formatter、开发环境和 CI 架构。
4. 分别构建新旧主机，为新主机增加自己的检查。无桌面主机可以省去 Niri 检查。保留 e490 的配置预期。

## 四份参考配置的取舍

以下链接固定到本次阅读的 Git 版本，便于复查设计来源。它们没有加入 flake inputs。

| 参考 | 可以直接借鉴 | 何时再扩展 |
| --- | --- | --- |
| [Koru](https://github.com/WallyHao/koru-nixos-dotfiles/blob/b276a4a61197b7831fbbe2e44af418a3b19ae768/flake.nix) | 同时提供系统和独立用户输出，用户入口集中选择功能 | 组合多到难以逐个核对时再考虑 inventory，继续优先使用官方选项 |
| [Nyx](https://github.com/notashelf/nyx/blob/d407b4d6e5ab7f60350af61a3d73a62a5e9ac660/parts/default.nix) | 以显式导入分隔职责，当前只拆出检查文件 | 多个输出各自需要独立维护时再考虑按目录拆分 |
| [Misterio77](https://github.com/Misterio77/nix-config/blob/199ee1efc019c3d615153de495868d34466289ba/flake.nix) | 逐个声明主机，打开入口就能看到主机对应哪个目录 | 只有多个平台需要相同工具时再遍历平台 |
| [ryan4yin](https://github.com/ryan4yin/nix-config/blob/125673aece230cbaeb400c7271e6481e9e5ad1b5/outputs/default.nix) | 集中准备传给模块的共享参数 | 出现按平台变化的参数后再引入生成函数 |
