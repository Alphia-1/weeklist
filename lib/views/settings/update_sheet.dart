import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/services/update_checker.dart';
import '../../viewmodels/settings_model.dart';

Future<void> showUpdateSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.32),
    builder: (_) => const UpdateSheet(),
  );
}

class UpdateSheet extends StatefulWidget {
  const UpdateSheet({super.key});

  @override
  State<UpdateSheet> createState() => _UpdateSheetState();
}

class _UpdateSheetState extends State<UpdateSheet> {
  late final TextEditingController _url;
  bool _checking = false;
  UpdateInfo? _info;
  String? _error;
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    _url = TextEditingController(text: context.read<SettingsModel>().updateUrl);
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _checking = true;
      _error = null;
      _info = null;
      _checked = false;
    });

    await context.read<SettingsModel>().setUpdateUrl(_url.text);

    try {
      final info = await UpdateChecker.fetch(_url.text);
      if (!mounted) return;
      setState(() {
        _info = info;
        _checking = false;
        _checked = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _checking = false;
        _checked = true;
      });
    }
  }

  Future<void> _open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      setState(() => _error = '打不开这个链接，可以复制到浏览器里手动打开');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surface = isDark ? AppPalette.darkSurface : AppPalette.lightSurface;
    final soft = theme.colorScheme.onSurfaceVariant;
    final primary = theme.colorScheme.primary;
    final insets = MediaQuery.viewInsetsOf(context).bottom;

    final hasNew = _info?.isNewer ?? false;

    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: Container(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: soft.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                Row(
                  children: [
                    Text(
                      '检查更新',
                      style: theme.textTheme.titleMedium?.copyWith(fontSize: 16),
                    ),
                    const Spacer(),
                    Text(
                      '当前 v${AppVersion.name} (${AppVersion.code})',
                      style: TextStyle(fontSize: 11.5, color: soft),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Android 不允许 App 自己静默安装。流程是：发现新版 → 下载 → '
                  '系统弹出安装界面，你点一下「安装」。',
                  style: TextStyle(fontSize: 12, height: 1.6, color: soft),
                ),

                const SizedBox(height: 16),
                Text(
                  '版本文件地址',
                  style: TextStyle(
                    fontSize: 11.5,
                    letterSpacing: 0.8,
                    color: soft,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.04)
                        : const Color(0xFFF7F2ED),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _url,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    enableSuggestions: false,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: theme.colorScheme.onSurface,
                    ),
                    decoration: InputDecoration(
                      hintText: 'https://raw.githubusercontent.com/.../latest.json',
                      hintStyle: TextStyle(
                        fontSize: 12,
                        color: soft.withValues(alpha: 0.45),
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '一个 JSON 文件，写版本号和 APK 链接。放 GitHub Release 或任意能直链的地方都行。',
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.5,
                    color: soft.withValues(alpha: 0.8),
                  ),
                ),

                const SizedBox(height: 16),
                PressScale(
                  scale: 0.97,
                  onTap: _checking ? null : _check,
                  child: Container(
                    height: 46,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppTokens.glowShadow(primary),
                    ),
                    child: Center(
                      child: _checking
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation(Colors.white),
                              ),
                            )
                          : const Text(
                              '检查',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ),

                if (_error != null) ...[
                  const SizedBox(height: 14),
                  _Banner(
                    icon: Icons.error_outline_rounded,
                    color: theme.colorScheme.error,
                    text: _error!,
                  ),
                ],

                if (_checked && _error == null && _info != null) ...[
                  const SizedBox(height: 14),
                  if (!hasNew)
                    _Banner(
                      icon: Icons.check_circle_outline_rounded,
                      color: const Color(0xFF4CAF7D),
                      text: '已经是最新版了（${_info!.versionName}）',
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: primary.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.rocket_launch_rounded,
                                  size: 15, color: primary),
                              const SizedBox(width: 6),
                              Text(
                                '发现新版本 ${_info!.versionName}',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: primary,
                                ),
                              ),
                            ],
                          ),
                          if (_info!.notes.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              _info!.notes,
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.6,
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: PressScale(
                                  scale: 0.96,
                                  onTap: () => _open(
                                    _info!.pageUrl?.isNotEmpty == true
                                        ? _info!.pageUrl!
                                        : _info!.apkUrl,
                                  ),
                                  child: Container(
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: primary,
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: const Center(
                                      child: Text(
                                        '去下载',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (_info!.pageUrl != null &&
                                  _info!.pageUrl!.isNotEmpty) ...[
                                const SizedBox(width: 10),
                                Expanded(
                                  child: PressScale(
                                    scale: 0.96,
                                    onTap: () => _open(_info!.apkUrl),
                                    child: Container(
                                      height: 42,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(11),
                                        border: Border.all(
                                          color: primary.withValues(alpha: 0.4),
                                        ),
                                      ),
                                      child: Center(
                                        child: Text(
                                          '直接下 APK',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: primary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 12, height: 1.55, color: color),
            ),
          ),
        ],
      ),
    );
  }
}
