# MenuBarSpeed 🚀

一个极其轻量、纯粹的 macOS 顶部菜单栏实时网速计。无 Xcode 依赖，纯 Swift 原生打造。

## ✨ 特性
- **超轻量**：没有臃肿的 UI，不占用额外的系统常驻内存。
- **零依赖**：不需要下载庞大的 Xcode（30GB+），利用 Mac 自带环境一键编译。
- **不抖动**：采用固定宽度框（155pt）和等宽字体设计，完美解决菜单栏图标左右跳动的问题。
- **无感能耗**：工业级 1.0s 刷新率，CPU 占用率低于 0.1%，对电池续航零影响。

## 🛠️ 编译与运行

无需配置任何环境，打开终端（Terminal）执行以下命令即可：

```bash
# 克隆仓库并进入目录
git clone [https://github.com/MonaLisa1028/MenuBarSpeed.git](https://github.com/MonaLisa1028/MenuBarSpeed.git)
cd MenuBarSpeed

# 编译成原生二进制程序
xcrun -sdk macosx swiftc -O -o MenuBarSpeed main.swift

# 后台运行
./MenuBarSpeed &
```

## 📦 封装为独立 App

如果你想把它放入 Mac 的“应用程序”中，可以执行以下命令为其打包：

```bash
mkdir -p "网速计.app/Contents/MacOS"
mv MenuBarSpeed "网速计.app/Contents/MacOS/网速计"
echo '<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "[http://www.apple.com/DTDs/PropertyList-1.0.dtd](http://www.apple.com/DTDs/PropertyList-1.0.dtd)"><plist version="1.0"><dict><key>CFBundleExecutable</key><string>网速计</string><key>CFBundlePackageType</key><string>APPL</string></dict></plist>' > "网速计.app/Contents/Info.plist"
```

![image-20260521160928534](./assets/image-20260521160928534.png)

![image-20260521161146208](./assets/image-20260521161146208.png)



## 退出选择即可：快捷command+Q

![image-20260521161923102](./assets/image-20260521161923102.png)
