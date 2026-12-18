import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/entities/platform.dart';

/// Signature brand vector emblems covering all 36 built-in platforms.
enum PlatformBrandGlyph {
  chatgpt,
  claude,
  runninghub,
  cursor,
  midjourney,
  perplexity,
  deepseek,
  githubCopilot,
  gemini,
  poe,
  netflix,
  bilibili,
  youtube,
  disneyPlus,
  appleTv,
  tencentVideo,
  iqiyi,
  youku,
  spotify,
  appleMusic,
  neteaseMusic,
  qqMusic,
  vpnSubUrl,
  v2board,
  mullvad,
  tailscale,
  expressvpn,
  icloud,
  appleOne,
  taobao88vip,
  jdPlus,
  notion,
  onePassword,
  microsoft365,
  setapp,
  baiduNetdisk,
}

/// Resolved visual specification for rendering a platform icon.
@immutable
class PlatformIconSpec {
  const PlatformIconSpec({
    required this.id,
    required this.backgroundLight,
    required this.backgroundDark,
    required this.foregroundLight,
    required this.foregroundDark,
    this.brandGlyph,
    this.iconData,
    this.accentSecondary,
  });

  final String id;
  final Color backgroundLight;
  final Color backgroundDark;
  final Color foregroundLight;
  final Color foregroundDark;
  final PlatformBrandGlyph? brandGlyph;
  final IconData? iconData;
  final Color? accentSecondary;

  Color backgroundFor(Brightness brightness) =>
      brightness == Brightness.dark ? backgroundDark : backgroundLight;

  Color foregroundFor(Brightness brightness) =>
      brightness == Brightness.dark ? foregroundDark : foregroundLight;
}

/// Palette swatch for custom platform icons.
@immutable
class PlatformColorSwatch {
  const PlatformColorSwatch({
    required this.id,
    required this.label,
    required this.bgLight,
    required this.bgDark,
    required this.fgLight,
    required this.fgDark,
  });

  final String id;
  final String label;
  final Color bgLight;
  final Color bgDark;
  final Color fgLight;
  final Color fgDark;

  Color bgFor(Brightness b) => b == Brightness.dark ? bgDark : bgLight;
  Color fgFor(Brightness b) => b == Brightness.dark ? fgDark : fgLight;
}

/// 10 curated, low-glare brand-grade swatches for custom subscriptions.
const List<PlatformColorSwatch> kPlatformIconSwatches = [
  PlatformColorSwatch(
    id: 'slate',
    label: '石墨',
    bgLight: Color(0xFF1F2329),
    bgDark: Color(0xFF2D333B),
    fgLight: Color(0xFFFFFFFF),
    fgDark: Color(0xFFF4F4F6),
  ),
  PlatformColorSwatch(
    id: 'indigo',
    label: '靛蓝',
    bgLight: Color(0xFF4F46E5),
    bgDark: Color(0xFF4338CA),
    fgLight: Color(0xFFFFFFFF),
    fgDark: Color(0xFFFFFFFF),
  ),
  PlatformColorSwatch(
    id: 'blue',
    label: '海蓝',
    bgLight: Color(0xFF2563EB),
    bgDark: Color(0xFF1D4ED8),
    fgLight: Color(0xFFFFFFFF),
    fgDark: Color(0xFFFFFFFF),
  ),
  PlatformColorSwatch(
    id: 'sky',
    label: '晴空',
    bgLight: Color(0xFF0EA5E9),
    bgDark: Color(0xFF0284C7),
    fgLight: Color(0xFFFFFFFF),
    fgDark: Color(0xFFFFFFFF),
  ),
  PlatformColorSwatch(
    id: 'teal',
    label: '青松',
    bgLight: Color(0xFF0F766E),
    bgDark: Color(0xFF115E59),
    fgLight: Color(0xFFFFFFFF),
    fgDark: Color(0xFFFFFFFF),
  ),
  PlatformColorSwatch(
    id: 'emerald',
    label: '翡翠',
    bgLight: Color(0xFF10A37F),
    bgDark: Color(0xFF0D8B6C),
    fgLight: Color(0xFFFFFFFF),
    fgDark: Color(0xFFFFFFFF),
  ),
  PlatformColorSwatch(
    id: 'amber',
    label: '琥珀',
    bgLight: Color(0xFFD97706),
    bgDark: Color(0xFFB45309),
    fgLight: Color(0xFFFFFFFF),
    fgDark: Color(0xFFFFFFFF),
  ),
  PlatformColorSwatch(
    id: 'coral',
    label: '陶土',
    bgLight: Color(0xFFD97757),
    bgDark: Color(0xFFB85D40),
    fgLight: Color(0xFFFFFFFF),
    fgDark: Color(0xFFFFFFFF),
  ),
  PlatformColorSwatch(
    id: 'rose',
    label: '绯红',
    bgLight: Color(0xFFE11D48),
    bgDark: Color(0xFFBE123C),
    fgLight: Color(0xFFFFFFFF),
    fgDark: Color(0xFFFFFFFF),
  ),
  PlatformColorSwatch(
    id: 'violet',
    label: '紫罗兰',
    bgLight: Color(0xFF7C3AED),
    bgDark: Color(0xFF6D28D9),
    fgLight: Color(0xFFFFFFFF),
    fgDark: Color(0xFFFFFFFF),
  ),
];

/// Category grouping inside the custom Icon Picker.
enum SelectableIconCategory {
  aiDev('AI 与开发'),
  netCloud('云与网络'),
  media('影音与娱乐'),
  work('效率与办公'),
  life('生活与会员');

  const SelectableIconCategory(this.label);

  final String label;
}

/// One selectable vector icon in the built-in 64-icon library.
@immutable
class SelectablePlatformIcon {
  const SelectablePlatformIcon({
    required this.id,
    required this.label,
    required this.category,
    required this.defaultSwatchId,
    this.brandGlyph,
    this.iconData,
  });

  final String id;
  final String label;
  final SelectableIconCategory category;
  final String defaultSwatchId;
  final PlatformBrandGlyph? brandGlyph;
  final IconData? iconData;
}

