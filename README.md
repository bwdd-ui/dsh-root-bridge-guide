# DSH Go Root 桥 · 安装指南

> 给你的 DSH Go（dsh-go）手机引擎开一条 **uid=0 的本地 root 执行通道**，让 AI 能在手机上以 root 身份执行命令、读系统私有数据、跑 `pm / settings / logcat / dumpsys` 等。
>
> 本仓库不是模块本体，而是一份**从零到通、带真实踩坑**的安装指导。模块作者为 **Dainric**，整合包作者为酷安 **笔画丶**（[原帖](https://www.coolapk.com/feed/75380610)）。本项目基于一次真机实测（SukiSU + Android 17）整理，并把官方"安装说明.md"里没写透的坑补上。

---

## 一、这是什么，能干什么

装好之后，你的 DSH Go 对话里可以：

- 用 `root_run` 工具或 `printf '命令' | bash ~/rootctl/root-run.sh` 以 **uid=0** 执行任意 Android shell 命令；
- 读 `pm / settings / logcat / dumpsys / getprop`、读写 `/data/adb` 下模块与日志、改 hosts、系统级截图、看进程；
- 输入框上方出现「root 桥 · 在线」胶囊，对话"插件"页有状态面板。

原理：App 在私有目录放一份"请求脚本"，一个开机自启的 **root 守护** 每 2 秒轮询该目录、以 root 执行并把输出/退出码写回。**不开端口、不联网、不写系统分区。**

---

## 二、先决条件（重点，先看这里再动手）

| 项 | 要求 | 说明 |
|---|---|---|
| 手机 | 一台**已经 root** 的 Android 手机（ARM64） | 没 root 先看第四节"要不要刷机" |
| Root 管理器 | **SukiSU / KernelSU / Magisk / APatch 任一** | 模块格式兼容 KernelSU 系；本项目实测 **SukiSU Ultra v4.3.0-r2** |
| 系统版本 | **Android 13+**（整合包声明） | 实测 Android 17 / HyperOS 4.0 |
| App | 已安装 **DSH Go**（`io.github.ccch1mneyyy.dsh_app`） | 官方包名，魔改包需自行改脚本里的包名 |
| 存储 | `/sdcard/Download` 可写 | 整合包默认放这里 |
| 联网 | 安装插件时能访问 npm registry | `dsh plugin add` 需要；国内建议配好镜像 |

**本次实测环境（可直接对照）**

```
机型    REDMI K90 Pro Max (myron)
系统    Android 17 / HyperOS 4.0 (V816) · SDK 37
内核    6.12.69-android16-6-g43b5ab7e247d-abogki561813157-4k
Root    SukiSU Ultra v4.3.0-r2 (LKM 模式, Zygisk Next 1.5.2)
DSH     dsh-go（dsh 0.3.0-rc.1 / web profile）
```

---

## 三、你需要提前准备什么

1. **确认已 root 且 root 管理器能正常工作**：打开你的 root 管理器（SukiSU/KernelSU/Magisk/APatch），能看到模块列表、能装模块。
2. **确认 DSH Go 已被授予 root**：在 root 管理器的「超级用户」里，`io.github.ccch1mneyyy.dsh_app` 应为 ROOT/已授权状态。
3. **拿到整合包**：`dsh-root-bridge-ksu-share.zip`（约 25 KB），放到 `/sdcard/Download/` 或 `/sdcard/Download/DSH-Go/`。它内含 **两个关键 zip + 两份说明**：

   ```
   dsh-root-bridge-ksu/
   ├── dsh-root-bridge-1.3.0-ksu.zip          (6 KB)  ← 模块本体，刷进 root 管理器
   ├── dsh-root-bridge-plugin-1.1.0-ksu.zip   (15 KB) ← DSH Go 插件包（见下）
   ├── 安装说明.md
   └── AGENTS-root-bridge-policy.md
   ```

   **插件包 `dsh-root-bridge-plugin-1.1.0-ksu.zip` 内部结构**（安装步骤第 4 阶段会把它们放到位）：

   ```
   local-root-bridge/            # 插件本体：package.json + cordis.patch.yml + lib/index.js
                                 #   → 提供 root_run 工具、状态胶囊、"root 桥" 面板
   rootctl/root-run.sh           # 客户端脚本 → ~/rootctl/root-run.sh
   skills/root-bridge/SKILL.md   # AI 技能 → ~/.dsh/skills/root-bridge/
   AGENTS-root-bridge-policy.md  # 追加到 ~/.dsh/AGENTS.md 的默认策略片段
   ```

   > **本仓库已随附安装包**：直接去 [`packages/`](packages/) 下载——`dsh-root-bridge-ksu-share.zip`（整合包）、`dsh-root-bridge-1.3.0-ksu.zip`（模块）、`dsh-root-bridge-plugin-1.1.0-ksu.zip`（插件）。模块与插件版权归原作者 Dainric / 酷安 笔画丶。
4. **备份**（可选但推荐）：至少记住你现在的 root 方案版本；本操作不动分区，风险低，但"装模块"本身属于系统级变更。
5. **给 DSH Go 开"完全权限"**：对话权限切到完全权限，AI 才能写文件、跑 `dsh plugin`。
6. **一条可用的 shell/命令通道**：给 AI 排查用。首选 DSH Go 的 `android_shell`（需在设置里开 Shizuku 或自连 ADB）；本实测环境已固定 `adb connect 127.0.0.1:15555`。

---

## 四、要不要刷机？——分两种情况

这是最多人问的问题，直接说结论：

- **如果你的手机已经 root（有 KernelSU / SukiSU / Magisk / APatch）**：
  **不需要刷机、不需要再动分区。** 只需在 root 管理器里"安装一个模块 + 重启"，本项目的全部内容就是这套流程。

- **如果你的手机还没 root**：
  需要先 root，而 root 本身通常要"刷机"——即解锁 Bootloader 后刷入 `init_boot`/`boot`（KernelSU/SukiSU 走 LKM 模式刷 init_boot，Magisk 修补并刷 boot/init_boot）。这一步风险高、因机型而异，**不在本项目范围内**，请按你机型的官方/社区教程单独完成 root，再回到本项目。
  - 例：HyperOS/小米解锁需账号等级 + 7 天绑定 + Windows 解锁工具，且 fastboot 刷机要接另一台电脑（手机自己刷不了自己）。

一句话：**root 桥只装模块；装模块的前提是已经有 root。**

---

## 五、快速开始（浓缩版）

> 详细每一步见 [docs/03-安装步骤.md](docs/03-安装步骤.md)。整体流程是"AI 自动装插件 + 你手动刷模块 + 重启验证"。

1. 整合包解压到 `/sdcard/Download/DSH-Go/dsh-root-bridge-ksu/`，读其中「安装说明.md」。
2. 在 root 管理器里**刷入模块** `dsh-root-bridge-1.3.0-ksu.zip`。
3. ⚠️ **关键**：刷完检查 `/data/adb/modules/dsh_root_bridge/` 的文件数，**不足 8 个就从 zip 补齐**（Hybrid Mount 常见只复制 3 个，见 [docs/05](docs/05-经验教训与踩坑.md)）。
4. **重启手机** → 解锁屏幕 → **打开一次 DSH Go**（让它建出 `rootctl` 队列目录）。
5. 让 AI 把插件装进 DSH Go（`local-root-bridge` 插件 + `root-run.sh` + 技能 + AGENTS 策略）。
6. 验证：
   ```sh
   printf 'id\ngetenforce' | bash ~/rootctl/root-run.sh
   ```
   出现 `uid=0(root)` 且 `Enforcing` = 成功。

> 想省事，可直接把整合包里的"提示词"发给 DSH Go 的 AI，让它全自动完成第 1、4、5、6 步的文件部分；**第 2、3 步（刷模块 + 查文件数）需要你手动确认**，这是必经的坑。

---

## 六、目录导航

| 文档 | 内容 |
|---|---|
| [docs/01-准备工作.md](docs/01-准备工作.md) | 逐项准备清单、root 授权、命令通道 |
| [docs/02-硬件与Root条件.md](docs/02-硬件与Root条件.md) | 硬件门槛、各 root 管理器差异、是否需要刷机详解 |
| [docs/03-安装步骤.md](docs/03-安装步骤.md) | 完整分步操作（含命令） |
| [docs/04-验证与使用.md](docs/04-验证与使用.md) | 验证、日常用法、`root_run` 工具、面板 |
| [docs/05-经验教训与踩坑.md](docs/05-经验教训与踩坑.md) | **必读**：本次安装的真实坑与解法 |
| [docs/06-故障排查.md](docs/06-故障排查.md) | 心跳没有、桥未连接、版本不兼容等 |
| [scripts/check-env.sh](scripts/check-env.sh) | 一键自检（root、模块文件、心跳、验证） |
| [scripts/fix-module-files.sh](scripts/fix-module-files.sh) | 一键补齐模块缺失文件（针对 3 文件坑） |

---

## 七、三条最容易踩的坑（先记住）

1. **Hybrid Mount 只落地 3 个文件**：SukiSU 用 Hybrid Mount 元模块安装时，可能只把 `module.prop / skip_mount / uninstall.sh` 复制进模块目录，**漏掉 `service.sh` 和 `dsh-root.sh`** → 守护不启动、永远没有心跳。解法：从模块 zip 补齐到 8 个文件并 `chmod 755 *.sh`。
2. **插件版本豁免**：`local-root-bridge@1.1.0` 声明 `engines.dsh < 0.3.0`，在 `dsh 0.3.0-rc.x` 会被拒，需要 `dsh plugin allow-version ... --accept-risk` 再 add。
3. **proot 里的 root 是假的**：Ubuntu(proot) 里 `uid=0` 但 `CapEff=0`，改不了 `/system`、读不到 `/data/adb`；真正以 root 执行必须走模块守护或 `adb shell su`。别拿 proot 的 `id` 判断"有没有 root"。

---

## 八、安全与边界

- root 桥**不开任何网络端口、不联网**，只在本地 `/root/rootctl` 目录与 App 交换脚本和结果。
- 它给的是**完整的 root 能力**——AI 拿到 root 后能做的事等于你在终端里 `su` 能做的事。请只在你自己的设备上使用，并对 AI 下达的 root 命令保持审阅。
- 模块所有状态只写 App 私有目录与 `/data/adb`，**不写系统分区**，卸载/禁用模块即断开。

---

## 九、致谢

- 模块本体：**Dainric**（DSH Root Bridge）
- KernelSU/临时 root/Android13+ 适配与整合包：酷安 **笔画丶**（[原帖](https://www.coolapk.com/feed/75380610)）
- 本指南：基于真机实测整理，补充了整合包"安装说明.md"未展开的踩坑与准备工作。

## 十、License

文档采用 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)；脚本采用 MIT。模块与整合包的版权归原作者所有。
