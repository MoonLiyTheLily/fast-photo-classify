本项目不含有人工编写的代码。

This project does not contain human-written code.

# 速理 Fastphoto

一款面向 Android 的本地照片整理应用，用滑动选择和拖放操作，把照片整理到手机上的真实相册目录。Flutter 负责界面，Kotlin 通过 Android MediaStore 处理照片。支持 Android 11 及以上版本。

## 功能

- **快速选择**：长按并滑动以批量选取，反向滑动可撤回；也可按日期整组选取。
- **拖放整理**：将照片堆拖入目标相册，支持多指滚动、边缘自动滚动和按钮操作。
- **移动与复制**：默认移动原图，也可保留原图并创建副本；同名文件不会被覆盖。
- **整理范围与方案**：设置源相册、目标相册和归类规则，保存常用方案。
- **相册浏览**：搜索、新建和浏览相册，按拼音或最近更新排序。
- **照片预览**：翻页、缩放、查看详情和拍摄位置。
- **个性化设置**：中英文、明暗主题、网格密度、日期分组和四向整理面板。

## 使用方式

1. 授予照片访问权限。Android 14 及以上可以只授权部分照片。
2. 长按未选照片并滑动以连续选取，松手后可点复选框调整。
3. 长按已选照片，将照片堆拖入相册；也可点击底部“放入相册”。
4. 按系统提示确认移动授权。取消操作后，未处理照片仍保持选中。

长按“待整理”设置源相册，长按“已整理”设置目标相册。归类规则决定照片是否算已整理；选择源或目标本身不会改变归类状态。

## 隐私

照片只在本机整理，应用不上传照片，也不获取实时定位。查询地名和打开地图可能使用网络，并将坐标交给系统地址服务或地图服务。

## 构建与运行

已验证环境为 Flutter 3.47.5、Dart 3.13.4 和 Android SDK 36。

```sh
flutter pub get
flutter run
```

构建 Release APK：

```sh
flutter build apk --release --split-per-abi --target-platform android-arm64
```

产物位于 `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`。CI 会将其重命名为 `fastphoto-<版本>+<构建号>-arm64-v8a.apk`。

## 检查与自动构建

```sh
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
```

[check.yml](.github/workflows/check.yml) 在 main 的 push、以 main 为目标的 PR 或 main 上的手动运行时执行检查，并上传保留 14 天的 Release APK。

`integration_test/media_roundtrip_test.dart` 会真实移动和复制照片，只能在准备好的隔离模拟器中运行，不要用于日常手机。

## 自动发布

[release.yml](.github/workflows/release.yml) 由 `vX.Y.Z` 标签触发，标签必须指向已经进入 main 的提交。版本号和构建号均直接使用 `pubspec.yaml` 的 `version`，不再用 Actions 运行序号覆盖；标签中的 `X.Y.Z` 必须与 `+` 前部分一致。

例如 `pubspec.yaml` 为 `version: 0.4.0+8` 时，应使用 `v0.4.0`：

```sh
git switch main
git pull --ff-only
git tag v0.4.0
git push origin v0.4.0
```

发布记录名为 `FastPhoto 0.4.0`，安装包名为 `fastphoto-0.4.0+8-arm64-v8a.apk`。说明中会列出触发提交的标题、正文和 GitHub 生成的变更摘要。每次发布前应在 `pubspec.yaml` 中更新版本，构建号不能小于设备上已安装的版本。

## 项目结构

```text
lib/
  app/              # 应用初始化与主题
  data/             # Android 接口与缩略图缓存
  gallery/          # 图库、选择、手势与拖放面板
  l10n/             # 翻译资源与生成的本地化代码
  models/           # 照片、设置与整理方案
  organizer/        # 整理范围、相册选择与方案
  preview/          # 照片预览与详情
  settings/         # 设置状态与界面
  shared/           # 共用组件与交互参数
android/            # Kotlin MediaStore 实现
test/               # 核心回归测试
integration_test/   # Android 原生集成测试
```

新增界面文案时，在 `lib/l10n/app_en.arb` 中定义键名并补充其他语言，通过 `AppLocalizations` 读取。`flutter pub get` 和构建会自动生成本地化代码，生成目录不提交到仓库。

## 当前限制

- 仅提供 arm64-v8a 的 Android APK，且只处理照片；不支持视频、云相册、内容去重、批量重命名或删除。
- 整理目标限于可写入的 `Pictures/` 和 `DCIM/` 目录。
- 跨存储卷移动暂不支持，可改用复制。
- 只识别应用自身记录的副本关系，不推断其他软件创建的副本。
- 大图预览会限制解码尺寸，不修改原图。

## 问题反馈

可通过 GitHub Issues 反馈问题。请附应用版本、Android 版本、复现步骤和预期表现；截图应避免包含私人照片或位置信息。
