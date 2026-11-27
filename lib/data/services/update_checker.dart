import 'dart:convert';

import 'package:http/http.dart' as http;

/// 当前版本。改版本时这里和 pubspec.yaml 的 version 一起改。
/// pubspec: version: 1.2.0+3  →  name: 1.2.0, code: 3
class AppVersion {
  AppVersion._();
  static const String name = '1.2.0';
  static const int code = 3;
}

/// 远程的版本描述文件，格式：
/// {
///   "versionCode": 3,
///   "versionName": "1.2.0",
///   "notes": "新增专注计时",
///   "apkUrl": "https://.../WeekList-1.2.0.apk",
///   "pageUrl": "https://github.com/xx/yy/releases/latest"
/// }
class UpdateInfo {
  final int versionCode;
  final String versionName;
  final String notes;
  final String apkUrl;
  final String? pageUrl;

  const UpdateInfo({
    required this.versionCode,
    required this.versionName,
    required this.notes,
    required this.apkUrl,
    this.pageUrl,
  });

  bool get isNewer => versionCode > AppVersion.code;

  factory UpdateInfo.fromJson(Map<String, dynamic> j) {
    return UpdateInfo(
      versionCode: (j['versionCode'] as num?)?.toInt() ?? 0,
      versionName: (j['versionName'] ?? '').toString(),
      notes: (j['notes'] ?? '').toString(),
      apkUrl: (j['apkUrl'] ?? j['url'] ?? '').toString(),
      pageUrl: j['pageUrl']?.toString(),
    );
  }
}

class UpdateException implements Exception {
  final String message;
  UpdateException(this.message);
  @override
  String toString() => message;
}

/// 检查更新。不下载、不安装，只负责拿版本信息。
/// 真正的安装必须由系统安装器完成（Android 不允许 App 静默自安装）。
class UpdateChecker {
  UpdateChecker._();

  static Future<UpdateInfo> fetch(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) {
      throw UpdateException('还没填更新地址');
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme) {
      throw UpdateException('地址格式不对，要以 https:// 开头');
    }

    final resp = await http
        .get(uri, headers: {'Cache-Control': 'no-cache'})
        .timeout(const Duration(seconds: 15));

    if (resp.statusCode != 200) {
      throw UpdateException('读取失败（HTTP ${resp.statusCode}）');
    }

    try {
      final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw UpdateException('版本文件格式不对');
      }
      return UpdateInfo.fromJson(decoded);
    } on UpdateException {
      rethrow;
    } catch (_) {
      throw UpdateException('版本文件不是合法 JSON');
    }
  }
}