/// 64 built-in selectable vector icons for custom subscriptions (short IDs keep
/// encoded `ico:<id>@<swatch>` well within the Postgres `<= 32` char constraint).
const List<SelectablePlatformIcon> kSelectablePlatformIcons = [
  // AI & Dev (12)
  SelectablePlatformIcon(
    id: 'ai_spark',
    label: 'AI 星芒',
    category: SelectableIconCategory.aiDev,
    defaultSwatchId: 'blue',
    brandGlyph: PlatformBrandGlyph.gemini,
  ),
  SelectablePlatformIcon(
    id: 'ai_knot',
    label: '对话模型',
    category: SelectableIconCategory.aiDev,
    defaultSwatchId: 'emerald',
    brandGlyph: PlatformBrandGlyph.chatgpt,
  ),
  SelectablePlatformIcon(
    id: 'ai_sun',
    label: '智能助手',
    category: SelectableIconCategory.aiDev,
    defaultSwatchId: 'coral',
    brandGlyph: PlatformBrandGlyph.claude,
  ),
  SelectablePlatformIcon(
    id: 'ai_cube',
    label: '代码 IDE',
    category: SelectableIconCategory.aiDev,
    defaultSwatchId: 'slate',
    brandGlyph: PlatformBrandGlyph.cursor,
  ),
  SelectablePlatformIcon(
    id: 'ai_prism',
    label: 'AI 搜索',
    category: SelectableIconCategory.aiDev,
    defaultSwatchId: 'teal',
    brandGlyph: PlatformBrandGlyph.perplexity,
  ),
  SelectablePlatformIcon(
    id: 'ai_nodes',
    label: '算力节点',
    category: SelectableIconCategory.aiDev,
    defaultSwatchId: 'blue',
    brandGlyph: PlatformBrandGlyph.runninghub,
  ),
  SelectablePlatformIcon(
    id: 'ai_code',
    label: '代码',
    category: SelectableIconCategory.aiDev,
    defaultSwatchId: 'indigo',
    iconData: Icons.code_rounded,
  ),
  SelectablePlatformIcon(
    id: 'ai_term',
    label: '终端',
    category: SelectableIconCategory.aiDev,
    defaultSwatchId: 'slate',
    iconData: Icons.terminal_rounded,
  ),
  SelectablePlatformIcon(
    id: 'ai_bot',
    label: '机器人',
    category: SelectableIconCategory.aiDev,
    defaultSwatchId: 'violet',
    iconData: Icons.smart_toy_outlined,
  ),
  SelectablePlatformIcon(
    id: 'ai_brain',
    label: '神经网络',
    category: SelectableIconCategory.aiDev,
    defaultSwatchId: 'indigo',
    iconData: Icons.psychology_outlined,
  ),
  SelectablePlatformIcon(
    id: 'ai_chip',
    label: 'GPU 芯片',
    category: SelectableIconCategory.aiDev,
    defaultSwatchId: 'teal',
    iconData: Icons.memory_rounded,
  ),
  SelectablePlatformIcon(
    id: 'ai_bolt',
    label: '闪电接口',
    category: SelectableIconCategory.aiDev,
    defaultSwatchId: 'violet',
    iconData: Icons.bolt_rounded,
  ),

  // Cloud & Network (12)
  SelectablePlatformIcon(
    id: 'net_plane',
    label: '机场节点',
    category: SelectableIconCategory.netCloud,
    defaultSwatchId: 'sky',
    brandGlyph: PlatformBrandGlyph.v2board,
  ),
  SelectablePlatformIcon(
    id: 'net_route',
    label: '全球路由',
    category: SelectableIconCategory.netCloud,
    defaultSwatchId: 'blue',
    brandGlyph: PlatformBrandGlyph.vpnSubUrl,
  ),
  SelectablePlatformIcon(
    id: 'net_rocket',
    label: '高速代理',
    category: SelectableIconCategory.netCloud,
    defaultSwatchId: 'indigo',
    iconData: Icons.rocket_launch_rounded,
  ),
  SelectablePlatformIcon(
    id: 'net_globe',
    label: '域名网络',
    category: SelectableIconCategory.netCloud,
    defaultSwatchId: 'sky',
    iconData: Icons.public_rounded,
  ),
  SelectablePlatformIcon(
    id: 'net_shield',
    label: '安全盾牌',
    category: SelectableIconCategory.netCloud,
    defaultSwatchId: 'teal',
    iconData: Icons.shield_outlined,
  ),
  SelectablePlatformIcon(
    id: 'net_key',
    label: '密码钥匙',
    category: SelectableIconCategory.netCloud,
    defaultSwatchId: 'blue',
    iconData: Icons.vpn_key_rounded,
  ),
  SelectablePlatformIcon(
    id: 'net_lock',
    label: '加密锁',
    category: SelectableIconCategory.netCloud,
    defaultSwatchId: 'slate',
    iconData: Icons.lock_outline_rounded,
  ),
  SelectablePlatformIcon(
    id: 'net_srv',
    label: '云服务器',
    category: SelectableIconCategory.netCloud,
    defaultSwatchId: 'indigo',
    iconData: Icons.dns_outlined,
  ),
  SelectablePlatformIcon(
    id: 'net_cloud',
    label: '云盘存储',
    category: SelectableIconCategory.netCloud,
    defaultSwatchId: 'sky',
    iconData: Icons.cloud_outlined,
  ),
  SelectablePlatformIcon(
    id: 'net_db',
    label: '数据库',
    category: SelectableIconCategory.netCloud,
    defaultSwatchId: 'emerald',
    iconData: Icons.storage_rounded,
  ),
  SelectablePlatformIcon(
    id: 'net_wifi',
    label: '宽带流量',
    category: SelectableIconCategory.netCloud,
    defaultSwatchId: 'blue',
    iconData: Icons.wifi_rounded,
  ),
  SelectablePlatformIcon(
    id: 'net_grid',
    label: '组网网格',
    category: SelectableIconCategory.netCloud,
    defaultSwatchId: 'slate',
    brandGlyph: PlatformBrandGlyph.tailscale,
  ),

  // Media & Entertainment (12)
  SelectablePlatformIcon(
    id: 'med_play',
    label: '流媒体',
    category: SelectableIconCategory.media,
    defaultSwatchId: 'rose',
    iconData: Icons.play_arrow_rounded,
  ),
  SelectablePlatformIcon(
    id: 'med_tv',
    label: '电视影音',
    category: SelectableIconCategory.media,
    defaultSwatchId: 'coral',
    brandGlyph: PlatformBrandGlyph.bilibili,
  ),
  SelectablePlatformIcon(
    id: 'med_film',
    label: '电影胶片',
    category: SelectableIconCategory.media,
    defaultSwatchId: 'slate',
    iconData: Icons.movie_outlined,
  ),
  SelectablePlatformIcon(
    id: 'med_live',
    label: '直播频道',
    category: SelectableIconCategory.media,
    defaultSwatchId: 'rose',
    iconData: Icons.live_tv_rounded,
  ),
  SelectablePlatformIcon(
    id: 'med_wave',
    label: '音乐声波',
    category: SelectableIconCategory.media,
    defaultSwatchId: 'emerald',
    brandGlyph: PlatformBrandGlyph.spotify,
  ),
  SelectablePlatformIcon(
    id: 'med_note',
    label: '音符',
    category: SelectableIconCategory.media,
    defaultSwatchId: 'rose',
    iconData: Icons.music_note_rounded,
  ),
  SelectablePlatformIcon(
    id: 'med_disc',
    label: '黑胶唱片',
    category: SelectableIconCategory.media,
    defaultSwatchId: 'rose',
    iconData: Icons.album_outlined,
  ),
  SelectablePlatformIcon(
    id: 'med_ear',
    label: '耳机有声',
    category: SelectableIconCategory.media,
    defaultSwatchId: 'violet',
    iconData: Icons.headphones_rounded,
  ),
  SelectablePlatformIcon(
    id: 'med_pod',
    label: '播客',
    category: SelectableIconCategory.media,
    defaultSwatchId: 'violet',
    iconData: Icons.podcasts_rounded,
  ),
  SelectablePlatformIcon(
    id: 'med_game',
    label: '游戏主机',
    category: SelectableIconCategory.media,
    defaultSwatchId: 'indigo',
    iconData: Icons.sports_esports_rounded,
  ),
  SelectablePlatformIcon(
    id: 'med_cam',
    label: '摄影修图',
    category: SelectableIconCategory.media,
    defaultSwatchId: 'amber',
    iconData: Icons.camera_alt_outlined,
  ),
  SelectablePlatformIcon(
    id: 'med_art',
    label: '设计绘画',
    category: SelectableIconCategory.media,
    defaultSwatchId: 'coral',
    iconData: Icons.palette_outlined,
  ),

  // Work & Productivity (12)
  SelectablePlatformIcon(
    id: 'wrk_note',
    label: '笔记文档',
    category: SelectableIconCategory.work,
    defaultSwatchId: 'slate',
    iconData: Icons.description_outlined,
  ),
  SelectablePlatformIcon(
    id: 'wrk_book',
    label: '电子书阅读',
    category: SelectableIconCategory.work,
    defaultSwatchId: 'amber',
    iconData: Icons.menu_book_rounded,
  ),
  SelectablePlatformIcon(
    id: 'wrk_news',
    label: '资讯报刊',
    category: SelectableIconCategory.work,
    defaultSwatchId: 'slate',
    iconData: Icons.newspaper_rounded,
  ),
  SelectablePlatformIcon(
    id: 'wrk_mail',
    label: '邮箱服务',
    category: SelectableIconCategory.work,
    defaultSwatchId: 'blue',
    iconData: Icons.mail_outline_rounded,
  ),
  SelectablePlatformIcon(
    id: 'wrk_dir',
    label: '文件夹',
    category: SelectableIconCategory.work,
    defaultSwatchId: 'sky',
    iconData: Icons.folder_outlined,
  ),
  SelectablePlatformIcon(
    id: 'wrk_cal',
    label: '日历日程',
    category: SelectableIconCategory.work,
    defaultSwatchId: 'rose',
    iconData: Icons.calendar_today_rounded,
  ),
  SelectablePlatformIcon(
    id: 'wrk_chk',
    label: '待办效率',
    category: SelectableIconCategory.work,
    defaultSwatchId: 'emerald',
    iconData: Icons.check_circle_outline_rounded,
  ),
  SelectablePlatformIcon(
    id: 'wrk_pen',
    label: '写作工具',
    category: SelectableIconCategory.work,
    defaultSwatchId: 'indigo',
    iconData: Icons.edit_note_rounded,
  ),
  SelectablePlatformIcon(
    id: 'wrk_lay',
    label: '软件合集',
    category: SelectableIconCategory.work,
    defaultSwatchId: 'violet',
    iconData: Icons.layers_outlined,
  ),
  SelectablePlatformIcon(
    id: 'wrk_cht',
    label: '数据分析',
    category: SelectableIconCategory.work,
    defaultSwatchId: 'teal',
    iconData: Icons.bar_chart_rounded,
  ),
  SelectablePlatformIcon(
    id: 'wrk_bag',
    label: '办公套件',
    category: SelectableIconCategory.work,
    defaultSwatchId: 'coral',
    iconData: Icons.work_outline_rounded,
  ),
  SelectablePlatformIcon(
    id: 'wrk_trn',
    label: '翻译语言',
    category: SelectableIconCategory.work,
    defaultSwatchId: 'blue',
    iconData: Icons.translate_rounded,
  ),

  // Life & Membership (16)
  SelectablePlatformIcon(
    id: 'lif_crn',
    label: 'VIP 皇冠',
    category: SelectableIconCategory.life,
    defaultSwatchId: 'amber',
    iconData: Icons.workspace_premium_rounded,
  ),
  SelectablePlatformIcon(
    id: 'lif_dia',
    label: '钻石会员',
    category: SelectableIconCategory.life,
    defaultSwatchId: 'violet',
    iconData: Icons.diamond_outlined,
  ),
  SelectablePlatformIcon(
    id: 'lif_crd',
    label: '银行卡',
    category: SelectableIconCategory.life,
    defaultSwatchId: 'slate',
    iconData: Icons.credit_card_rounded,
  ),
  SelectablePlatformIcon(
    id: 'lif_bag',
    label: '电商会员',
    category: SelectableIconCategory.life,
    defaultSwatchId: 'coral',
    iconData: Icons.shopping_bag_outlined,
  ),
  SelectablePlatformIcon(
    id: 'lif_crt',
    label: '超市购物',
    category: SelectableIconCategory.life,
    defaultSwatchId: 'emerald',
    iconData: Icons.shopping_cart_outlined,
  ),
  SelectablePlatformIcon(
    id: 'lif_gft',
    label: '权益礼包',
    category: SelectableIconCategory.life,
    defaultSwatchId: 'rose',
    iconData: Icons.card_giftcard_rounded,
  ),
  SelectablePlatformIcon(
    id: 'lif_cof',
    label: '咖啡餐饮',
    category: SelectableIconCategory.life,
    defaultSwatchId: 'amber',
    iconData: Icons.local_cafe_outlined,
  ),
  SelectablePlatformIcon(
    id: 'lif_fit',
    label: '健身运动',
    category: SelectableIconCategory.life,
    defaultSwatchId: 'emerald',
    iconData: Icons.fitness_center_rounded,
  ),
  SelectablePlatformIcon(
    id: 'lif_med',
    label: '健康医疗',
    category: SelectableIconCategory.life,
    defaultSwatchId: 'rose',
    iconData: Icons.favorite_border_rounded,
  ),
  SelectablePlatformIcon(
    id: 'lif_car',
    label: '出行交通',
    category: SelectableIconCategory.life,
    defaultSwatchId: 'blue',
    iconData: Icons.directions_car_outlined,
  ),
  SelectablePlatformIcon(
    id: 'lif_fly',
    label: '航旅机票',
    category: SelectableIconCategory.life,
    defaultSwatchId: 'sky',
    iconData: Icons.flight_rounded,
  ),
  SelectablePlatformIcon(
    id: 'lif_hom',
    label: '居家物业',
    category: SelectableIconCategory.life,
    defaultSwatchId: 'teal',
    iconData: Icons.home_outlined,
  ),
  SelectablePlatformIcon(
    id: 'lif_pet',
    label: '宠物生活',
    category: SelectableIconCategory.life,
    defaultSwatchId: 'coral',
    iconData: Icons.pets_rounded,
  ),
  SelectablePlatformIcon(
    id: 'lif_phn',
    label: '通信话费',
    category: SelectableIconCategory.life,
    defaultSwatchId: 'indigo',
    iconData: Icons.phone_iphone_rounded,
  ),
  SelectablePlatformIcon(
    id: 'lif_wal',
    label: '理财账单',
    category: SelectableIconCategory.life,
    defaultSwatchId: 'amber',
    iconData: Icons.account_balance_wallet_outlined,
  ),
  SelectablePlatformIcon(
    id: 'lif_str',
    label: '星标订阅',
    category: SelectableIconCategory.life,
    defaultSwatchId: 'amber',
    iconData: Icons.star_outline_rounded,
  ),
];

