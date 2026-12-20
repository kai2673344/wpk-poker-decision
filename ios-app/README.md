# 云端打包 + 侧载 iPhone（无需本机装 Xcode）

> 目标：在 **Windows** 电脑上，把「WePoker 决策助手」装进 iPhone。
> 思路：**GitHub Actions 云端 macOS 编译出 .ipa → Sideloadly 侧载进手机**。
> 全程不需要你本地有 Mac/Xcode。

---

## 一、仓库结构（你要推上 GitHub 的东西）

```
你的仓库根/
├── .github/
│   └── workflows/
│       └── build-ipa.yml      # 云端编译 workflow
└── ios-app/
    ├── project.yml            # xcodegen 工程配置
    ├── PokerCore.swift        # 扑克评估 + 胜率 + 决策
    ├── ContentView.swift      # SwiftUI 界面 + @main
    └── README.md
```

> 本机已生成好这些文件，位置在 `wpk/.github/workflows/build-ipa.yml` 和 `wpk/ios-app/`。

---

## 二、第一步：推到 GitHub（5 分钟）

1. 注册/登录 [GitHub](https://github.com)；
2. 新建仓库（**Public 公开**，免费额度用 macOS 才不超限）；
3. 把上面的目录结构推上去。最简单：在 GitHub 网页上
   「Add file → Upload files」，把 `.github` 和 `ios-app` 两个文件夹一起拖进去，commit。

---

## 三、第二步：触发云端编译

1. 进你的仓库 → **Actions** 标签页；
2. 左侧找 **Build iOS IPA** → 右侧 **Run workflow** → 绿色按钮再点一次；
3. 等 5–8 分钟（macOS 环境启动 + 编译），跑完显示绿色 ✓。

---

## 四、第三步：下载 .ipa

1. 进那次运行记录，翻到底部 **Artifacts**；
2. 下载 **PokerDecision-ipa**（一个 zip）；
3. 解压得到 `PokerDecision.ipa`。

---

## 五、第四步：Sideloadly 侧载进 iPhone

1. Windows 下载安装 **Sideloadly**（官网 sideloadly.io）；
2. 数据线连 iPhone，打开 Sideloadly；
3. 拖入 `PokerDecision.ipa`；
4. 登录你的 **Apple ID**（免费即可）；
5. 点 **Start**，等待签名 + 安装；
6. 手机上：设置 → 通用 → VPN与设备管理 → 信任你的开发者证书；
7. 打开 App 使用。

> ⚠️ 免费 Apple ID 签名 **7 天失效**，到期重新连 Sideloadly 装一次即可。
> 若 Sideloadly 提示 bundle id 冲突，可在其界面把 Bundle ID 改成 `com.pokerdecision.assistant2` 之类的唯一值。

---

## 六、以后改了代码怎么重新出包

- 直接 push 改动到 `ios-app/`（或手动 Run workflow），云端自动重编，重新下载 ipa 侧载即可。
- 已配置：push 到 `main` 且改动 `ios-app/**` 会自动触发。

---

## 七、这个 App 能做什么 / 不能做什么

- ✅ 点选自己的手牌 + 公共牌，输入底池/跟注额，算出**胜率**和 **fold/call/raise 建议**；
- ✅ 装进 iPhone 后**离线可用**；
- ❌ 不能自动读取 WePoker 屏幕（未越狱 iOS 沙盒禁止 App 读其它 App 画面）；
- ❌ 不能自动点下注按钮（未越狱 iOS 禁止注入触摸）。

想要**全自动**（自动读牌 + 自动点），仍只有：电脑端投屏方案（`capture.py`/`assist.py`），或换 Android 模拟器（Frida 全套已备好）。
