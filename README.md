# ResolutionGuard（分辨率守护 · RootHide 隐根版）

面向 **iPhone 14 Pro / A16 / iOS 16.2 / RootHide 越狱** 的分辨率守护 tweak。
面板仅提供两个选项：**本机原生分辨率**、**iPhone 14 Pro Max 2796×1290**。

> 当前版本 **1.3.0**（B 版常驻 hook 守护）。旧版 1.2.4 事件驱动实现见独立仓库。

## 行为

- 选择 **iPhone 14 Pro Max**：立即写入并生效；守护开启后，hook 取值链路常驻，系统每次读取画布尺寸都按 14 Pro Max 返回，即使被其他工具还原，下次读取即自动恢复，无需手动重设。
- 选择 **本机原生分辨率**：删除自定义配置、恢复原生，不再守护。
- 已是目标值时不重复写、不重启显示栈。

## 目录结构

```
ResolutionGuard-CI/
├── main.m                          # constructor：安装 hook、注册面板通知
├── Makefile                        # 主 tweak；SUBPROJECTS=Preferences；roothide scheme；arm64/arm64e fat
├── control                         # 依赖 firmware>=15.0、ellekit|mobilesubstrate、preferenceloader
├── Tweak/
│   ├── ResolutionGuard.plist       # Filter: com.apple.springboard + backboardd
│   ├── resolutionguard.entitlements # 仅 platform-application
│   └── ResolutionGuard/
│       ├── RGPreferences.h/.m      # 偏好持久化（selection / guardEnabled）
│       ├── RGResolution.h/.m        # graphics plist 读写、校验、apply/restore、重载显示栈
│       ├── RGProvider.h/.m         # 面板触发的立即动作（应用 / 还原）
│       ├── RGHook.h/.m             # B 版常驻守护：hook 画布尺寸取值函数
│       └── RGLogger.h/.m           # NSLog + 文件双写
├── Preferences/                     # 设置面板子项目（PreferenceBundle）
│   ├── RGRootListController.h/.m
│   ├── Root.plist
│   └── Info.plist
└── layout/Library/PreferenceLoader/Preferences/ResolutionGuard.plist
```

## 守护机制（B 版 · 取值链路 hook）

1. **Hook 取值函数**：注入后 hook
   `_CFPreferencesGetAppIntegerValueWithContainer`。
2. **按偏好返回**：系统读取 `com.apple.iokit.IOMobileGraphicsFamily` 的
   `canvas_height` / `canvas_width` 时，若偏好选中 14 Pro Max 且守护开启，
   直接返回 2796 / 1290；其余键与其他 domain 放行原函数。
3. **不依赖事后补写**：不写系统文件、不杀进程、不轮询；respring 后 dylib 重新注入、
   hook 重新挂回，下次读取即为目标值。
4. **立即生效**：选择 14 Pro Max 时写入 plist → 清 cfprefsd 缓存 → 重启 backboardd
   带动 SpringBoard 重载（仅切换当下一次）。

## 偏好键（bundle `com.lcy.resolutionguard`）

| 键 | 含义 | 默认 |
| --- | --- | --- |
| `selection` | `original`（原生，不守护）/ `iphone14promax`（2796×1290，守护） | iphone14promax |
| `guardEnabled` | 守护开关：关闭后 hook 放行原函数 | YES |

## 编译（GitHub Actions macOS runner + roothide 版 Theos）

> arm64e 新 ABI 切片只能在 macOS + Xcode 的 ld64 上编译；Linux 交叉编译已验证不可行。

```bash
make clean
make package FINAL=1 THEOS_PACKAGE_SCHEME=roothide
```

关键编译配置：

- `ARCHS = arm64 arm64e`，`TARGET = iphone:clang:latest:15.0`
- `THEOS_PACKAGE_SCHEME=roothide`
- entitlements 仅 `platform-application`

## 安装 / 回滚

- 安装：包管理器安装 deb，或 `dpkg -i` 后 respring；「设置」内出现「分辨率守护」入口。
- 还原原生：面板选择「本机原生分辨率」；也可手动删除
  `/private/var/mobile/Library/Preferences/com.apple.iokit.IOMobileGraphicsFamily.plist` 后 respring。
- 卸载：包管理器卸载即可；若残留 plist，按上一条手动删除。

## 风险与注意

- 改分辨率属于修改显示栈配置；切换当下会短暂重载 backboardd/SpringBoard（屏幕闪一下），常驻守护本身不触发重载。
- 本插件不读取其他 App 容器，entitlements 仅授予 platform-application。

## 许可证

[GNU General Public License v3.0](LICENSE) · Copyright (c) 2026 lcy

## 免责声明

本项目仅供学习与研究交流使用。修改显示栈与分辨率存在风险，一切操作及后果由使用者自行承担；作者不对任何设备损坏、数据损失或由此引发的其他后果负责。
