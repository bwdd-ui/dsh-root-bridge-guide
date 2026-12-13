# 02 · 硬件条件与 Root 管理器

## 一、硬件门槛

root 桥本身很轻（模块 < 10 KB，守护是一个 shell 脚本），对硬件几乎没有要求。真正的门槛是**"这台手机能不能 root"**。

| 项 | 最低 | 实测环境 |
|---|---|---|
| CPU 架构 | ARM64（arm64-v8a） | aarch64 |
| Android | **13+**（整合包声明） | Android 17 / HyperOS 4.0 (V816) |
| 内核 | 能跑 KernelSU/SukiSU/Magisk 的任意内核 | 6.12.69-android16-6 |
| 存储 | 几百 KB（模块 + 脚本） | — |
| Root | **必须已有 root** | SukiSU Ultra v4.3.0-r2（LKM 模式） |

> 结论：**能不能装，取决于你的手机够不够格 root，而不是配置高低。** 一台千元机只要 root 了就能装；旗舰机没 root 也同样装不了。

## 二、需要什么 root 管理器

四种都可以，模块格式兼容 **KernelSU 系**：

| 管理器 | 支持 | 备注 |
|---|---|---|
| **SukiSU Ultra** | ✅ 实测通过 | KernelSU 分支；模块目录同为 `/data/adb/modules`；本次 v4.3.0-r2 |
| **KernelSU** | ✅ | 模块机制同源 |
| **Magisk** | ✅ | 模块兼容（`customize.sh`/`update-binary` 已做兼容） |
| **APatch** | ✅（一般） | 同为 KernelSU 系内核方案 |

### 各管理器要注意的点

- **SukiSU / KernelSU**：刷模块时如果装了 **Hybrid Mount 元模块**，可能出现"只复制 3 个文件"的问题（见 [05-经验教训](05-经验教训与踩坑.md)）。**刷完必须核对模块目录文件数。**
- **Magisk**：走 `customize.sh` / `update-binary`，安装后一般文件齐全；仍建议核对。
- **"传统 SU 命令支持"**：KernelSU 系默认用 `ksud` 放行，`/system/bin/su` 可能不存在。如果你的工具链依赖 `/system/bin/su`，在管理器设置里开启「传统 SU 命令支持」并**重启**。

## 三、要不要刷机？详解

### 情况 A：手机已经 root（绝大多数问这个项目的人）

**不需要刷机。** 你已经有 KernelSU/SukiSU/Magisk/APatch 在跑，root 桥只是"再装一个模块 + 重启"。本项目所有步骤都在这个前提下。

判断方法：能看到 root 管理器 App 且模块能用、`su -c id` 返回 0 → 情况 A。

### 情况 B：手机还没 root

**需要先 root，而 root 一般就要"刷机"。** 但这一步与本项目无关，属于前置工程：

- **KernelSU / SukiSU（LKM 模式）**：解锁 Bootloader → 从固件提取 `init_boot.img` → 用管理器修补 → `fastboot flash init_boot` → 重启。**只动 init_boot，别碰 boot/vbmeta。**
- **Magisk**：解锁 BL → 修补 `boot.img` 或 `init_boot.img` → fastboot 刷入。
- **APatch**：类似，补丁 boot。

前提条件（以小米/HyperOS 为例，各厂商不同）：

- 解锁 Bootloader 通常需要账号等级、答题、绑定后等待期（小米 HyperOS 需社区 5 级 + 7 天）、Windows 解锁工具；
- **fastboot 刷机要接另一台电脑**——手机自己跑 proot 是"自己刷不了自己"的。

> 所以：**没 root 的人，先把 root 搞定（那是另一套刷机流程），再回来装 root 桥。** 本项目不负责教你刷 root。

## 四、一些现实提醒

- **解锁 BL / 刷 root 会清数据、影响保修、可能触发部分 App（银行、支付、部分游戏）的完整性检测**。这是 root 本身的代价，不是 root 桥带来的。
- root 桥**不改系统分区**，卸载/禁用模块即可完全断开，相对"温和"。
- 部分 ROM（尤其魔改/第三方）可能改动了 DSH Go 的包名，若是非官方包，需要改守护脚本里的 `APP_PKG`（见 [05](05-经验教训与踩坑.md)）。
