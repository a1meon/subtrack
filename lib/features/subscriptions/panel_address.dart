import '../../reader/rule_engine/reader_rule.dart';
import '../../reader/templates/v2board_template.dart';

/// Result of checking a V2Board panel address typed by the user.
typedef PanelAddress = ({String? url, String? error});

/// Checks [input] with the rules of the `tpl_v2board` reader
/// ([V2BoardTemplate.normalizePanelHost]: https, default port, no local
/// address, no wildcard, no IP address). Returns only `https://<host>`: a
/// pasted path or token is dropped, because platform addresses are synced.
PanelAddress checkPanelAddress(String input) {
  final text = input.trim();
  if (text.isEmpty) return (url: null, error: '请填写机场网址');
  if (text.contains('://') && !text.toLowerCase().startsWith('https://')) {
    return (url: null, error: '只支持 https:// 开头的网址');
  }
  try {
    final host = V2BoardTemplate.normalizePanelHost(text);
    return (url: 'https://$host', error: null);
  } on RuleFormatException {
    return (url: null, error: '请填写公网域名，不支持 IP、内网地址、通配符和自定义端口');
  }
}
