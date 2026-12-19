import 'package:material_ui/material_ui.dart';

import '../../domain/entities/platform.dart';
import 'platform_vector_paths.dart';
import 'svg_path_parser.dart';

export 'platform_vector_paths.dart'
    show PlatformBrandGlyph, kPlatformBrandVectors;

/// Resolved visual specification for rendering a platform icon.
///
/// Built-in platform defaults and unmatched fallbacks use pure monochrome
/// rendering ([isMonochromeDefault] == `true`): solid black (`#000000`) on light
/// theme, solid white (`#FFFFFF`) on dark theme, with transparent background and
/// no gradients, colored fills, borders, or extra decoration.
///
/// Explicit user-selected custom icons (`ico:<id>@<swatch>`) preserve the user's
/// chosen icon and color swatch ([isMonochromeDefault] == `false`).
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
    this.isMonochromeDefault = false,
  });

  /// Constructs a pure monochrome default spec: `#000000` in light mode,
  /// `#FFFFFF` in dark mode, with a transparent background.
  const PlatformIconSpec.monochrome({
    required this.id,
    required PlatformBrandGlyph this.brandGlyph,
  }) : backgroundLight = Colors.transparent,
       backgroundDark = Colors.transparent,
       foregroundLight = const Color(0xFF000000),
       foregroundDark = const Color(0xFFFFFFFF),
       iconData = null,
       isMonochromeDefault = true;

  final String id;
  final Color backgroundLight;
  final Color backgroundDark;
  final Color foregroundLight;
  final Color foregroundDark;
  final PlatformBrandGlyph? brandGlyph;
  final IconData? iconData;
  final bool isMonochromeDefault;

  Color backgroundFor(Brightness brightness) =>
      brightness == Brightness.dark ? backgroundDark : backgroundLight;

  Color foregroundFor(Brightness brightness) =>
      brightness == Brightness.dark ? foregroundDark : foregroundLight;
}

/// Palette swatch for explicit user-customized platform icons.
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

/// 10 curated, low-glare swatches available when a user explicitly customizes
/// a custom subscription's icon color.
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

/// Central registry resolving monochrome brand-authentic specs for all 36
/// built-in platforms, the monochrome fallback for unmatched/default custom
/// platforms, and explicitly user-chosen icons from the 64-icon library.
abstract final class PlatformIconRegistry {
  static final Map<String, SelectablePlatformIcon> _selectableById = {
    for (final icon in kSelectablePlatformIcons) icon.id: icon,
  };

  static final Map<String, PlatformColorSwatch> _swatchById = {
    for (final s in kPlatformIconSwatches) s.id: s,
  };

  /// System monochrome fallback for unmatched platforms or custom platforms
  /// without an explicit user-chosen icon.
  static const PlatformIconSpec defaultFallbackSpec =
      PlatformIconSpec.monochrome(
        id: '__default__',
        brandGlyph: PlatformBrandGlyph.genericDefault,
      );

