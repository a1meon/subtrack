import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/field_conflict.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../account_reading.dart';

/// "读取到的到期日是 1月5日，与你填写的 1月3日不同 [用读取的] [保留我的]"
/// (V2.1 Editorial & Frameless Craft): frameless row with a restrained
/// single-layer segmented choice control (no thick box borders).
class ConflictRow extends ConsumerWidget {
  const ConflictRow({
    super.key,
    required this.conflict,
    required this.onResolved,
  });

  final FieldConflict conflict;
  final VoidCallback onResolved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final c = t.colors;
    final today = ref.watch(clockProvider).today();
    final name = fieldName(conflict.field);

    Future<void> resolve(bool useRead) async {
      await ref
          .read(readerServiceProvider)
          .resolveConflict(
            conflict.subscriptionId,
            conflict.field,
            useRead: useRead,
          );
      onResolved();
    }

    return Padding(
      padding: EdgeInsets.symmetric(vertical: t.space.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '读取到的$name是 ${fieldValue(conflict.readValue, today)}，'
            '与你填写的 ${fieldValue(conflict.currentValue, today)} 不同',
            style: t.text.subhead.copyWith(color: c.textPrimary),
          ),
          SizedBox(height: t.space.s3),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: c.bgSubtle,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _SegmentChoice(
                    label: '用读取的',
                    emphasized: true,
                    onTap: () => resolve(true),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _SegmentChoice(
                    label: '保留我的',
                    emphasized: false,
                    onTap: () => resolve(false),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentChoice extends StatelessWidget {
  const _SegmentChoice({
    required this.label,
    required this.emphasized,
    required this.onTap,
  });

  final String label;
  final bool emphasized;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return TactileScale(
      child: Container(
        decoration: BoxDecoration(
          color: emphasized ? c.bgThumb : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: emphasized ? t.elevation.thumb : const [],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: t.text.subhead.copyWith(
                  fontSize: 13,
                  fontWeight: emphasized ? FontWeight.w600 : FontWeight.w500,
                  color: emphasized ? c.textPrimary : c.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