/// Encodes a selectable vector icon ID + optional color swatch into the synced
/// `custom_platforms.icon_emoji` column (`<= 32` characters, zero schema changes).
String encodePlatformIcon(String iconId, {String? swatchId}) {
  final cleanIcon = iconId.trim();
  final cleanSwatch = swatchId?.trim();
  if (cleanSwatch == null || cleanSwatch.isEmpty) {
    return 'ico:$cleanIcon';
  }
  return 'ico:$cleanIcon@$cleanSwatch';
}

/// Decodes a `custom_platforms.icon_emoji` value into `(iconId, swatchId)` if
/// it uses the `ico:` vector icon encoding; returns `null` for plain emojis.
({String iconId, String? swatchId})? decodePlatformIcon(String? raw) {
  if (raw == null || !raw.startsWith('ico:')) return null;
  final rest = raw.substring(4).trim();
  if (rest.isEmpty) return null;
  final at = rest.indexOf('@');
  if (at < 0) return (iconId: rest, swatchId: null);
  final iconId = rest.substring(0, at).trim();
  final swatchId = rest.substring(at + 1).trim();
  if (iconId.isEmpty) return null;
  return (iconId: iconId, swatchId: swatchId.isEmpty ? null : swatchId);
}

/// Central registry resolving brand-authentic specs for all 36 built-in
/// platforms and encoded custom icons from the 64-icon library.
abstract final class PlatformIconRegistry {
  static final Map<String, SelectablePlatformIcon> _selectableById = {
    for (final icon in kSelectablePlatformIcons) icon.id: icon,
  };

  static final Map<String, PlatformColorSwatch> _swatchById = {
    for (final s in kPlatformIconSwatches) s.id: s,
  };

