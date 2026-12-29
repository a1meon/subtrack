import 'package:material_ui/material_ui.dart';

import '../../../app/deep_link_bridge.dart';
import '../../../app/env.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/read_channel.dart';
import '../../../reader/rule_engine/reader_rule.dart';
import '../../../reader/templates/v2board_template.dart';
import '../../subscriptions/billing_import.dart';

/// Never export a WebView URL, a rule URL or a provider redirect to the OS.
typedef BrowserDestination = ({Uri uri, String label});

BrowserDestination? browserDestination(Platform platform) {
  if (!platform.supportsWebReader) return null;
  if (platform.isCustom) {
    final raw = platform.homepageUrl?.trim();
    if (platform.readChannel != ReadChannel.tplV2board || raw == null) {
      return null;
    }
    try {
      final host = V2BoardTemplate.normalizePanelHost(raw);
      // Only accept the configured HTTPS origin, never a deep link.
      if (!RegExp(
        r'^https://[a-z0-9.-]+(:443)?/?$',
        caseSensitive: false,
      ).hasMatch(raw)) {
        return null;
      }
      return (
        uri: Uri.https(host, '/').replace(fragment: '/login'),
        label: '打开面板',
      );
    } on RuleFormatException {
      return null;
    }
  }
  return officialDestination(platform);
}

/// A public browser link does not grant permission to read an account.
/// Use only fixed, bundled destinations. Never forward account data, an
/// edited custom URL, provider redirects, credentials or reader rule URLs.
BrowserDestination? officialDestination(Platform platform) {
  if (platform.isCustom) return null;
  const login = {
    'chatgpt': 'https://chatgpt.com/auth/login',
    'claude': 'https://claude.ai/login',
    'netflix': 'https://www.netflix.com/login',
  };
  const home = {
    'runninghub': 'https://www.runninghub.cn',
    'cursor': 'https://www.cursor.com',
    'midjourney': 'https://www.midjourney.com',
    'perplexity': 'https://www.perplexity.ai',
    'deepseek': 'https://platform.deepseek.com',
    'github_copilot': 'https://github.com/features/copilot',
    'gemini': 'https://one.google.com',
    'poe': 'https://poe.com',
    'bilibili': 'https://www.bilibili.com',
    'youtube_premium': 'https://www.youtube.com/premium',
    'disney_plus': 'https://www.disneyplus.com',
    'apple_tv_plus': 'https://tv.apple.com',
    'tencent_video': 'https://v.qq.com',
    'iqiyi': 'https://www.iqiyi.com',
    'youku': 'https://www.youku.com',
    'spotify': 'https://www.spotify.com',
    'apple_music': 'https://music.apple.com',
    'netease_music': 'https://music.163.com',
    'qq_music': 'https://y.qq.com',
    'mullvad': 'https://mullvad.net',
    'tailscale': 'https://tailscale.com',
    'expressvpn': 'https://www.expressvpn.com',
    'icloud_plus': 'https://www.icloud.com',
    'apple_one': 'https://www.apple.com/apple-one/',
    'taobao_88vip': 'https://www.taobao.com',
    'jd_plus': 'https://plus.jd.com',
    'notion': 'https://www.notion.so',
    '1password': 'https://1password.com',
    'microsoft_365': 'https://www.microsoft.com/microsoft-365',
    'setapp': 'https://setapp.com',
    'baidu_netdisk': 'https://pan.baidu.com',
  };
  final target = login[platform.id] ?? home[platform.id];
  if (target == null) return null;
  return (
    uri: Uri.parse(target),
    label: login.containsKey(platform.id) ? '用浏览器登录' : '打开官网',
  );
}

/// Always painted outside the native platform view. Launching a browser
/// never completes the flow or grants the reader a session.
class BrowserLoginActions extends StatefulWidget {
  const BrowserLoginActions({
    super.key,
    required this.platform,
    this.onManual,
    this.onBrowserRequested,
    this.onRetry,
    this.buttonKey,
    this.prominent = true,
    this.viaBill = false,
  });
  final Platform platform;
  final VoidCallback? onManual;
  final VoidCallback? onBrowserRequested;
  final VoidCallback? onRetry;
  final Key? buttonKey;

  /// Filled button when the browser is the way forward; a quiet one where
  /// in-app login is the main action.
  final bool prominent;

  /// Sign in and copy the bill in the browser, then paste it into the form.
  /// For accounts that cannot sign in inside the app (Google, Apple).
  final bool viaBill;

  /// Whether [viaBill] works here: the form can read a pasted bill and the
  /// platform has a fixed billing page.
  static bool canPasteBill(Platform platform) =>
      AppEnv.standalone && billingPage(platform) != null;

  @override
  State<BrowserLoginActions> createState() => _BrowserLoginActionsState();
}

class _BrowserLoginActionsState extends State<BrowserLoginActions> {
  bool _opening = false;
  bool _failed = false;

  Future<void> _open(Uri uri) async {
    if (_opening) return;
    widget.onBrowserRequested?.call();
    setState(() {
      _opening = true;
      _failed = false;
    });
    final opened = await DeepLinkBridge.openExternalBrowserUrl(uri)
        .timeout(const Duration(seconds: 8), onTimeout: () => false);
    if (!mounted) return;
    setState(() {
      _opening = false;
      _failed = !opened;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bill = widget.viaBill ? billingPage(widget.platform) : null;
    final BrowserDestination? dest = bill == null
        ? browserDestination(widget.platform)
        : (uri: bill, label: '在浏览器打开账单');
    final prompt = switch (widget.platform.id) {
      'chatgpt' || 'claude' => '请在官网选择原登录方式（如 Google 或 Apple）。',
      _ => '',
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            if (dest != null)
              FilledButton.icon(
                key:
                    widget.buttonKey ??
                    const ValueKey('login_open_browser_button'),
                onPressed: _opening ? null : () => _open(dest.uri),
                style: FilledButton.styleFrom(
                  backgroundColor: widget.prominent
                      ? t.colors.accent
                      : t.colors.bgSubtle,
                  foregroundColor: widget.prominent
                      ? t.colors.textOnAccent
                      : t.colors.textPrimary,
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: Text(_opening ? '正在打开…' : dest.label),
              ),
            if (widget.onManual != null)
              TextButton(
                onPressed: widget.onManual,
                child: Text(bill == null ? '手动填写' : '粘贴账单'),
              ),
            if (widget.onRetry != null)
              TextButton(onPressed: widget.onRetry, child: const Text('重试')),
          ],
        ),
        if (_failed || dest == null)
          Semantics(
            liveRegion: true,
            child: Text(
              dest == null ? '未配置可用的 HTTPS 入口。' : '未能打开浏览器，请重试或手动填写。',
              style: t.text.footnote.copyWith(color: t.colors.warningFg),
            ),
          ),
        if (dest != null)
          Text(
            bill == null
                ? '$prompt浏览器登录不会自动连接，请返回手动填写。'
                : '在浏览器用原方式登录，复制套餐价格和续费日（或截图），'
                      '再回来点「粘贴账单」，会自动填好。',
            style: t.text.footnote.copyWith(color: t.colors.textSecondary),
          ),
      ],
    );
  }
}
