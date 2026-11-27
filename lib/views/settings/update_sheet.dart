import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/services/update_checker.dart';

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
  bool _checking = false;
  bool _picking = false;
  bool _checked = false;
  UpdateInfo? _info;
  String? _error;

  Future<void> _check() async {
    setState(() {
      _checking = true;
      _error = null;
      _info = null;
      _checked = false;
    });

    try {
      final info = await UpdateChecker.check();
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

  /// 先探路再交给浏览器：保证点下去就真的能下
  Future<void> _download() async {
    final info = _info;
    if (info == null || _picking) return;

    setState(() {
      _picking = true;
      _error = null;
    });

    final url = await UpdateChecker.pickDownloadUrl(info);

    if (!mounted) return;
    setState(() => _picking = false);

    if (url == null) {
      // 全部不通：把原始链接复制走，至少用户还有办法
      await Clipboard.setData(
        ClipboardData(text: info.downloadUrls.last),
      );
      if (!mounted) return;
      setState(() {
        _error = '几条下载线路都没通。链接已复制到剪贴板，'
            '可以发到手机上用浏览器或者下载工具打开。';
      });
      HapticFeedback.mediumImpact();
      return;
    }

    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );

    if (!ok && mounted) {
      await Clipboard.setData(ClipboardData(text: url));
      if (!mounted) return;
      setState(() => _error = '没能打开浏览器。链接已复制，手动粘贴打开即可。');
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
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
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
                      '当前 ${AppVersion.name}',
                      style: TextStyle(fontSize: 11.5, color: soft),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '从 GitHub 的版本库里查。下载时会自动挑一条你这边能通的线路，'
                  '装不装最后还是你点一下确认。',
                  style: TextStyle(fontSize: 12, height: 1.6, color: soft),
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
                          : Text(
                              _checked ? '再查一次' : '检查',
                              style: const TextStyle(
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

                if (_checked && _info == null && _error == null) ...[
                  const SizedBox(height: 14),
                  _Banner(
                    icon: Icons.check_circle_outline_rounded,
                    color: const Color(0xFF4CAF7D),
                    text: '已经是最新版了（${AppVersion.name}）',
                  ),
                ],

                if (_info != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: primary.withValues(alpha: 0.2)),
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
                        if (_info!.notes.trim().isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            _info!.notes.trim(),
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.65,
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.82),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        PressScale(
                          scale: 0.97,
                          onTap: _picking ? null : _download,
                          child: Container(
                            height: 44,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: primary,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Center(
                              child: _picking
                                  ? const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor:
                                                AlwaysStoppedAnimation(
                                                    Colors.white),
                                          ),
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          '正在挑线路',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    )
                                  : const Text(
                                      '下载并安装',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '会打开浏览器下载 APK，下完点一下安装',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: soft.withValues(alpha: 0.8),
                          ),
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
