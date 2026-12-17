import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/field_conflict.dart';
import '../../../shared/widgets/app_button.dart';
import '../account_reading.dart';

/// "读取到的到期日是 1月5日，与你填写的 1月3日不同 [用读取的] [保留我的]"
/// (docs/design/04 §2). Read values never silently overwrite manual ones.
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

    return Container(
      margin: EdgeInsets.only(top: t.space.s3),
      padding: EdgeInsets.all(t.space.s3),
      decoration: BoxDecoration(
        color: t.colors.accentSoft,
        borderRadius: BorderRadius.circular(t.radius.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '读取到的$name是 ${fieldValue(conflict.readValue, today)}，'
            '与你填写的 ${fieldValue(conflict.currentValue, today)} 不同',
            style: t.text.subhead,
          ),
          SizedBox(height: t.space.s2),
          Wrap(
            spacing: t.space.s2,
            children: [
              AppButton.primary(label: '用读取的', onPressed: () => resolve(true)),
              AppButton(label: '保留我的', onPressed: () => resolve(false)),
            ],
          ),
        ],
      ),
    );
  }
}
