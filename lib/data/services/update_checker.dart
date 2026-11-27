import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// 当前版本。改版本时这里和 pubspec.yaml 的 version 一起改。
/// pubspec: version: 1.2.1+4  →  name: 1.2.1, code: 4
class AppVersion {
  AppVersion._();
  static const String name = '1.2.1';
  static const int code = 4;

  /// 更新源仓库，写死在这里，别人装了也能直接用
  static const String owner = 'Alphia-1';
  static const String repo = 'weeklist';
}

/// 一次可用的更新信息
class UpdateInfo {
  final String versionName;
  final String notes;
  final String pageUrl;

  /// GitHub 的 asset id，用来换取对象存储直链
  final int? assetId;

  /// 同一个 APK 的多条候选下载地址，按成功率排序
  final List<String> downloadUrls;

  UpdateInfo({
    required this.versionName,
    required this.notes,
    required this.pageUrl,
    required this.downloadUrls,
    this.assetId,
  });
}

class UpdateException implements Exception {
  final String message;
  UpdateException(this.message);
  @override
  String toString() => message;
}

/// 检查更新。
///
/// 设计原则来自实测结论：**GitHub 网页域名经常不通，但 api.github.com 是通的**。
/// 所以这里全程走 REST API，一个字节都不碰 github.com 的网页路径。
///
/// 下载地址会准备多条（几个常用加速域名 + 原始地址），点击下载时并发探测，
/// 把第一个真正能下的交给系统浏览器，避免"点了打不开"。
class UpdateChecker {
  UpdateChecker._();

  static const _api =
      'https://api.github.com/repos/${AppVersion.owner}/${AppVersion.repo}';

  /// 常用的 GitHub 资源加速前缀，按命中率排
  static const _mirrors = <String>[
    'https://ghproxy.net/',
    'https://gh-proxy.com/',
    'https://ghfast.top/',
    'https://gh.llkk.cc/',
  ];

  static Map<String, String> get _headers => const {
        'Accept': 'application/vnd.github+json',
        'User-Agent': 'WeekList/${AppVersion.name}',
        'Cache-Control': 'no-cache',
      };

  /// 查询最新 Release。没有新版本时返回 null。
  static Future<UpdateInfo?> check() async {
    http.Response resp;
    try {
      resp = await http
          .get(Uri.parse('$_api/releases/latest'), headers: _headers)
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw UpdateException('连接超时，稍后再试');
    } catch (e) {
      throw UpdateException('网络不通：${_short(e)}');
    }

    if (resp.statusCode == 404) {
      throw UpdateException('仓库还没有发布过版本');
    }
    if (resp.statusCode == 403) {
      throw UpdateException('请求太频繁，等一分钟再试');
    }
    if (resp.statusCode != 200) {
      throw UpdateException('接口返回 ${resp.statusCode}');
    }

    final json = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    final tag = (json['tag_name'] ?? '').toString();
    final latest = _normalizeTag(tag);
    if (latest.isEmpty) {
      throw UpdateException('版本号格式不对：$tag');
    }

    // 已是最新，直接结束
    if (_compare(latest, AppVersion.name) <= 0) return null;

    final assets = (json['assets'] as List?) ?? const [];
    final urls = <String>[];
    int? pickedId;

    // 优先 arm64，找不到就退而求其次用第一个 apk
    Map? picked;
    for (final a in assets) {
      if (a is! Map) continue;
      final name = (a['name'] ?? '').toString().toLowerCase();
      if (!name.endsWith('.apk')) continue;
      if (picked == null || name.contains('arm64')) {
        picked = a;
        if (name.contains('arm64')) break;
      }
    }

    if (picked != null) {
      pickedId = (picked['id'] as num?)?.toInt();
      final raw = (picked['browser_download_url'] ?? '').toString();
      if (raw.isNotEmpty) {
        for (final m in _mirrors) {
          urls.add('$m$raw');
        }
        urls.add(raw);
      }
    }

    if (urls.isEmpty && pickedId == null) {
      throw UpdateException('这个版本没有附带 APK 文件');
    }

    return UpdateInfo(
      versionName: latest,
      notes: (json['body'] ?? '').toString(),
      pageUrl:
          'https://github.com/${AppVersion.owner}/${AppVersion.repo}/releases/latest',
      downloadUrls: urls,
      assetId: pickedId,
    );
  }