  static const Map<String, PlatformIconSpec> builtInSpecs = {
    // AI Tools (10)
    'chatgpt': PlatformIconSpec(
      id: 'chatgpt',
      backgroundLight: Color(0xFF10A37F),
      backgroundDark: Color(0xFF0E8F70),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.chatgpt,
    ),
    'claude': PlatformIconSpec(
      id: 'claude',
      backgroundLight: Color(0xFFD97757),
      backgroundDark: Color(0xFFC4694B),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.claude,
    ),
    'runninghub': PlatformIconSpec(
      id: 'runninghub',
      backgroundLight: Color(0xFF2563EB),
      backgroundDark: Color(0xFF2E5FD8),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.runninghub,
    ),
    'cursor': PlatformIconSpec(
      id: 'cursor',
      backgroundLight: Color(0xFF18181B),
      backgroundDark: Color(0xFF2C2C32),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFF4F4F6),
      brandGlyph: PlatformBrandGlyph.cursor,
    ),
    'midjourney': PlatformIconSpec(
      id: 'midjourney',
      backgroundLight: Color(0xFF232258),
      backgroundDark: Color(0xFF312E81),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.midjourney,
    ),
    'perplexity': PlatformIconSpec(
      id: 'perplexity',
      backgroundLight: Color(0xFF0F766E),
      backgroundDark: Color(0xFF115E59),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFCCFBF1),
      brandGlyph: PlatformBrandGlyph.perplexity,
    ),
    'deepseek': PlatformIconSpec(
      id: 'deepseek',
      backgroundLight: Color(0xFF3B5BFF),
      backgroundDark: Color(0xFF3350E8),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.deepseek,
    ),
    'github_copilot': PlatformIconSpec(
      id: 'github_copilot',
      backgroundLight: Color(0xFF24292F),
      backgroundDark: Color(0xFF323842),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFF4F4F6),
      brandGlyph: PlatformBrandGlyph.githubCopilot,
    ),
    'gemini': PlatformIconSpec(
      id: 'gemini',
      backgroundLight: Color(0xFF1A73E8),
      backgroundDark: Color(0xFF2563EB),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      accentSecondary: Color(0xFF93C5FD),
      brandGlyph: PlatformBrandGlyph.gemini,
    ),
    'poe': PlatformIconSpec(
      id: 'poe',
      backgroundLight: Color(0xFF6D28D9),
      backgroundDark: Color(0xFF7C3AED),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.poe,
    ),

    // Video (8)
    'netflix': PlatformIconSpec(
      id: 'netflix',
      backgroundLight: Color(0xFF141414),
      backgroundDark: Color(0xFF1C1C20),
      foregroundLight: Color(0xFFE50914),
      foregroundDark: Color(0xFFEF233C),
      accentSecondary: Color(0xFFB20710),
      brandGlyph: PlatformBrandGlyph.netflix,
    ),
    'bilibili': PlatformIconSpec(
      id: 'bilibili',
      backgroundLight: Color(0xFFFB7299),
      backgroundDark: Color(0xFFE15B83),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.bilibili,
    ),
    'youtube_premium': PlatformIconSpec(
      id: 'youtube_premium',
      backgroundLight: Color(0xFFFF0000),
      backgroundDark: Color(0xFFDC2626),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.youtube,
    ),
    'disney_plus': PlatformIconSpec(
      id: 'disney_plus',
      backgroundLight: Color(0xFF113CCF),
      backgroundDark: Color(0xFF1D4ED8),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.disneyPlus,
    ),
    'apple_tv_plus': PlatformIconSpec(
      id: 'apple_tv_plus',
      backgroundLight: Color(0xFF1C1C1E),
      backgroundDark: Color(0xFF2E2E34),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFF4F4F6),
      brandGlyph: PlatformBrandGlyph.appleTv,
    ),
    'tencent_video': PlatformIconSpec(
      id: 'tencent_video',
      backgroundLight: Color(0xFFFF6A00),
      backgroundDark: Color(0xFFEA580C),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      accentSecondary: Color(0xFF38BDF8),
      brandGlyph: PlatformBrandGlyph.tencentVideo,
    ),
    'iqiyi': PlatformIconSpec(
      id: 'iqiyi',
      backgroundLight: Color(0xFF00BE06),
      backgroundDark: Color(0xFF16A34A),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.iqiyi,
    ),
    'youku': PlatformIconSpec(
      id: 'youku',
      backgroundLight: Color(0xFF00A3FF),
      backgroundDark: Color(0xFF0284C7),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      accentSecondary: Color(0xFFFF4D6D),
      brandGlyph: PlatformBrandGlyph.youku,
    ),

    // Music (4)
    'spotify': PlatformIconSpec(
      id: 'spotify',
      backgroundLight: Color(0xFF1DB954),
      backgroundDark: Color(0xFF16A34A),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.spotify,
    ),
    'apple_music': PlatformIconSpec(
      id: 'apple_music',
      backgroundLight: Color(0xFFFA243C),
      backgroundDark: Color(0xFFE11D48),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.appleMusic,
    ),
    'netease_music': PlatformIconSpec(
      id: 'netease_music',
      backgroundLight: Color(0xFFC20C0C),
      backgroundDark: Color(0xFFDC2626),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.neteaseMusic,
    ),
    'qq_music': PlatformIconSpec(
      id: 'qq_music',
      backgroundLight: Color(0xFF31C27C),
      backgroundDark: Color(0xFF16A34A),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      accentSecondary: Color(0xFFFDE047),
      brandGlyph: PlatformBrandGlyph.qqMusic,
    ),

    // VPN & Network (5)
    'vpn_sub_url': PlatformIconSpec(
      id: 'vpn_sub_url',
      backgroundLight: Color(0xFF0EA5E9),
      backgroundDark: Color(0xFF0284C7),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.vpnSubUrl,
    ),
    'v2board_panel': PlatformIconSpec(
      id: 'v2board_panel',
      backgroundLight: Color(0xFF4F46E5),
      backgroundDark: Color(0xFF4338CA),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.v2board,
    ),
    'mullvad': PlatformIconSpec(
      id: 'mullvad',
      backgroundLight: Color(0xFF294D73),
      backgroundDark: Color(0xFF1E3A5F),
      foregroundLight: Color(0xFFFFD524),
      foregroundDark: Color(0xFFFACC15),
      brandGlyph: PlatformBrandGlyph.mullvad,
    ),
    'tailscale': PlatformIconSpec(
      id: 'tailscale',
      backgroundLight: Color(0xFF242424),
      backgroundDark: Color(0xFF2F2F35),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      accentSecondary: Color(0xFF71717A),
      brandGlyph: PlatformBrandGlyph.tailscale,
    ),
    'expressvpn': PlatformIconSpec(
      id: 'expressvpn',
      backgroundLight: Color(0xFFDA3940),
      backgroundDark: Color(0xFFDC2626),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.expressvpn,
    ),

    // Productivity & Membership (9)
    'icloud_plus': PlatformIconSpec(
      id: 'icloud_plus',
      backgroundLight: Color(0xFF007AFF),
      backgroundDark: Color(0xFF2563EB),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.icloud,
    ),
    'apple_one': PlatformIconSpec(
      id: 'apple_one',
      backgroundLight: Color(0xFF1C1C1E),
      backgroundDark: Color(0xFF2E2E34),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFF4F4F6),
      brandGlyph: PlatformBrandGlyph.appleOne,
    ),
    'taobao_88vip': PlatformIconSpec(
      id: 'taobao_88vip',
      backgroundLight: Color(0xFF1F1A14),
      backgroundDark: Color(0xFF292118),
      foregroundLight: Color(0xFFF2C97D),
      foregroundDark: Color(0xFFF5D08A),
      brandGlyph: PlatformBrandGlyph.taobao88vip,
    ),
    'jd_plus': PlatformIconSpec(
      id: 'jd_plus',
      backgroundLight: Color(0xFFE1251B),
      backgroundDark: Color(0xFFDC2626),
      foregroundLight: Color(0xFFFDE68A),
      foregroundDark: Color(0xFFFEF08A),
      brandGlyph: PlatformBrandGlyph.jdPlus,
    ),
    'notion': PlatformIconSpec(
      id: 'notion',
      backgroundLight: Color(0xFF1F1F1F),
      backgroundDark: Color(0xFF2D2D33),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFF4F4F6),
      brandGlyph: PlatformBrandGlyph.notion,
    ),
    '1password': PlatformIconSpec(
      id: '1password',
      backgroundLight: Color(0xFF0572EC),
      backgroundDark: Color(0xFF1D6FE0),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.onePassword,
    ),
    'microsoft_365': PlatformIconSpec(
      id: 'microsoft_365',
      backgroundLight: Color(0xFF1F2329),
      backgroundDark: Color(0xFF2B3038),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.microsoft365,
    ),
    'setapp': PlatformIconSpec(
      id: 'setapp',
      backgroundLight: Color(0xFF242220),
      backgroundDark: Color(0xFF2F2C29),
      foregroundLight: Color(0xFFE6A972),
      foregroundDark: Color(0xFFF0B884),
      brandGlyph: PlatformBrandGlyph.setapp,
    ),
    'baidu_netdisk': PlatformIconSpec(
      id: 'baidu_netdisk',
      backgroundLight: Color(0xFF06A7FF),
      backgroundDark: Color(0xFF0284C7),
      foregroundLight: Color(0xFFFFFFFF),
      foregroundDark: Color(0xFFFFFFFF),
      brandGlyph: PlatformBrandGlyph.baiduNetdisk,
    ),
  };

  /// Looks up the built-in brand spec by [platformId].
  static PlatformIconSpec? resolveBuiltIn(String platformId) =>
      builtInSpecs[platformId];

  /// Looks up a selectable icon by its short [iconId].
  static SelectablePlatformIcon? selectableById(String iconId) =>
      _selectableById[iconId];

  /// Looks up a palette swatch by [swatchId], falling back to the first swatch.
  static PlatformColorSwatch swatchById(String? swatchId) =>
      _swatchById[swatchId] ?? kPlatformIconSwatches.first;

  /// Resolves a [PlatformIconSpec] from an encoded `ico:<id>@<swatch>` string.
  static PlatformIconSpec? resolveEncoded(String? encoded) {
    final decoded = decodePlatformIcon(encoded);
    if (decoded == null) return null;
    final item = _selectableById[decoded.iconId];
    if (item == null) return null;
    final swatch = swatchById(decoded.swatchId ?? item.defaultSwatchId);
    return PlatformIconSpec(
      id: item.id,
      backgroundLight: swatch.bgLight,
      backgroundDark: swatch.bgDark,
      foregroundLight: swatch.fgLight,
      foregroundDark: swatch.fgDark,
      brandGlyph: item.brandGlyph,
      iconData: item.iconData,
    );
  }

  /// Resolves the vector icon spec for any [platform] (encoded custom icon first,
  /// then built-in 36-platform brand map). Returns `null` only for custom
  /// platforms without a selected vector icon.
  static PlatformIconSpec? resolveForPlatform(Platform platform) {
    final encoded = resolveEncoded(platform.iconEmoji);
    if (encoded != null) return encoded;
    return resolveBuiltIn(platform.id);
  }
}

