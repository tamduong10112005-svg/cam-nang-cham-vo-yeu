import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/alarm_service.dart';
import '../../core/app_update_service.dart';
import '../../core/backup_share.dart';
import '../../core/local_store.dart';
import '../../core/notification_service.dart';
import '../../core/safety_backup.dart';
import '../../core/security.dart';
import '../../shared/widgets.dart';
import 'update_download_dialog.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.store});
  final LocalStore store;

  /// Phiên bản của bản cài hoặc bản web đang chạy.
  static final Future<String> _versionName = AppUpdateService.currentVersion;
  static bool _updateCheckInProgress = false;
  static const _fonts = <String, String>{
    'Roboto': 'Roboto',
    'Noto Sans': 'Noto Sans',
    'serif': 'Serif',
    'sans-serif': 'Sans serif',
    'monospace': 'Monospace',
    'Tinos': 'Tinos',
    'Alfa Slab One': 'Alfa Slab One',
    'Nunito Sans': 'Nunito Sans',
    'Coiny': 'Coiny',
    'Patrick Hand': 'Patrick Hand',
    'Jura': 'Jura',
    'Bevan': 'Bevan',
    'Sigmar One': 'Sigmar One',
  };
  static const _themeColors = <(String, int)>[
    ('Hồng', 0xFFB85F7D),
    ('Tím', 0xFF8156C5),
    ('Xanh dương', 0xFF3979B8),
    ('Xanh lá', 0xFF43866B),
    ('Cam đào', 0xFFD27B56),
    ('Đỏ rượu', 0xFF9B4E62),
  ];

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: store,
        builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            children: [
              const PageHeading(
                  eyebrow: 'Không gian của hai người',
                  title: 'Hồ sơ',
                  subtitle: 'Cá nhân hóa cách cẩm nang đồng hành.'),
              SoftCard(
                  child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                          backgroundColor: Color(0xFFF5DCE5),
                          child:
                              Icon(Icons.favorite, color: Color(0xFFB85F7D))),
                      title: const Text('Tên gọi thân mật',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(store.nickname.isEmpty
                          ? 'Chưa thêm'
                          : store.nickname),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _editNickname(context))),
              const SizedBox(height: 10),
              SoftCard(
                  child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.palette_outlined,
                          color: Color(store.themeColorValue)),
                      title: const Text('Màu giao diện',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(_themeColors
                              .where((item) => item.$2 == store.themeColorValue)
                              .map((item) => item.$1)
                              .firstOrNull ??
                          'Tùy chỉnh'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _chooseThemeColor(context))),
              const SizedBox(height: 10),
              SoftCard(
                  child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.wallpaper_outlined),
                      title: const Text('Ảnh nền giao diện',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(store.wallpaperPath == null
                          ? 'Dùng màu giao diện'
                          : 'Đang dùng ảnh từ thư viện'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _editWallpaper(context))),
              const SizedBox(height: 10),
              SoftCard(
                  child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.brightness_6_outlined,
                          color: Color(0xFFB85F7D)),
                      title: const Text('Chế độ sáng / tối',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(_themeModeLabel(store.themeModeSetting)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _chooseThemeMode(context))),
              const SizedBox(height: 10),
              SoftCard(
                  child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.text_fields,
                          color: Color(0xFFB85F7D)),
                      title: const Text('Màu chữ và phông chữ',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(store.fontFamily),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _editTextStyle(context))),
              const SizedBox(height: 10),
              SoftCard(
                  child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.format_quote,
                          color: Color(0xFFB85F7D)),
                      title: const Text('Câu nói trên trang chủ',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                          '${store.dailyMessages.length} câu luân phiên mỗi ngày'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _editDailyMessages(context))),
              const SizedBox(height: 14),
              const SectionLabel('Thông báo'),
              const SizedBox(height: 10),
              SoftCard(
                  child: Column(children: [
                Text(
                    'Bật nhóm muốn nhận và đặt giờ mặc định; từng lịch có thể chọn giờ riêng.',
                    style:
                        TextStyle(color: Colors.brown.shade400, fontSize: 12)),
                _notificationSwitch(context, 'season',
                    'Gợi ý chăm sóc theo mùa', Icons.wb_sunny_outlined),
                _notificationSwitch(
                    context, 'cycle', 'Nhắc chu kỳ', Icons.water_drop_outlined),
                _notificationSwitch(context, 'anniversary', 'Kỷ niệm',
                    Icons.celebration_outlined),
                _notificationSwitch(context, 'health', 'Sức khỏe',
                    Icons.health_and_safety_outlined),
                _notificationSwitch(
                    context, 'task', 'Việc chăm sóc', Icons.checklist),
                const Divider(),
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading:
                        const Icon(Icons.schedule, color: Color(0xFFB85F7D)),
                    title: const Text('Giờ nhắc mặc định'),
                    subtitle: Text(
                        '${store.reminderHour.toString().padLeft(2, '0')}:${store.reminderMinute.toString().padLeft(2, '0')}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _editDefaultReminderTime(context)),
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_month,
                        color: Color(0xFFB85F7D)),
                    title: const Text('Các tháng mùa mưa'),
                    subtitle:
                        Text(store.seasonMonths.map((m) => 'T$m').join(', ')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _editSeasonMonths(context)),
              ])),
              const SizedBox(height: 14),
              const SectionLabel('Sao lưu dữ liệu'),
              const SizedBox(height: 10),
              SoftCard(
                  child: Column(children: [
                const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.phone_android, color: Color(0xFFB85F7D)),
                      SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text('Dữ liệu chỉ lưu trên thiết bị',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                            SizedBox(height: 5),
                            Text(
                                'Ứng dụng không gửi dữ liệu lên máy chủ. Tệp sao lưu chứa dữ liệu cá nhân; hãy lưu ở nơi riêng tư.',
                                style: TextStyle(height: 1.4)),
                          ])),
                    ]),
                const Divider(height: 24),
                Row(children: [
                  Expanded(
                      child: OutlinedButton.icon(
                          onPressed: () => _export(context),
                          icon: const Icon(Icons.ios_share),
                          label: const Text('Tạo bản sao lưu'))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: OutlinedButton.icon(
                          onPressed: () => _import(context),
                          icon: const Icon(Icons.restore),
                          label: const Text('Khôi phục'))),
                ]),
              ])),
              const SizedBox(height: 14),
              const SectionLabel('Khóa ứng dụng'),
              const SizedBox(height: 10),
              SoftCard(
                  child: Column(children: [
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.pin_outlined,
                        color: Color(0xFFB85F7D)),
                    title: Text(
                        store.hasPin ? 'Đổi hoặc tắt mã PIN' : 'Đặt mã PIN',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(store.hasPin
                        ? 'Ứng dụng yêu cầu mã khi mở lại'
                        : 'Khóa các ghi chú riêng tư'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _configurePin(context)),
                if (store.hasPin && !kIsWeb)
                  SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Mở khóa bằng sinh trắc học'),
                      subtitle:
                          const Text('Face ID / vân tay nếu thiết bị hỗ trợ'),
                      value: store.biometricEnabled,
                      onChanged: (v) => _setBiometric(context, v)),
              ])),
              const SizedBox(height: 14),
              SoftCard(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    const Text('CẨM NANG CHĂM VỢ YÊU',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, letterSpacing: .3)),
                    const SizedBox(height: 6),
                    Text(
                        'Hiểu nàng hơn – Yêu nàng đúng cách – Đồng hành trọn đời.',
                        style: TextStyle(color: Colors.brown.shade400)),
                    const SizedBox(height: 10),
                    if (kIsWeb)
                      const Text('Bản web · Lưu trữ riêng trên thiết bị')
                    else
                      FutureBuilder<String>(
                          future: _versionName,
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return const Text(
                                  'Không đọc được phiên bản · Lưu trữ cục bộ');
                            }
                            final version = snapshot.data;
                            if (version == null || version.isEmpty) {
                              return const Text(
                                  'Đang đọc phiên bản… · Lưu trữ cục bộ');
                            }
                            return Text('Phiên bản $version · Lưu trữ cục bộ');
                          }),
                    const Divider(height: 24),
                    ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.system_update_alt,
                            color: Color(0xFFB85F7D)),
                        title: const Text('Cập nhật ứng dụng',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: const Text(kIsWeb
                            ? 'Bản web tự cập nhật khi mở lại trang'
                            : 'Tự kiểm tra khi mở app hoặc tải bản mới từ GitHub'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => checkForUpdate(context, store: store)),
                    if (!kIsWeb)
                      SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Tự kiểm tra cập nhật'),
                          subtitle: const Text(
                              'Kiểm tra mỗi lần mở app hoặc quay lại app'),
                          value: store.autoUpdateCheck,
                          onChanged: (value) =>
                              store.saveAutoUpdateCheck(value)),
                    ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.privacy_tip_outlined,
                            color: Color(0xFFB85F7D)),
                        title: const Text('Chính sách quyền riêng tư'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _showPrivacyPolicy(context)),
                  ])),
              const SizedBox(height: 20),
              TextButton.icon(
                  onPressed: () => _confirmClear(context),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Xóa dữ liệu trên thiết bị'),
                  style: TextButton.styleFrom(
                      foregroundColor: Colors.red.shade700)),
            ]),
      );

  Future<void> _chooseThemeColor(BuildContext context) async {
    final selected = await showDialog<int>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Chọn màu giao diện'),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                Wrap(
                    spacing: 14,
                    runSpacing: 14,
                    children: _themeColors
                        .map((item) => Tooltip(
                              message: item.$1,
                              child: InkWell(
                                onTap: () => Navigator.pop(context, item.$2),
                                borderRadius: BorderRadius.circular(32),
                                child: CircleAvatar(
                                  radius: 25,
                                  backgroundColor: Color(item.$2),
                                  child: store.themeColorValue == item.$2
                                      ? const Icon(Icons.check,
                                          color: Colors.white)
                                      : null,
                                ),
                              ),
                            ))
                        .toList()),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                    onPressed: () async {
                      final value = await _pickAnyColor(context,
                          store.themeColorValue, 'Tùy chỉnh màu giao diện');
                      if (value != null && context.mounted) {
                        await store.saveThemeColor(value);
                        if (context.mounted) Navigator.pop(context, value);
                      }
                    },
                    icon: const Icon(Icons.colorize),
                    label: const Text('Chọn tùy ý trên dải màu')),
              ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Đóng'))
              ],
            ));
    if (selected != null) await store.saveThemeColor(selected);
  }

  static String _themeModeLabel(String value) => switch (value) {
        'light' => 'Nền sáng (trắng) – chữ tối',
        'dark' => 'Nền tối (đen) – chữ sáng',
        _ => 'Nền sáng (trắng) – chữ tối',
      };

  Future<void> _chooseThemeMode(BuildContext context) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final options = <(String, String, IconData)>[
          ('light', 'Sáng – nền trắng', Icons.light_mode_outlined),
          ('dark', 'Tối – nền đen', Icons.dark_mode_outlined),
        ];
        return AlertDialog(
          title: const Text('Chế độ sáng / tối'),
          content: Column(
              mainAxisSize: MainAxisSize.min,
              children: options.map((option) {
                final isSelected = store.themeModeSetting == option.$1;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(option.$3,
                      color: isSelected ? const Color(0xFFB85F7D) : null),
                  title: Text(option.$2),
                  trailing: isSelected
                      ? const Icon(Icons.check, color: Color(0xFFB85F7D))
                      : null,
                  onTap: () => Navigator.of(dialogContext).pop(option.$1),
                );
              }).toList()),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Đóng'))
          ],
        );
      },
    );
    if (selected != null) await store.saveThemeMode(selected);
  }

  Future<int?> _pickAnyColor(
      BuildContext context, int initial, String title) async {
    var hsv = HSVColor.fromColor(Color(initial));
    return showDialog<int>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
            builder: (context, setDialog) => AlertDialog(
                  title: Text(title),
                  content: SizedBox(
                      width: 360,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        LayoutBuilder(builder: (context, constraints) {
                          void pick(Offset point) =>
                              setDialog(() => hsv = hsv.withHue(
                                  (point.dx / constraints.maxWidth * 360)
                                      .clamp(0, 360)));
                          return GestureDetector(
                              onPanDown: (e) => pick(e.localPosition),
                              onPanUpdate: (e) => pick(e.localPosition),
                              child: SizedBox(
                                  height: 38,
                                  child: Stack(children: [
                                    Positioned.fill(
                                        child: DecoratedBox(
                                            decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                gradient: const LinearGradient(
                                                    colors: [
                                                      Colors.red,
                                                      Colors.yellow,
                                                      Colors.green,
                                                      Colors.cyan,
                                                      Colors.blue,
                                                      Colors.purple,
                                                      Colors.red
                                                    ])))),
                                    Align(
                                        alignment:
                                            Alignment(hsv.hue / 180 - 1, 0),
                                        child: Container(
                                            width: 22,
                                            height: 32,
                                            decoration: BoxDecoration(
                                                color: hsv.toColor(),
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                    color: Colors.white,
                                                    width: 3)))),
                                  ])));
                        }),
                        const SizedBox(height: 12),
                        Row(children: [
                          const SizedBox(width: 58, child: Text('Đậm nhạt')),
                          Expanded(
                              child: Slider(
                                  value: hsv.saturation,
                                  onChanged: (v) => setDialog(
                                      () => hsv = hsv.withSaturation(v))))
                        ]),
                        Row(children: [
                          const SizedBox(width: 58, child: Text('Sáng tối')),
                          Expanded(
                              child: Slider(
                                  value: hsv.value,
                                  onChanged: (v) =>
                                      setDialog(() => hsv = hsv.withValue(v))))
                        ]),
                        Container(
                            width: double.infinity,
                            height: 42,
                            decoration: BoxDecoration(
                                color: hsv.toColor(),
                                borderRadius: BorderRadius.circular(12))),
                      ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const Text('Hủy')),
                    FilledButton(
                        onPressed: () => Navigator.pop(
                            dialogContext, hsv.toColor().toARGB32()),
                        child: const Text('Chọn màu')),
                  ],
                )));
  }

  Future<void> _editWallpaper(BuildContext context) => showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var busy = false;
          String? error;
          return StatefulBuilder(builder: (context, setDialog) {
            Future<void> save({required bool remove}) async {
              setDialog(() {
                busy = true;
                error = null;
              });
              try {
                if (remove) {
                  await store.saveWallpaper(null);
                } else {
                  final photo = await ImagePicker().pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 1600,
                      maxHeight: 1600,
                      imageQuality: 80);
                  if (!dialogContext.mounted) return;
                  if (photo == null) {
                    setDialog(() => busy = false);
                    return;
                  }
                  await store.saveWallpaper(await photo.readAsBytes());
                }
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              } catch (_) {
                if (dialogContext.mounted) {
                  setDialog(() {
                    busy = false;
                    error = 'Không lưu được ảnh nền. Vui lòng thử lại.';
                  });
                }
              }
            }

            return PopScope(
              canPop: !busy,
              child: AlertDialog(
                title: const Text('Ảnh nền giao diện'),
                content: busy
                    ? const LinearProgressIndicator()
                    : error == null
                        ? null
                        : Text(error!),
                actions: [
                  TextButton(
                      onPressed:
                          busy ? null : () => Navigator.pop(dialogContext),
                      child: const Text('Đóng')),
                  if (store.wallpaperPath != null)
                    TextButton(
                        onPressed: busy ? null : () => save(remove: true),
                        child: const Text('Dùng màu nền')),
                  FilledButton(
                      onPressed: busy ? null : () => save(remove: false),
                      child: const Text('Chọn ảnh')),
                ],
              ),
            );
          });
        },
      );

  Future<void> _editTextStyle(BuildContext context) async {
    final result = await showDialog<({int color, String font})>(
        context: context,
        builder: (dialogContext) {
          var color = store.textColorValue;
          var font = _fonts.containsKey(store.fontFamily)
              ? store.fontFamily
              : 'Roboto';
          return StatefulBuilder(
              builder: (context, setDialog) => AlertDialog(
                    title: const Text('Màu chữ và phông chữ'),
                    content: SingleChildScrollView(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      if (Theme.of(context).brightness == Brightness.dark)
                        const ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.dark_mode_outlined),
                            title: Text('Màu chữ'),
                            subtitle: Text(
                                'Chế độ tối dùng màu chữ sáng tự động để đủ tương phản'))
                      else
                        ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Màu chữ'),
                            leading:
                                CircleAvatar(backgroundColor: Color(color)),
                            trailing: const Icon(Icons.colorize),
                            onTap: () async {
                              final chosen = await _pickAnyColor(
                                  context, color, 'Chọn màu chữ');
                              if (chosen != null) {
                                setDialog(() => color = chosen);
                              }
                            }),
                      DropdownButtonFormField<String>(
                          initialValue: font,
                          decoration:
                              const InputDecoration(labelText: 'Phông chữ'),
                          isExpanded: true,
                          items: [
                            for (final entry in _fonts.entries)
                              DropdownMenuItem(
                                  value: entry.key,
                                  child: Text(entry.value,
                                      style: TextStyle(fontFamily: entry.key))),
                          ],
                          onChanged: (value) {
                            if (value != null) setDialog(() => font = value);
                          }),
                      const SizedBox(height: 12),
                      Text('Cẩm nang chăm vợ yêu',
                          style: TextStyle(fontFamily: font)),
                    ])),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text('Hủy')),
                      FilledButton(
                          onPressed: () => Navigator.pop(
                              dialogContext, (color: color, font: font)),
                          child: const Text('Lưu'))
                    ],
                  ));
        });
    if (result != null) {
      await store.saveTextColor(result.color);
      await store.saveFontFamily(result.font);
    }
  }

  Future<void> _editDailyMessages(BuildContext context) async {
    final greeting = TextEditingController(text: store.homeGreeting);
    final messages = store.dailyMessages
        .map((text) => TextEditingController(text: text))
        .toList();
    final save = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
            builder: (context, setDialog) => AlertDialog(
                  title: const Text('Câu nói trên trang chủ'),
                  content: SizedBox(
                      width: 440,
                      child: SingleChildScrollView(
                          child: Column(children: [
                        TextField(
                            controller: greeting,
                            decoration: const InputDecoration(
                                labelText: 'Câu chào ở đầu trang')),
                        const SizedBox(height: 12),
                        for (var i = 0; i < messages.length; i++)
                          Row(children: [
                            Expanded(
                                child: TextField(
                                    controller: messages[i],
                                    maxLines: 2,
                                    decoration: InputDecoration(
                                        labelText: 'Câu ${i + 1}'))),
                            IconButton(
                                tooltip: 'Xóa câu',
                                onPressed: () => setDialog(() {
                                      messages.removeAt(i).dispose();
                                    }),
                                icon: const Icon(Icons.remove_circle_outline))
                          ]),
                        Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                                onPressed: () => setDialog(() =>
                                    messages.add(TextEditingController())),
                                icon: const Icon(Icons.add),
                                label: const Text('Thêm câu')))
                      ]))),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('Hủy')),
                    FilledButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: const Text('Lưu'))
                  ],
                )));
    if (save == true) {
      await store.saveDailyContent(greeting.text,
          messages.map((controller) => controller.text).toList());
    }
    greeting.dispose();
    for (final controller in messages) {
      controller.dispose();
    }
  }

  Widget _notificationSwitch(
          BuildContext context, String group, String label, IconData icon) =>
      SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: Icon(icon, color: const Color(0xFFB85F7D)),
          title: Text(label),
          value: store.notificationEnabled(group),
          onChanged: (enabled) async {
            if (enabled &&
                !await NotificationService.instance.requestPermission()) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Hãy cấp quyền thông báo trong Cài đặt.')));
              }
              return;
            }
            await store.saveNotificationGroup(group, enabled);
            await NotificationService.instance.reschedule(store);
          });

  Future<void> _editDefaultReminderTime(BuildContext context) async {
    final picked = await showTimePicker(
        context: context,
        initialTime:
            TimeOfDay(hour: store.reminderHour, minute: store.reminderMinute));
    if (picked == null) return;
    await store.saveReminderTime(picked.hour, picked.minute);
    await NotificationService.instance.reschedule(store);
  }

  Future<void> _editSeasonMonths(BuildContext context) async {
    final months = store.seasonMonths.toSet();
    final saved = await showDialog<List<int>>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
            builder: (context, setDialog) => AlertDialog(
                  title: const Text('Các tháng mùa mưa'),
                  content: Wrap(
                      spacing: 4,
                      children: List.generate(12, (i) {
                        final month = i + 1;
                        return FilterChip(
                            label: Text('T$month'),
                            selected: months.contains(month),
                            onSelected: (selected) => setDialog(() => selected
                                ? months.add(month)
                                : months.remove(month)));
                      })),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const Text('Hủy')),
                    FilledButton(
                        onPressed: () => Navigator.pop(
                            dialogContext, months.toList()..sort()),
                        child: const Text('Lưu'))
                  ],
                )));
    if (saved == null) return;
    await store.saveSeasonMonths(saved);
    await NotificationService.instance.reschedule(store);
  }

  static Future<void> checkForUpdate(BuildContext context,
      {required LocalStore store, bool automatic = false}) async {
    if (_updateCheckInProgress) return;
    _updateCheckInProgress = true;
    try {
      await _checkForUpdate(context, store: store, automatic: automatic);
    } finally {
      _updateCheckInProgress = false;
    }
  }

  static Future<void> _checkForUpdate(BuildContext context,
      {required LocalStore store, bool automatic = false}) async {
    void showMessage(String message) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }

    if (automatic && !store.autoUpdateCheck) return;

    if (kIsWeb) {
      if (!automatic) {
        showMessage(
            'Bản web được cập nhật qua trang web. Hãy tải lại trang để nhận bản mới.');
      }
      return;
    }
    if (defaultTargetPlatform != TargetPlatform.android) {
      if (!automatic) {
        showMessage('Cập nhật APK từ GitHub hiện chỉ hỗ trợ Android.');
      }
      return;
    }

    if (!AppUpdateService.isConfigured) {
      if (!automatic) {
        showMessage('Bản phát hành này chưa được nối với kho GitHub.');
      }
      return;
    }

    final navigator = Navigator.of(context, rootNavigator: true);
    DialogRoute<void>? checkRoute;
    if (!automatic) {
      checkRoute = DialogRoute<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const PopScope<void>(
          canPop: false,
          child: AlertDialog(
              content: Row(children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Expanded(child: Text('Đang kiểm tra phiên bản mới…')),
          ])),
        ),
      );
      navigator.push(checkRoute);
    }
    AppRelease? release;
    Object? checkError;
    try {
      release = await AppUpdateService.checkForUpdate();
      await store.markUpdateChecked();
    } catch (error) {
      checkError = error;
    } finally {
      if (navigator.mounted && checkRoute?.isActive == true) {
        navigator.removeRoute(checkRoute!);
      }
    }
    if (!context.mounted) return;

    if (checkError != null) {
      if (!automatic) showMessage('Không kiểm tra được: $checkError');
      return;
    }
    if (release == null) {
      if (!automatic) showMessage('Ứng dụng đang ở phiên bản mới nhất.');
      return;
    }
    final availableRelease = release;

    final install = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Có phiên bản ${availableRelease.version}'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Text(availableRelease.releaseNotes.isEmpty
                ? 'Bạn có muốn tải và cài đặt bản cập nhật này không?'
                : availableRelease.releaseNotes),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Để sau'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Tải bản cập nhật'),
          ),
        ],
      ),
    );
    if (install != true || !context.mounted) return;

    try {
      final allowed = await AppUpdateService.ensureInstallPermission();
      if (!allowed) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text(
                  'Hãy cho phép cài ứng dụng từ nguồn này trong Cài đặt, rồi quay lại bấm cập nhật lần nữa.')));
        }
        return;
      }
      if (!context.mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => UpdateDownloadDialog(release: availableRelease),
      );
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Không mở được trình cài đặt: $error')));
      }
    }
  }

  Future<void> _showPrivacyPolicy(BuildContext context) {
    const storage = kIsWeb
        ? 'Bản web (PWA) lưu dữ liệu trong bộ nhớ của trình duyệt trên thiết bị. Danh sách ghi chú, lịch và cài đặt được mã hóa AES-GCM; khóa mã hóa cũng nằm trên thiết bị. Ảnh được nhúng dạng dữ liệu nền trong bộ nhớ trình duyệt và không được mã hóa riêng.'
        : 'Trên Android, danh sách ghi chú, lịch, báo thức và cài đặt riêng tư được mã hóa AES-GCM; khóa mã hóa lưu trong kho bảo mật của hệ điều hành. Ảnh lưu trong vùng riêng của ứng dụng nhưng chưa được mã hóa riêng.';
    return showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Quyền riêng tư'),
              content: const SizedBox(
                  width: 440,
                  height: 480,
                  child: SingleChildScrollView(
                      child: Text(
                          '''Cẩm nang chăm vợ yêu lưu thông tin bạn nhập trên thiết bị này, gồm biệt danh, ghi chú, ảnh, kế hoạch, báo thức và dữ liệu chu kỳ. $storage

Ứng dụng không gửi dữ liệu lên máy chủ, không dùng quảng cáo, phân tích theo dõi hoặc AI. Ứng dụng không đọc dữ liệu sức khỏe từ Health Connect. Xác thực vân tay/khuôn mặt do hệ điều hành xử lý; ứng dụng chỉ nhận kết quả xác thực.

Khi bạn chủ động tạo bản sao lưu, ứng dụng tạo tệp JSON không mã hóa (có thể kèm ảnh) và mở bảng chia sẻ của hệ điều hành. Ứng dụng hoặc dịch vụ bạn chọn để lưu/chia sẻ tệp có chính sách riêng. Hãy giữ tệp sao lưu an toàn và xóa bản sao khi không cần.

Khi mở địa điểm, địa chỉ hoặc link bạn chọn được chuyển tới Google Maps hoặc ứng dụng/trình duyệt bên ngoài. Các dịch vụ đó có thể xử lý dữ liệu theo chính sách của họ.

Thông báo lịch có thể hiển thị tiêu đề và ghi chú bạn đã nhập trên màn hình khóa, tùy cài đặt thiết bị. Tắt hiển thị nội dung trong cài đặt thông báo của Android nếu bạn muốn ẩn.

Bạn có thể xóa dữ liệu trong ứng dụng hoặc gỡ ứng dụng. Tệp sao lưu đã xuất cần được xóa riêng. Dữ liệu chu kỳ chỉ là ước tính, không phải biện pháp tránh thai hay tư vấn y tế. Ứng dụng không phải thiết bị y tế, không chẩn đoán, điều trị, chữa khỏi hoặc phòng ngừa bệnh. Hãy hỏi chuyên gia y tế về tư vấn, chẩn đoán hoặc điều trị.'''))),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Đóng'))
              ],
            ));
  }

  Future<void> _editNickname(BuildContext context) async {
    final c = TextEditingController(text: store.nickname);
    final save = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Tên gọi thân mật'),
              content: TextField(
                  controller: c,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                      hintText: 'Ví dụ: Mây, nàng thơ...')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Hủy')),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Lưu'))
              ],
            ));
    if (save == true) await store.saveNickname(c.text);
    c.dispose();
  }

  Future<void> _export(BuildContext context) async {
    try {
      final backup = await store.exportData(appVersion: await _backupVersion());
      final name = backupFileName(
        DateTime.parse(backup['exportedAt']! as String),
        backup['appVersion'] as String?,
      );
      final bytes =
          utf8.encode(const JsonEncoder.withIndent('  ').convert(backup));
      await shareBackup(name, bytes);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Không tạo được bản sao lưu: $e')));
      }
    }
  }

  Future<String?> _backupVersion() async {
    try {
      final version = (await _versionName).trim();
      return version.isEmpty || version == '0.0.0' ? null : version;
    } catch (_) {
      return null;
    }
  }

  Future<void> _import(BuildContext context) async {
    try {
      final result = await FilePicker.pickFiles(
          type: FileType.custom, allowedExtensions: ['json']);
      if (result.isEmpty || !context.mounted) return;
      final data = jsonDecode(utf8.decode(await result.first.readAsBytes()))
          as Map<String, dynamic>;
      if (data['format'] != 'love-care-backup-v1') {
        throw const FormatException('Tệp sao lưu không đúng định dạng.');
      }
      if (!context.mounted) return;
      final yes = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
                title: const Text('Khôi phục bản sao lưu?'),
                content: const Text(kIsWeb
                    ? 'Dữ liệu hiện có sẽ được thay bằng dữ liệu trong tệp. Hãy tạo bản sao lưu hiện tại trước khi tiếp tục vì bản web không tự lưu bản tạm.'
                    : 'Dữ liệu hiện có sẽ được thay bằng dữ liệu trong tệp. Ứng dụng tự lưu một bản tạm trên máy trước khi ghi đè.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Hủy')),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Khôi phục'))
                ],
              ));
      if (yes != true) return;
      final safetyPath = await writeSafetyBackup(
          const JsonEncoder.withIndent('  ').convert(
              await store.exportData(appVersion: await _backupVersion())));
      if (!kIsWeb && safetyPath == null) {
        throw StateError('Không tạo được bản tạm trên máy.');
      }
      if (!context.mounted) return;
      final navigator = Navigator.of(context, rootNavigator: true);
      final progress = DialogRoute<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => const PopScope(
              canPop: false,
              child: Center(child: CircularProgressIndicator())));
      navigator.push(progress);
      try {
        await store.importData(data);
      } finally {
        if (progress.isActive) navigator.removeRoute(progress);
      }
      try {
        await NotificationService.instance.reschedule(store);
        await AlarmService.instance.rescheduleAlarms(store);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text(
                  'Đã khôi phục dữ liệu. Hãy mở lại ứng dụng để đặt lại lịch nhắc và báo thức.')));
        }
        return;
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(safetyPath == null
                ? 'Đã khôi phục dữ liệu trên thiết bị.'
                : 'Đã khôi phục dữ liệu. Bản tạm: $safetyPath')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Không thể hoàn tất khôi phục. $e')));
      }
    }
  }

  Future<void> _configurePin(BuildContext context) async {
    if (store.hasPin) {
      final current = TextEditingController();
      final valid = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
                title: const Text('Xác nhận mã PIN hiện tại'),
                content: TextField(
                    controller: current,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Mã PIN')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Hủy')),
                  FilledButton(
                      onPressed: () async {
                        final ok = await verifyPin(current.text, store.pinHash);
                        if (context.mounted) Navigator.pop(context, ok);
                      },
                      child: const Text('Tiếp tục'))
                ],
              ));
      current.dispose();
      if (valid != true) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Mã PIN chưa đúng.')));
        }
        return;
      }
      if (!context.mounted) return;
      final action = await showModalBottomSheet<String>(
          context: context,
          builder: (context) => SafeArea(
                  child: Wrap(children: [
                ListTile(
                    leading: const Icon(Icons.edit),
                    title: const Text('Đổi mã PIN'),
                    onTap: () => Navigator.pop(context, 'change')),
                ListTile(
                    leading: const Icon(Icons.lock_open),
                    title: const Text('Tắt mã PIN'),
                    onTap: () => Navigator.pop(context, 'off')),
              ])));
      if (action == 'off') {
        await store.savePinHash(null);
        return;
      }
      if (action != 'change') return;
    }
    if (!context.mounted) return;
    final first = TextEditingController();
    final second = TextEditingController();
    final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Đặt mã PIN'),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                    controller: first,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 8,
                    decoration: const InputDecoration(
                        labelText: 'Mã PIN mới (4–8 số)')),
                TextField(
                    controller: second,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 8,
                    decoration:
                        const InputDecoration(labelText: 'Nhập lại mã PIN'))
              ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Hủy')),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Lưu'))
              ],
            ));
    if (ok == true) {
      if (first.text.length < 4 ||
          first.text.length > 8 ||
          !RegExp(r'^\d+$').hasMatch(first.text) ||
          first.text != second.text) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content:
                  Text('Mã PIN cần 4–8 chữ số và hai lần nhập phải khớp.')));
        }
      } else {
        await store.savePinHash(await createPinHash(first.text));
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Đã bật khóa PIN.')));
        }
      }
    }
    first.dispose();
    second.dispose();
  }

  Future<void> _setBiometric(BuildContext context, bool enabled) async {
    if (enabled) {
      try {
        final auth = LocalAuthentication();
        if (!await auth.isDeviceSupported() || !await auth.canCheckBiometrics) {
          throw StateError('unsupported');
        }
        if (!await auth.authenticate(
            localizedReason: 'Xác nhận bật mở khóa sinh trắc học',
            biometricOnly: true)) {
          return;
        }
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Thiết bị chưa sẵn sàng cho sinh trắc học.')));
        }
        return;
      }
    }
    await store.setBiometricEnabled(enabled);
  }

  Future<void> _confirmClear(BuildContext context) async {
    final clear = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Xóa dữ liệu?'),
              content: const Text(
                  'Ghi chú, lịch, thông tin chu kỳ, mã PIN và cài đặt trên thiết bị này sẽ bị xóa.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Giữ lại')),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Xóa dữ liệu'))
              ],
            ));
    if (clear != true) return;
    await store.clearAll();
    await NotificationService.instance.initialize();
    await NotificationService.instance.plugin.cancelAll();
    await AlarmService.instance.clearCustomSounds();
    await NotificationService.instance.reschedule(store);
    await AlarmService.instance.rescheduleAlarms(store);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã xóa dữ liệu trên thiết bị này.')));
    }
  }
}