  /// 挑一条真能下的地址，保证用户点下去不会扑空。
  ///
  /// 顺序：
  ///   1. 走 API 换对象存储直链（release-assets.githubusercontent.com，不碰网页域名）
  ///   2. 各家加速镜像
  ///   3. 原始地址兜底
  static Future<String?> pickDownloadUrl(UpdateInfo info) async {
    if (info.assetId != null) {
      final direct = await _resolveAssetUrl(info.assetId!);
      if (direct != null) return direct;
    }
    return pickWorkingUrl(info.downloadUrls);
  }

  /// 请求 asset 端点但不跟随重定向，取出对象存储的预签名地址。
  /// 这个地址是带 token 的，浏览器可以直接打开，无需额外请求头。
  static Future<String?> _resolveAssetUrl(int assetId) async {
    final client = http.Client();
    try {
      final req = http.Request(
        'GET',
        Uri.parse('$_api/releases/assets/$assetId'),
      );
      req.followRedirects = false;
      req.headers['Accept'] = 'application/octet-stream';
      req.headers['User-Agent'] = 'WeekList/${AppVersion.name}';

      final resp = await client.send(req).timeout(const Duration(seconds: 12));
      // 把响应体丢掉，避免连接挂着
      await resp.stream.drain<void>();

      if (resp.statusCode == 301 || resp.statusCode == 302 || resp.statusCode == 307) {
        final loc = resp.headers['location'];
        if (loc != null && loc.startsWith('http')) return loc;
      }
    } catch (_) {
      // 失败就走镜像
    } finally {
      client.close();
    }
    return null;
  }

  /// 并发探测候选地址，返回第一个能下的。
  ///
  /// 只拉 1KB，够判断通不通，不浪费流量。
  static Future<String?> pickWorkingUrl(
    List<String> urls, {
    Duration perTry = const Duration(seconds: 6),
  }) async {
    if (urls.isEmpty) return null;

    final completer = Completer<String?>();
    var remaining = urls.length;

    for (final url in urls) {
      () async {
        String? ok;
        try {
          final resp = await http.get(
            Uri.parse(url),
            headers: {'Range': 'bytes=0-1024'},
          ).timeout(perTry);
          if (resp.statusCode == 200 || resp.statusCode == 206) {
            ok = url;
          }
        } catch (_) {
          ok = null;
        }
        remaining--;
        if (ok != null && !completer.isCompleted) {
          completer.complete(ok);
        } else if (remaining == 0 && !completer.isCompleted) {
          completer.complete(null);
        }
      }();
    }

    return completer.future.timeout(
      perTry + const Duration(seconds: 2),
      onTimeout: () => null,
    );
  }

  /// v1.2.1 / 1.2.1 -> 1.2.1
  static String _normalizeTag(String tag) {
    var t = tag.trim();
    if (t.startsWith('v') || t.startsWith('V')) t = t.substring(1);
    if (t.startsWith('release-')) t = t.substring(8);
    return t;
  }

  /// 逐段比较语义化版本，返回 -1 / 0 / 1
  static int _compare(String a, String b) {
    final pa = a.split('.');
    final pb = b.split('.');
    final n = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < n; i++) {
      final x = i < pa.length ? (int.tryParse(pa[i]) ?? 0) : 0;
      final y = i < pb.length ? (int.tryParse(pb[i]) ?? 0) : 0;
      if (x != y) return x > y ? 1 : -1;
    }
    return 0;
  }

  static String _short(Object e) {
    final s = e.toString();
    return s.length > 50 ? '${s.substring(0, 50)}…' : s;
  }
}