/// Renders a [PlatformBrandGlyph] vector emblem cleanly at any square size.
class BrandGlyphPainter extends CustomPainter {
  const BrandGlyphPainter({
    required this.glyph,
    required this.color,
    this.secondary,
  });

  final PlatformBrandGlyph glyph;
  final Color color;
  final Color? secondary;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = Offset(size.width / 2, size.height / 2);
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (s * 0.085).clamp(1.2, 3.4)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    switch (glyph) {
      case PlatformBrandGlyph.chatgpt:
        // 6-petal interlocking rosette knot.
        final r = s * 0.21;
        final orbit = s * 0.145;
        stroke.strokeWidth = (s * 0.072).clamp(1.1, 2.8);
        for (var i = 0; i < 6; i++) {
          final a = i * math.pi / 3 - math.pi / 6;
          final pc = Offset(
            c.dx + orbit * math.cos(a),
            c.dy + orbit * math.sin(a),
          );
          canvas.drawArc(
            Rect.fromCircle(center: pc, radius: r),
            a - 1.15,
            3.3,
            false,
            stroke,
          );
        }

      case PlatformBrandGlyph.claude:
        // 12-ray organic starburst.
        stroke.strokeWidth = (s * 0.085).clamp(1.3, 3.2);
        const rays = 12;
        for (var i = 0; i < rays; i++) {
          final a = i * 2 * math.pi / rays;
          final inner = s * 0.09;
          final outer = i.isEven ? s * 0.36 : s * 0.28;
          canvas.drawLine(
            Offset(c.dx + inner * math.cos(a), c.dy + inner * math.sin(a)),
            Offset(c.dx + outer * math.cos(a), c.dy + outer * math.sin(a)),
            stroke,
          );
        }

      case PlatformBrandGlyph.cursor:
        // 3D isometric faceted cube with lit top/right planes.
        final r = s * 0.34;
        Offset pt(double deg) {
          final rad = deg * math.pi / 180;
          return Offset(c.dx + r * math.cos(rad), c.dy + r * math.sin(rad));
        }
        final top = Path()
          ..moveTo(c.dx, c.dy)
          ..lineTo(pt(-150).dx, pt(-150).dy)
          ..lineTo(pt(-90).dx, pt(-90).dy)
          ..lineTo(pt(-30).dx, pt(-30).dy)
          ..close();
        final left = Path()
          ..moveTo(c.dx, c.dy)
          ..lineTo(pt(-150).dx, pt(-150).dy)
          ..lineTo(pt(150).dx, pt(150).dy)
          ..lineTo(pt(90).dx, pt(90).dy)
          ..close();
        final right = Path()
          ..moveTo(c.dx, c.dy)
          ..lineTo(pt(-30).dx, pt(-30).dy)
          ..lineTo(pt(30).dx, pt(30).dy)
          ..lineTo(pt(90).dx, pt(90).dy)
          ..close();
        canvas.drawPath(top, Paint()..color = color);
        canvas.drawPath(left, Paint()..color = color.withValues(alpha: 0.45));
        canvas.drawPath(right, Paint()..color = color.withValues(alpha: 0.72));

      case PlatformBrandGlyph.deepseek:
        // Stylized whale silhouette.
        final path = Path()
          ..moveTo(c.dx - s * 0.32, c.dy + s * 0.04)
          ..cubicTo(
            c.dx - s * 0.32,
            c.dy - s * 0.22,
            c.dx + s * 0.06,
            c.dy - s * 0.28,
            c.dx + s * 0.22,
            c.dy - s * 0.06,
          )
          ..quadraticBezierTo(
            c.dx + s * 0.33,
            c.dy - s * 0.16,
            c.dx + s * 0.35,
            c.dy - s * 0.22,
          )
          ..quadraticBezierTo(
            c.dx + s * 0.35,
            c.dy + s * 0.02,
            c.dx + s * 0.24,
            c.dy + s * 0.10,
          )
          ..cubicTo(
            c.dx + s * 0.10,
            c.dy + s * 0.28,
            c.dx - s * 0.28,
            c.dy + s * 0.24,
            c.dx - s * 0.32,
            c.dy + s * 0.04,
          )
          ..close();
        canvas.drawPath(path, fill);
        canvas.drawCircle(
          Offset(c.dx - s * 0.14, c.dy - s * 0.02),
          s * 0.042,
          Paint()..color = const Color(0xFF3B5BFF),
        );

      case PlatformBrandGlyph.midjourney:
        // Minimalist twin sailboat lines over gentle wave.
        stroke.strokeWidth = (s * 0.072).clamp(1.2, 2.6);
        final sail1 = Path()
          ..moveTo(c.dx - s * 0.02, c.dy - s * 0.30)
          ..quadraticBezierTo(
            c.dx + s * 0.22,
            c.dy - s * 0.06,
            c.dx + s * 0.26,
            c.dy + s * 0.12,
          )
          ..lineTo(c.dx - s * 0.06, c.dy + s * 0.12)
          ..close();
        final sail2 = Path()
          ..moveTo(c.dx - s * 0.12, c.dy - s * 0.18)
          ..quadraticBezierTo(
            c.dx - s * 0.26,
            c.dy - s * 0.02,
            c.dx - s * 0.28,
            c.dy + s * 0.12,
          )
          ..lineTo(c.dx - s * 0.12, c.dy + s * 0.12)
          ..close();
        canvas.drawPath(sail1, fill);
        canvas.drawPath(sail2, Paint()..color = color.withValues(alpha: 0.72));
        final wave = Path()
          ..moveTo(c.dx - s * 0.32, c.dy + s * 0.23)
          ..quadraticBezierTo(
            c.dx - s * 0.14,
            c.dy + s * 0.18,
            c.dx,
            c.dy + s * 0.23,
          )
          ..quadraticBezierTo(
            c.dx + s * 0.16,
            c.dy + s * 0.28,
            c.dx + s * 0.32,
            c.dy + s * 0.22,
          );
        canvas.drawPath(wave, stroke);

      case PlatformBrandGlyph.perplexity:
        // 8-point geometric star-prism lattice.
        stroke.strokeWidth = (s * 0.072).clamp(1.1, 2.6);
        canvas.drawLine(
          Offset(c.dx, c.dy - s * 0.32),
          Offset(c.dx, c.dy + s * 0.32),
          stroke,
        );
        canvas.drawLine(
          Offset(c.dx - s * 0.26, c.dy - s * 0.20),
          Offset(c.dx + s * 0.26, c.dy + s * 0.20),
          stroke,
        );
        canvas.drawLine(
          Offset(c.dx + s * 0.26, c.dy - s * 0.20),
          Offset(c.dx - s * 0.26, c.dy + s * 0.20),
          stroke,
        );
        final rect = Rect.fromCenter(
          center: c,
          width: s * 0.44,
          height: s * 0.28,
        );
        canvas.drawRect(rect, stroke);

      case PlatformBrandGlyph.runninghub:
        // Connected pulse nodes (central hub + 3 satellite nodes).
        stroke.strokeWidth = (s * 0.075).clamp(1.2, 2.8);
        final n1 = Offset(c.dx - s * 0.22, c.dy - s * 0.18);
        final n2 = Offset(c.dx + s * 0.24, c.dy - s * 0.12);
        final n3 = Offset(c.dx - s * 0.16, c.dy + s * 0.22);
        final n4 = Offset(c.dx + s * 0.22, c.dy + s * 0.20);
        canvas.drawLine(n1, c, stroke);
        canvas.drawLine(n2, c, stroke);
        canvas.drawLine(n3, c, stroke);
        canvas.drawLine(n4, c, stroke);
        canvas.drawCircle(c, s * 0.10, fill);
        for (final n in [n1, n2, n3, n4]) {
          canvas.drawCircle(n, s * 0.065, fill);
        }

      case PlatformBrandGlyph.githubCopilot:
        // Iconic aviator visor goggles silhouette.
        final visor = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(c.dx, c.dy + s * 0.02),
            width: s * 0.66,
            height: s * 0.34,
          ),
          Radius.circular(s * 0.14),
        );
        canvas.drawRRect(visor, stroke);
        canvas.drawLine(
          Offset(c.dx, c.dy - s * 0.15),
          Offset(c.dx, c.dy + s * 0.19),
          stroke,
        );
        canvas.drawCircle(
          Offset(c.dx - s * 0.15, c.dy + s * 0.02),
          s * 0.055,
          fill,
        );
        canvas.drawCircle(
          Offset(c.dx + s * 0.15, c.dy + s * 0.02),
          s * 0.055,
          fill,
        );
        // Top headband arc.
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(c.dx, c.dy - s * 0.04),
            width: s * 0.46,
            height: s * 0.42,
          ),
          math.pi,
          math.pi,
          false,
          stroke,
        );

      case PlatformBrandGlyph.gemini:
        // Concave 4-point sparkle star + tiny accent star.
        _drawFourPointStar(canvas, c, s * 0.34, fill);
        if (secondary != null) {
          _drawFourPointStar(
            canvas,
            Offset(c.dx + s * 0.24, c.dy - s * 0.24),
            s * 0.10,
            Paint()..color = secondary!,
          );
        }

      case PlatformBrandGlyph.poe:
        // Rounded speech bubble with electric bolt cutout/glyph.
        final bubble = Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset(c.dx, c.dy - s * 0.03),
                width: s * 0.60,
                height: s * 0.48,
              ),
              Radius.circular(s * 0.16),
            ),
          )
          ..moveTo(c.dx - s * 0.14, c.dy + s * 0.18)
          ..lineTo(c.dx - s * 0.22, c.dy + s * 0.32)
          ..lineTo(c.dx + s * 0.02, c.dy + s * 0.18)
          ..close();
        canvas.drawPath(bubble, stroke);
        final bolt = Path()
          ..moveTo(c.dx + s * 0.03, c.dy - s * 0.18)
          ..lineTo(c.dx - s * 0.09, c.dy + s * 0.01)
          ..lineTo(c.dx, c.dy + s * 0.01)
          ..lineTo(c.dx - s * 0.03, c.dy + s * 0.14)
          ..lineTo(c.dx + s * 0.10, c.dy - s * 0.04)
          ..lineTo(c.dx + s * 0.01, c.dy - s * 0.04)
          ..close();
        canvas.drawPath(bolt, fill);

      case PlatformBrandGlyph.netflix:
        // Folded crimson N ribbon.
        final leftBar = Rect.fromLTWH(
          c.dx - s * 0.22,
          c.dy - s * 0.30,
          s * 0.13,
          s * 0.60,
        );
        final rightBar = Rect.fromLTWH(
          c.dx + s * 0.09,
          c.dy - s * 0.30,
          s * 0.13,
          s * 0.60,
        );
        final darkPaint = Paint()
          ..color = secondary ?? color.withValues(alpha: 0.72);
        canvas.drawRect(leftBar, darkPaint);
        canvas.drawRect(rightBar, darkPaint);
        final diag = Path()
          ..moveTo(leftBar.left, leftBar.top)
          ..lineTo(leftBar.right, leftBar.top)
          ..lineTo(rightBar.right, rightBar.bottom)
          ..lineTo(rightBar.left, rightBar.bottom)
          ..close();
        canvas.drawPath(diag, fill);

      case PlatformBrandGlyph.bilibili:
        // Iconic twin-antenna TV face.
        stroke.strokeWidth = (s * 0.075).clamp(1.2, 2.8);
        canvas.drawLine(
          Offset(c.dx - s * 0.18, c.dy - s * 0.29),
          Offset(c.dx - s * 0.07, c.dy - s * 0.16),
          stroke,
        );
        canvas.drawLine(
          Offset(c.dx + s * 0.18, c.dy - s * 0.29),
          Offset(c.dx + s * 0.07, c.dy - s * 0.16),
          stroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(c.dx, c.dy + s * 0.06),
              width: s * 0.62,
              height: s * 0.44,
            ),
            Radius.circular(s * 0.11),
          ),
          stroke,
        );
        // Cute tilted eyes.
        canvas.drawLine(
          Offset(c.dx - s * 0.16, c.dy + s * 0.04),
          Offset(c.dx - s * 0.08, c.dy + s * 0.01),
          stroke,
        );
        canvas.drawLine(
          Offset(c.dx + s * 0.08, c.dy + s * 0.01),
          Offset(c.dx + s * 0.16, c.dy + s * 0.04),
          stroke,
        );

      case PlatformBrandGlyph.youtube:
        // Clean centered play triangle inside rounded pill contour.
        final tri = Path()
          ..moveTo(c.dx - s * 0.14, c.dy - s * 0.20)
          ..lineTo(c.dx + s * 0.22, c.dy)
          ..lineTo(c.dx - s * 0.14, c.dy + s * 0.20)
          ..close();
        canvas.drawPath(tri, fill);

      case PlatformBrandGlyph.disneyPlus:
        // Sweeping starlight arc + crisp `+` mark.
        stroke.strokeWidth = (s * 0.072).clamp(1.2, 2.6);
        final arc = Path()
          ..moveTo(c.dx - s * 0.30, c.dy + s * 0.06)
          ..quadraticBezierTo(
            c.dx - s * 0.02,
            c.dy - s * 0.32,
            c.dx + s * 0.28,
            c.dy - s * 0.02,
          );
        canvas.drawPath(arc, stroke);
        // Plus sign at lower right.
        final px = c.dx + s * 0.04;
        final py = c.dy + s * 0.14;
        canvas.drawLine(
          Offset(px - s * 0.12, py),
          Offset(px + s * 0.12, py),
          stroke,
        );
        canvas.drawLine(
          Offset(px, py - s * 0.12),
          Offset(px, py + s * 0.12),
          stroke,
        );

      case PlatformBrandGlyph.appleTv:
        // Minimalist TV screen + apple leaf dot above.
        stroke.strokeWidth = (s * 0.072).clamp(1.2, 2.6);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(c.dx, c.dy + s * 0.02),
              width: s * 0.62,
              height: s * 0.42,
            ),
            Radius.circular(s * 0.09),
          ),
          stroke,
        );
        final tri = Path()
          ..moveTo(c.dx - s * 0.07, c.dy - s * 0.08)
          ..lineTo(c.dx + s * 0.11, c.dy + s * 0.02)
          ..lineTo(c.dx - s * 0.07, c.dy + s * 0.12)
          ..close();
        canvas.drawPath(tri, fill);
        canvas.drawLine(
          Offset(c.dx - s * 0.14, c.dy + s * 0.31),
          Offset(c.dx + s * 0.14, c.dy + s * 0.31),
          stroke,
        );

      case PlatformBrandGlyph.tencentVideo:
        // Layered ribbon play triangle.
        final back = Path()
          ..moveTo(c.dx - s * 0.20, c.dy - s * 0.24)
          ..lineTo(c.dx + s * 0.24, c.dy + s * 0.02)
          ..lineTo(c.dx - s * 0.20, c.dy + s * 0.26)
          ..close();
        canvas.drawPath(back, fill);
        final rib = Path()
          ..moveTo(c.dx - s * 0.20, c.dy + s * 0.04)
          ..lineTo(c.dx + s * 0.10, c.dy - s * 0.07)
          ..lineTo(c.dx - s * 0.20, c.dy + s * 0.26)
          ..close();
        canvas.drawPath(
          rib,
          Paint()..color = secondary ?? color.withValues(alpha: 0.55),
        );

      case PlatformBrandGlyph.iqiyi:
        // Rounded play capsule with vibrant inner triangle.
        final capsule = RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: s * 0.62, height: s * 0.48),
          Radius.circular(s * 0.22),
        );
        canvas.drawRRect(capsule, stroke);
        final tri = Path()
          ..moveTo(c.dx - s * 0.08, c.dy - s * 0.12)
          ..lineTo(c.dx + s * 0.14, c.dy)
          ..lineTo(c.dx - s * 0.08, c.dy + s * 0.12)
          ..close();
        canvas.drawPath(tri, fill);

      case PlatformBrandGlyph.youku:
        // Iconic circular ring + angled play accents.
        stroke.strokeWidth = (s * 0.095).clamp(1.6, 3.6);
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: s * 0.26),
          -math.pi * 0.85,
          math.pi * 1.45,
          false,
          stroke,
        );
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: s * 0.26),
          math.pi * 0.72,
          math.pi * 0.35,
          false,
          Paint()
            ..color = secondary ?? color.withValues(alpha: 0.65)
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke.strokeWidth
            ..strokeCap = StrokeCap.round,
        );
        final tri = Path()
          ..moveTo(c.dx - s * 0.06, c.dy - s * 0.10)
          ..lineTo(c.dx + s * 0.12, c.dy)
          ..lineTo(c.dx - s * 0.06, c.dy + s * 0.10)
          ..close();
        canvas.drawPath(tri, fill);

      case PlatformBrandGlyph.spotify:
        // Three signature curved acoustic soundwave arcs.
        for (final (dy, span, widthFactor) in const [
          (-0.14, 0.28, 0.082),
          (0.01, 0.23, 0.072),
          (0.15, 0.18, 0.064),
        ]) {
          final p = Path()
            ..moveTo(c.dx - s * span, c.dy + s * dy + s * 0.04)
            ..quadraticBezierTo(
              c.dx,
              c.dy + s * dy - s * 0.07,
              c.dx + s * span,
              c.dy + s * dy + s * 0.06,
            );
          canvas.drawPath(
            p,
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = (s * widthFactor).clamp(1.2, 3.2)
              ..strokeCap = StrokeCap.round
              ..isAntiAlias = true,
          );
        }

      case PlatformBrandGlyph.appleMusic:
        // Beamed double eighth note.
        stroke.strokeWidth = (s * 0.078).clamp(1.3, 3.0);
        final lx = c.dx - s * 0.11;
        final rx = c.dx + s * 0.19;
        canvas.drawLine(
          Offset(lx, c.dy - s * 0.18),
          Offset(lx, c.dy + s * 0.18),
          stroke,
        );
        canvas.drawLine(
          Offset(rx, c.dy - s * 0.24),
          Offset(rx, c.dy + s * 0.12),
          stroke,
        );
        final beam = Path()
          ..moveTo(lx - stroke.strokeWidth / 2, c.dy - s * 0.18)
          ..lineTo(rx + stroke.strokeWidth / 2, c.dy - s * 0.26)
          ..lineTo(rx + stroke.strokeWidth / 2, c.dy - s * 0.15)
          ..lineTo(lx - stroke.strokeWidth / 2, c.dy - s * 0.07)
          ..close();
        canvas.drawPath(beam, fill);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(lx - s * 0.06, c.dy + s * 0.20),
            width: s * 0.18,
            height: s * 0.13,
          ),
          fill,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(rx - s * 0.06, c.dy + s * 0.14),
            width: s * 0.18,
            height: s * 0.13,
          ),
          fill,
        );

      case PlatformBrandGlyph.neteaseMusic:
        // Concentric vinyl swirl + central clef note.
        stroke.strokeWidth = (s * 0.072).clamp(1.2, 2.6);
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: s * 0.28),
          -math.pi * 0.35,
          math.pi * 1.65,
          false,
          stroke,
        );
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: s * 0.14),
          math.pi * 0.15,
          math.pi * 1.5,
          false,
          stroke,
        );
        canvas.drawLine(
          Offset(c.dx + s * 0.04, c.dy - s * 0.30),
          Offset(c.dx + s * 0.04, c.dy + s * 0.08),
          stroke,
        );
        canvas.drawCircle(
          Offset(c.dx - s * 0.02, c.dy + s * 0.08),
          s * 0.06,
          fill,
        );

      case PlatformBrandGlyph.qqMusic:
        // Crisp single flagged eighth note with bright accent head.
        stroke.strokeWidth = (s * 0.085).clamp(1.4, 3.0);
        final stemX = c.dx + s * 0.06;
        canvas.drawLine(
          Offset(stemX, c.dy - s * 0.26),
          Offset(stemX, c.dy + s * 0.14),
          stroke,
        );
        final flag = Path()
          ..moveTo(stemX, c.dy - s * 0.26)
          ..quadraticBezierTo(
            stemX + s * 0.22,
            c.dy - s * 0.18,
            stemX + s * 0.16,
            c.dy - s * 0.02,
          );
        canvas.drawPath(flag, stroke);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(stemX - s * 0.10, c.dy + s * 0.16),
            width: s * 0.24,
            height: s * 0.18,
          ),
          Paint()..color = secondary ?? color,
        );

      case PlatformBrandGlyph.vpnSubUrl:
        // Global meridian circle + sleek paper-plane wing.
        stroke.strokeWidth = (s * 0.068).clamp(1.1, 2.4);
        canvas.drawCircle(c, s * 0.30, stroke);
        canvas.drawOval(
          Rect.fromCenter(center: c, width: s * 0.28, height: s * 0.60),
          stroke,
        );
        canvas.drawLine(
          Offset(c.dx - s * 0.29, c.dy),
          Offset(c.dx + s * 0.29, c.dy),
          stroke,
        );

      case PlatformBrandGlyph.v2board:
        // Sleek folded paper airplane (airport panel).
        final plane = Path()
          ..moveTo(c.dx + s * 0.30, c.dy - s * 0.26)
          ..lineTo(c.dx - s * 0.30, c.dy - s * 0.02)
          ..lineTo(c.dx - s * 0.06, c.dy + s * 0.08)
          ..lineTo(c.dx + s * 0.06, c.dy + s * 0.30)
          ..close();
        canvas.drawPath(plane, fill);
        canvas.drawLine(
          Offset(c.dx + s * 0.26, c.dy - s * 0.22),
          Offset(c.dx - s * 0.06, c.dy + s * 0.08),
          Paint()
            ..color = const Color(0xFF4F46E5)
            ..strokeWidth = (s * 0.05).clamp(1.0, 2.0),
        );

      case PlatformBrandGlyph.mullvad:
        // Armored security shield with check/bar.
        final shield = Path()
          ..moveTo(c.dx, c.dy - s * 0.32)
          ..lineTo(c.dx + s * 0.26, c.dy - s * 0.20)
          ..lineTo(c.dx + s * 0.26, c.dy + s * 0.02)
          ..quadraticBezierTo(
            c.dx + s * 0.24,
            c.dy + s * 0.24,
            c.dx,
            c.dy + s * 0.34,
          )
          ..quadraticBezierTo(
            c.dx - s * 0.24,
            c.dy + s * 0.24,
            c.dx - s * 0.26,
            c.dy + s * 0.02,
          )
          ..lineTo(c.dx - s * 0.26, c.dy - s * 0.20)
          ..close();
        canvas.drawPath(shield, stroke);
        canvas.drawCircle(c, s * 0.085, fill);

      case PlatformBrandGlyph.tailscale:
        // Signature 3×3 dot matrix (row 2 & bottom-center illuminated).
        final step = s * 0.20;
        final dotR = s * 0.062;
        final dimPaint = Paint()
          ..color = secondary ?? color.withValues(alpha: 0.38);
        for (var row = -1; row <= 1; row++) {
          for (var col = -1; col <= 1; col++) {
            final active = row == 0 || (row == 1 && col == 0);
            canvas.drawCircle(
              Offset(c.dx + col * step, c.dy + row * step),
              dotR,
              active ? fill : dimPaint,
            );
          }
        }

      case PlatformBrandGlyph.expressvpn:
        // High-speed directional beacon / diamond compass.
        stroke.strokeWidth = (s * 0.075).clamp(1.2, 2.8);
        canvas.drawCircle(c, s * 0.29, stroke);
        final beacon = Path()
          ..moveTo(c.dx, c.dy - s * 0.20)
          ..lineTo(c.dx + s * 0.14, c.dy + s * 0.16)
          ..lineTo(c.dx, c.dy + s * 0.08)
          ..lineTo(c.dx - s * 0.14, c.dy + s * 0.16)
          ..close();
        canvas.drawPath(beacon, fill);

      case PlatformBrandGlyph.icloud:
        // Clean geometric cloud silhouette.
        final cloud = Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                c.dx - s * 0.30,
                c.dy - s * 0.02,
                s * 0.60,
                s * 0.24,
              ),
              Radius.circular(s * 0.12),
            ),
          )
          ..addOval(
            Rect.fromCircle(
              center: Offset(c.dx - s * 0.06, c.dy - s * 0.06),
              radius: s * 0.18,
            ),
          )
          ..addOval(
            Rect.fromCircle(
              center: Offset(c.dx + s * 0.13, c.dy - s * 0.01),
              radius: s * 0.13,
            ),
          );
        canvas.drawPath(cloud, fill);

      case PlatformBrandGlyph.appleOne:
        // Ring halo with sleek "1" pillar inside.
        stroke.strokeWidth = (s * 0.075).clamp(1.2, 2.8);
        canvas.drawCircle(c, s * 0.30, stroke);
        canvas.drawLine(
          Offset(c.dx + s * 0.01, c.dy - s * 0.15),
          Offset(c.dx + s * 0.01, c.dy + s * 0.16),
          stroke,
        );
        canvas.drawLine(
          Offset(c.dx - s * 0.08, c.dy - s * 0.08),
          Offset(c.dx + s * 0.01, c.dy - s * 0.15),
          stroke,
        );

      case PlatformBrandGlyph.taobao88vip:
        // Black-gold royal crown silhouette.
        final crown = Path()
          ..moveTo(c.dx - s * 0.28, c.dy + s * 0.18)
          ..lineTo(c.dx - s * 0.32, c.dy - s * 0.14)
          ..lineTo(c.dx - s * 0.12, c.dy + s * 0.02)
          ..lineTo(c.dx, c.dy - s * 0.22)
          ..lineTo(c.dx + s * 0.12, c.dy + s * 0.02)
          ..lineTo(c.dx + s * 0.32, c.dy - s * 0.14)
          ..lineTo(c.dx + s * 0.28, c.dy + s * 0.18)
          ..close();
        canvas.drawPath(crown, fill);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(c.dx, c.dy + s * 0.24),
              width: s * 0.56,
              height: s * 0.07,
            ),
            Radius.circular(s * 0.03),
          ),
          fill,
        );

      case PlatformBrandGlyph.jdPlus:
        // Diamond badge + gold plus mark.
        final diamond = Path()
          ..moveTo(c.dx, c.dy - s * 0.32)
          ..lineTo(c.dx + s * 0.30, c.dy)
          ..lineTo(c.dx, c.dy + s * 0.32)
          ..lineTo(c.dx - s * 0.30, c.dy)
          ..close();
        canvas.drawPath(diamond, stroke);
        canvas.drawLine(
          Offset(c.dx - s * 0.12, c.dy),
          Offset(c.dx + s * 0.12, c.dy),
          stroke,
        );
        canvas.drawLine(
          Offset(c.dx, c.dy - s * 0.12),
          Offset(c.dx, c.dy + s * 0.12),
          stroke,
        );

      case PlatformBrandGlyph.notion:
        // Minimalist geometric N inside crisp frame.
        stroke.strokeWidth = (s * 0.072).clamp(1.2, 2.6);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c, width: s * 0.58, height: s * 0.58),
            Radius.circular(s * 0.08),
          ),
          stroke,
        );
        final nPath = Path()
          ..moveTo(c.dx - s * 0.13, c.dy + s * 0.15)
          ..lineTo(c.dx - s * 0.13, c.dy - s * 0.15)
          ..lineTo(c.dx + s * 0.13, c.dy + s * 0.15)
          ..lineTo(c.dx + s * 0.13, c.dy - s * 0.15);
        canvas.drawPath(nPath, stroke);

      case PlatformBrandGlyph.onePassword:
        // Concentric vault lock ring + vertical keyhole bar.
        stroke.strokeWidth = (s * 0.085).clamp(1.4, 3.2);
        canvas.drawCircle(c, s * 0.28, stroke);
        canvas.drawCircle(
          c,
          s * 0.16,
          Paint()
            ..color = color.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = (s * 0.055).clamp(1.0, 2.0),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c, width: s * 0.10, height: s * 0.24),
            Radius.circular(s * 0.05),
          ),
          fill,
        );

      case PlatformBrandGlyph.microsoft365:
        // Classic 4-tile Microsoft window grid.
        final gap = s * 0.045;
        final tile = s * 0.24;
        final startX = c.dx - tile - gap / 2;
        final startY = c.dy - tile - gap / 2;
        final colors = [
          const Color(0xFFF25022),
          const Color(0xFF7FBA00),
          const Color(0xFF00A4EF),
          const Color(0xFFFFB900),
        ];
        final rects = [
          Rect.fromLTWH(startX, startY, tile, tile),
          Rect.fromLTWH(startX + tile + gap, startY, tile, tile),
          Rect.fromLTWH(startX, startY + tile + gap, tile, tile),
          Rect.fromLTWH(startX + tile + gap, startY + tile + gap, tile, tile),
        ];
        for (var i = 0; i < 4; i++) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(rects[i], Radius.circular(s * 0.03)),
            Paint()..color = colors[i],
          );
        }

      case PlatformBrandGlyph.setapp:
        // Layered amber diamond prism.
        final outer = Path()
          ..moveTo(c.dx, c.dy - s * 0.31)
          ..lineTo(c.dx + s * 0.26, c.dy)
          ..lineTo(c.dx, c.dy + s * 0.31)
          ..lineTo(c.dx - s * 0.26, c.dy)
          ..close();
        canvas.drawPath(outer, stroke);
        final inner = Path()
          ..moveTo(c.dx, c.dy - s * 0.15)
          ..lineTo(c.dx + s * 0.13, c.dy)
          ..lineTo(c.dx, c.dy + s * 0.15)
          ..lineTo(c.dx - s * 0.13, c.dy)
          ..close();
        canvas.drawPath(inner, fill);

      case PlatformBrandGlyph.baiduNetdisk:
        // Dual cloud circles + infinity bridge.
        stroke.strokeWidth = (s * 0.08).clamp(1.3, 3.0);
        canvas.drawCircle(
          Offset(c.dx - s * 0.14, c.dy + s * 0.08),
          s * 0.14,
          stroke,
        );
        canvas.drawCircle(
          Offset(c.dx + s * 0.14, c.dy + s * 0.08),
          s * 0.14,
          stroke,
        );
        canvas.drawCircle(Offset(c.dx, c.dy - s * 0.14), s * 0.10, fill);
    }
  }

  void _drawFourPointStar(Canvas canvas, Offset center, double r, Paint paint) {
    final k = r * 0.22;
    final path = Path()
      ..moveTo(center.dx, center.dy - r)
      ..quadraticBezierTo(
        center.dx + k,
        center.dy - k,
        center.dx + r,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + k,
        center.dy + k,
        center.dx,
        center.dy + r,
      )
      ..quadraticBezierTo(
        center.dx - k,
        center.dy + k,
        center.dx - r,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - k,
        center.dy - k,
        center.dx,
        center.dy - r,
      )
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant BrandGlyphPainter oldDelegate) =>
      oldDelegate.glyph != glyph ||
      oldDelegate.color != color ||
      oldDelegate.secondary != secondary;
}
