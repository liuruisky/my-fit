# myfit

个人自用的锻炼与饮食记录 App。第一版是本地应用：数据存在本机，不需要账号，也不连接服务器。

## 这一版做什么

- iPhone 与 Android，同一套 Flutter 界面，简体中文
- 底部四个入口：今日 / 锻炼 / 饮食 / 我的
- 动作库、一次训练多个动作、正计时 / 倒计时、暂停继续、补记、编辑删除
- 热量按 MET × 体重 × 时长估算，可改成手动值，并标明来源
- 按早餐 / 午餐 / 晚餐 / 加餐记账；食物库会记住你改过的营养；历史餐次保存当时快照
- 手动记录体重和围度
- 本地提醒：锻炼、记餐、称重
- 按日查看、按关键词搜索食物
- 体重、围度、每日摄入曲线
- 本地 SQLite（Drift），预置少量常见动作和食物

第一版不做：

- 服务器、账号、同步
- 苹果健康 / Health Connect 读取

单位默认：kg、cm、千卡。热量必填，蛋白质 / 碳水 / 脂肪可选。每日热量目标可空。

## 以后加服务器

页面只通过仓库读写数据，见 `lib/data/repositories/`。远程同步的预留位置在 `lib/data/remote/sync_boundary.dart`。现在使用 `DisabledRemoteSyncGateway`，不会访问网络。以后加服务器时，在仓库层接入同步即可，不必先改四个 Tab 的记账流程。

健康读取接口在 `lib/health/health_reader.dart`，当前是空实现。

## 本地运行

需要 Flutter 3.50 或相近的稳定版。

```bash
flutter pub get
dart run build_runner build
flutter run
```

检查：

```bash
flutter analyze
flutter test
```

计时按开始时间戳计算。锁屏或切走后再回来，时长仍按真实经过时间显示。
