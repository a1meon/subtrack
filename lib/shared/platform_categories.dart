import '../domain/entities/platform.dart';
import '../domain/entities/platform_category.dart';

extension PlatformCategoryLabel on PlatformCategory {
  String get label => switch (this) {
    PlatformCategory.aiTools => 'AI 工具',
    PlatformCategory.video => '视频',
    PlatformCategory.music => '音乐',
    PlatformCategory.vpn => 'VPN 节点',
    PlatformCategory.design => '设计创作',
    PlatformCategory.development => '开发工具',
    PlatformCategory.cloudStorage => '云存储',
    PlatformCategory.productivity => '办公效率',
    PlatformCategory.membership => '购物与会员',
    PlatformCategory.security => '安全隐私',
    PlatformCategory.other => '其他',
  };

  String get _keywords => switch (this) {
    PlatformCategory.aiTools => '人工智能 大模型 聊天',
    PlatformCategory.video => '影视 流媒体 追剧 影音 video',
    PlatformCategory.music => '播客 听歌 music',
    PlatformCategory.vpn => '机场 网络 代理',
    PlatformCategory.design => '绘图 绘画 生图 图像 design',
    PlatformCategory.development => '代码 编程 coding developer',
    PlatformCategory.cloudStorage => '云盘 网盘 备份 cloud storage',
    PlatformCategory.productivity => '生产力 办公软件 productivity',
    PlatformCategory.membership => '权益 电商 vip membership',
    PlatformCategory.security => '密码 密码管理器 security',
    PlatformCategory.other => '',
  };
}

// Lookup by stable built-in ID only. Aliases never affect grouping or counts.
const _aliases = {
  'chatgpt': 'openai',
  'claude': 'anthropic',
  'gemini': 'gemini 谷歌',
  'deepseek': '深度求索',
  'midjourney': 'ai工具 人工智能 mj',
  'runninghub': 'ai工具 人工智能 工作流',
  'cursor': 'ai工具 人工智能 ide',
  'github_copilot': 'ai工具 人工智能 代码补全',
  'bilibili': 'b站',
  'netflix': '奈飞 网飞',
  'icloud_plus': 'icloudplus 苹果云',
  'baidu_netdisk': 'baidu',
  'microsoft_365': 'office365 微软',
  'notion': '笔记',
  'jd_plus': 'jdplus',
  'taobao_88vip': 'taobao',
  'apple_one': '苹果 全家桶',
};

String _normalize(String text) =>
    text.toLowerCase().replaceAll(RegExp(r'\s+'), '');

/// Shared across quick-add and home. Each word may match a different field.
bool matchesPlatformQuery(
  Platform p,
  String query, {
  PlatformCategory? category,
  Iterable<String> extra = const [],
}) {
  if (query.trim().isEmpty) return true;
  final effective = category ?? p.category;
  final aliases = p.isCustom ? null : _aliases[p.id];
  final fields = [
    p.name,
    effective.label,
    effective._keywords,
    ?aliases,
    ...extra,
  ].map(_normalize).toList();
  return query.trim().toLowerCase().split(RegExp(r'\s+')).every((word) {
    // "AI" alone shouldn't match the middle of Tailscale or Baidu.
    if (word == 'ai' && !p.isCustom) {
      return effective == PlatformCategory.aiTools ||
          p.category == PlatformCategory.aiTools ||
          aliases?.contains('ai工具') == true ||
          extra.any((text) => _normalize(text).contains(word));
    }
    return fields.any((field) => field.contains(word));
  });
}
