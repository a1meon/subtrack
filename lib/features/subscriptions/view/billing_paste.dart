import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/deep_link_bridge.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/value_objects/local_date.dart';
import '../billing_import.dart';

/// Text and screenshot reads require a tap every time. No listeners on the
/// pasteboard and no fetching of third-party pages from inside SubTrack.
class BillingPaste extends StatefulWidget {
  const BillingPaste({
    required this.platform,
    required this.today,
    required this.onRecognized,
    super.key,
  });
  final Platform platform;
  final LocalDate today;
  final ValueChanged<BillingImport> onRecognized;
  @override
  State<BillingPaste> createState() => _BillingPasteState();
}

class _BillingPasteState extends State<BillingPaste> {
  bool _reading = false;
  String? _status;

  Future<void> _open(Uri uri) async {
    final opened = await DeepLinkBridge.openExternalBrowserUrl(uri)
        .timeout(const Duration(seconds: 6), onTimeout: () => false);
    if (mounted) {
      setState(
        () =>
            _status = opened ? '复制当前套餐的价格和续费日，或拷贝账单截图。' : '未能打开网页。也可以复制邮件里的账单。',
      );
    }
  }

  Future<void> _paste() async {
    if (_reading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _reading = true;
      _status = null;
    });
    try {
      const channel = MethodChannel('app.subtrack.local/billing');
      final raw = await channel
          .invokeMethod<String>('pasteBill')
          .timeout(const Duration(seconds: 18));
      if (!mounted) return;
      final fields = BillingImport.parse(
        raw ?? '',
        widget.platform,
        widget.today,
      );
      if (fields == null) {
        _status = '请只复制一份账单，包含金额、周期或下次扣费日。';
      } else {
        widget.onRecognized(fields);
        final missing = [
          if (fields.charge == null) '金额',
          if (fields.cycle == null) '周期',
          if (fields.due == null) '下次扣费日',
        ];
        _status = missing.isEmpty
            ? '已填入账单，请核对后保存。'
            : '已部分填入，请核对${missing.join("、")}。';
      }
    } on Object {
      if (mounted) _status = '无法读取，请复制账单文字或截图后重试。';
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final target = billingPage(widget.platform);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              TextButton.icon(
                key: const ValueKey('paste_bill'),
                onPressed: _reading ? null : _paste,
                style: TextButton.styleFrom(
                  foregroundColor: c.textPrimary,
                  backgroundColor: c.bgSubtle,
                  minimumSize: Size(0, t.isDesktop ? 36 : 42),
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.document_scanner_outlined, size: 17),
                label: Text(
                  _reading ? '正在识别…' : '粘贴账单识别',
                  style: t.text.subhead.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              if (target != null)
                TextButton(
                  key: const ValueKey('open_billing'),
                  onPressed: () => _open(target),
                  style: TextButton.styleFrom(
                    foregroundColor: c.textSecondary,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: Size(0, t.isDesktop ? 36 : 42),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '查看账单',
                        style: t.text.subhead.copyWith(color: c.textSecondary),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.north_east_rounded, size: 14),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          Semantics(
            liveRegion: true,
            child: Text(
              _status ?? '可粘贴账单文字或截图，仅在本机识别。',
              style: t.text.footnote.copyWith(color: c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