  /// Pure monochrome default vector specs for all 36 built-in platforms.
  static const Map<String, PlatformIconSpec> builtInSpecs = {
    // AI Tools (10)
    'chatgpt': PlatformIconSpec.monochrome(
      id: 'chatgpt',
      brandGlyph: PlatformBrandGlyph.chatgpt,
    ),
    'claude': PlatformIconSpec.monochrome(
      id: 'claude',
      brandGlyph: PlatformBrandGlyph.claude,
    ),
    'runninghub': PlatformIconSpec.monochrome(
      id: 'runninghub',
      brandGlyph: PlatformBrandGlyph.runninghub,
    ),
    'cursor': PlatformIconSpec.monochrome(
      id: 'cursor',
      brandGlyph: PlatformBrandGlyph.cursor,
    ),
    'midjourney': PlatformIconSpec.monochrome(
      id: 'midjourney',
      brandGlyph: PlatformBrandGlyph.midjourney,
    ),
    'perplexity': PlatformIconSpec.monochrome(
      id: 'perplexity',
      brandGlyph: PlatformBrandGlyph.perplexity,
    ),
    'deepseek': PlatformIconSpec.monochrome(
      id: 'deepseek',
      brandGlyph: PlatformBrandGlyph.deepseek,
    ),
    'github_copilot': PlatformIconSpec.monochrome(
      id: 'github_copilot',
      brandGlyph: PlatformBrandGlyph.githubCopilot,
    ),
    'gemini': PlatformIconSpec.monochrome(
      id: 'gemini',
      brandGlyph: PlatformBrandGlyph.gemini,
    ),
    'poe': PlatformIconSpec.monochrome(
      id: 'poe',
      brandGlyph: PlatformBrandGlyph.poe,
    ),

    // Video (8)
    'netflix': PlatformIconSpec.monochrome(
      id: 'netflix',
      brandGlyph: PlatformBrandGlyph.netflix,
    ),
    'bilibili': PlatformIconSpec.monochrome(
      id: 'bilibili',
      brandGlyph: PlatformBrandGlyph.bilibili,
    ),
    'youtube_premium': PlatformIconSpec.monochrome(
      id: 'youtube_premium',
      brandGlyph: PlatformBrandGlyph.youtube,
    ),
    'disney_plus': PlatformIconSpec.monochrome(
      id: 'disney_plus',
      brandGlyph: PlatformBrandGlyph.disneyPlus,
    ),
    'apple_tv_plus': PlatformIconSpec.monochrome(
      id: 'apple_tv_plus',
      brandGlyph: PlatformBrandGlyph.appleTv,
    ),
    'tencent_video': PlatformIconSpec.monochrome(
      id: 'tencent_video',
      brandGlyph: PlatformBrandGlyph.tencentVideo,
    ),
    'iqiyi': PlatformIconSpec.monochrome(
      id: 'iqiyi',
      brandGlyph: PlatformBrandGlyph.iqiyi,
    ),
    'youku': PlatformIconSpec.monochrome(
      id: 'youku',
      brandGlyph: PlatformBrandGlyph.youku,
    ),

    // Music (4)
    'spotify': PlatformIconSpec.monochrome(
      id: 'spotify',
      brandGlyph: PlatformBrandGlyph.spotify,
    ),
    'apple_music': PlatformIconSpec.monochrome(
      id: 'apple_music',
      brandGlyph: PlatformBrandGlyph.appleMusic,
    ),
    'netease_music': PlatformIconSpec.monochrome(
      id: 'netease_music',
      brandGlyph: PlatformBrandGlyph.neteaseMusic,
    ),
    'qq_music': PlatformIconSpec.monochrome(
      id: 'qq_music',
      brandGlyph: PlatformBrandGlyph.qqMusic,
    ),

    // VPN & Network (5)
    'vpn_sub_url': PlatformIconSpec.monochrome(
      id: 'vpn_sub_url',
      brandGlyph: PlatformBrandGlyph.vpnSubUrl,
    ),
    'v2board_panel': PlatformIconSpec.monochrome(
      id: 'v2board_panel',
      brandGlyph: PlatformBrandGlyph.v2board,
    ),
    'mullvad': PlatformIconSpec.monochrome(
      id: 'mullvad',
      brandGlyph: PlatformBrandGlyph.mullvad,
    ),
    'tailscale': PlatformIconSpec.monochrome(
      id: 'tailscale',
      brandGlyph: PlatformBrandGlyph.tailscale,
    ),
    'expressvpn': PlatformIconSpec.monochrome(
      id: 'expressvpn',
      brandGlyph: PlatformBrandGlyph.expressvpn,
    ),

    // Productivity, Cloud & Membership (9)
    'icloud_plus': PlatformIconSpec.monochrome(
      id: 'icloud_plus',
      brandGlyph: PlatformBrandGlyph.icloud,
    ),
    'apple_one': PlatformIconSpec.monochrome(
      id: 'apple_one',
      brandGlyph: PlatformBrandGlyph.appleOne,
    ),
    'taobao_88vip': PlatformIconSpec.monochrome(
      id: 'taobao_88vip',
      brandGlyph: PlatformBrandGlyph.taobao88vip,
    ),
    'jd_plus': PlatformIconSpec.monochrome(
      id: 'jd_plus',
      brandGlyph: PlatformBrandGlyph.jdPlus,
    ),
    'notion': PlatformIconSpec.monochrome(
      id: 'notion',
      brandGlyph: PlatformBrandGlyph.notion,
    ),
    '1password': PlatformIconSpec.monochrome(
      id: '1password',
      brandGlyph: PlatformBrandGlyph.onePassword,
    ),
    'microsoft_365': PlatformIconSpec.monochrome(
      id: 'microsoft_365',
      brandGlyph: PlatformBrandGlyph.microsoft365,
    ),
    'setapp': PlatformIconSpec.monochrome(
      id: 'setapp',
      brandGlyph: PlatformBrandGlyph.setapp,
    ),
    'baidu_netdisk': PlatformIconSpec.monochrome(
      id: 'baidu_netdisk',
      brandGlyph: PlatformBrandGlyph.baiduNetdisk,
    ),
  };

