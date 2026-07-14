# LPM Note 🎙️

> **语音优先 · 零摩擦 · 本地优先** — 打开即说，你的个人记忆助理。

LPM Note 是一款面向 Android 的离线语音速记应用。说出想法 → 本地存储 → 模糊搜索（拼音）→ 未来系统提醒。一切数据保存在本地，不支持联网同步，模型按需下载。

---

## ✨ 特性

- 🎤 **语音输入** — 使用阿里达摩院 SenseVoice 离线语音识别引擎（239MB int8 模型，按需下载），支持中/英/日/韩/粤
- ✍️ **文字录入** — 不想说话？打字输入也可以
- 🔍 **拼音模糊搜索** — 支持原文、全拼、首字母三列匹配，搜"hh"也能找到"计划"
- 🏷️ **标签与时间提示** — 记录自动提取时间信息和标签（开发中）
- 🌙 **Material Design 3** — 深色主题，圆角毛玻璃设计
- 📦 **本地存储** — SQLite，数据不出设备

## 📱 截图

*(暂无截图，等你来拍)*

## 🛠️ 技术栈

| 组件 | 方案 |
|------|------|
| 框架 | Flutter 3.44.6, Dart 3.4+ |
| UI | Material Design 3, Dark theme |
| 存储 | SQLite (sqflite) |
| 离线语音 | sherpa_onnx 1.13.4 + SenseVoice int8 |
| 拼音搜索 | lpinyin |
| 录音 | record |
| 目标平台 | Android (HyperOS, minSdk 30) |

## 🚀 快速开始

### 前置要求

- Flutter SDK >= 3.12
- Android 设备或模拟器（API 30+）
- ADB 连接（真机需开启 USB 调试）

### 运行

```bash
# 克隆仓库
git clone https://github.com/LingYiWu015/lpm_note.git
cd lpm_note

# 获取依赖
flutter pub get

# 运行（需要连接设备）
flutter run
```

> **首次使用**：在设置页下载语音模型（约 239MB，建议 Wi-Fi）。

### 代理配置（可选）

如果你需要走代理下载模型或依赖：

```powershell
$env:HTTP_PROXY="http://127.0.0.1:7897"
$env:HTTPS_PROXY="http://127.0.0.1:7897"
```

## 📁 项目结构

```
lib/
├── main.dart                   # 入口 + MainShell 底部导航
├── models/note.dart            # Note 数据模型
├── data/
│   ├── database_helper.dart    # SQLite 单例
│   └── note_repository.dart    # CRUD + 拼音搜索
├── services/
│   ├── speech_service.dart     # Sherpa-ONNX 离线语音引擎
│   └── model_downloader.dart   # 模型下载管理
└── pages/
    ├── home_page.dart          # 首页：输入卡 + 语音按钮
    ├── entries_page.dart       # 记录：搜索 + 列表
    └── settings_page.dart      # 设置：模型管理 + 统计
```

## 🗺️ 开发路线

| Sprint | 内容 | 状态 |
|--------|------|------|
| 0 | 环境搭建 | ✅ |
| 1 | 数据层 + UI + 搜索 | ✅ |
| 2 | 语音输入 (Sherpa-ONNX) | ✅ |
| 3 | 时间解析 + 标签 | ⬅️ 进行中 |
| 4 | 系统通知 + 提醒 | ❌ |
| 5 | 导出 .md + 打磨 | ❌ |

## 📄 许可证

[MIT](LICENSE)

---

*用 LPM Note，随时随地把想法变成文字。*