  /// Looks up the built-in monochrome brand spec by [platformId].
  static PlatformIconSpec? resolveBuiltIn(String platformId) =>
      builtInSpecs[platformId];

  /// Looks up a selectable icon by its short [iconId].
  static SelectablePlatformIcon? selectableById(String iconId) =>
      _selectableById[iconId];

  /// Looks up a palette swatch by [swatchId], falling back to the first swatch.
  static PlatformColorSwatch swatchById(String? swatchId) =>
      _swatchById[swatchId] ?? kPlatformIconSwatches.first;

  /// Resolves an explicit user-chosen [PlatformIconSpec] from an encoded
  /// `ico:<id>@<swatch>` string. Returns `null` when not encoded or unknown.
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
      isMonochromeDefault: false,
    );
  }

  /// Resolves the vector icon spec for any [platform]:
  /// 1. Explicit user-chosen encoded icon (`ico:<id>@<swatch>`) — preserves
  ///    custom icon and swatch color.
  /// 2. Built-in 36-platform monochrome brand emblem.
  /// 3. Plain user-entered emoji (`iconEmoji != null`) — returns `null` so
  ///    [PlatformAvatar] renders the user's emoji cleanly.
  /// 4. Unmatched / system-default custom platform — returns
  ///    [defaultFallbackSpec] (monochrome black/white without colored fill).
  static PlatformIconSpec? resolveForPlatform(Platform platform) {
    final encoded = resolveEncoded(platform.iconEmoji);
    if (encoded != null) return encoded;
    final builtIn = resolveBuiltIn(platform.id);
    if (builtIn != null) return builtIn;
    final rawEmoji = platform.iconEmoji?.trim();
    if (rawEmoji != null && rawEmoji.isNotEmpty) {
      return null;
    }
    return defaultFallbackSpec;
  }
}

/// Renders a [PlatformBrandGlyph] offline SVG vector cleanly at any square size.
class BrandGlyphPainter extends CustomPainter {
  const BrandGlyphPainter({
    required this.glyph,
    required this.color,
    this.contained = false,
  });

  final PlatformBrandGlyph glyph;
  final Color color;

  /// True when drawn inside a filled swatch tile (adds breathing room inside
  /// the squircle). False for bare monochrome default icons.
  final bool contained;

  @override
  void paint(Canvas canvas, Size size) {
    final vector =
        kPlatformBrandVectors[glyph] ??
        kPlatformBrandVectors[PlatformBrandGlyph.genericDefault]!;
    SvgGlyphCache.paint(
      canvas,
      size,
      vector,
      color: color,
      contained: contained,
    );
  }

  @override
  bool shouldRepaint(covariant BrandGlyphPainter oldDelegate) =>
      oldDelegate.glyph != glyph ||
      oldDelegate.color != color ||
      oldDelegate.contained != contained;
}
