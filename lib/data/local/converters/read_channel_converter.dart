import 'package:drift/drift.dart';

import '../../../domain/entities/read_channel.dart';

/// Stores [ReadChannel] as its canonical V2 snake_case wire string
/// (`sub_url`, `tpl_v2board`, `tpl_sspanel`, `api_key`).
class ReadChannelConverter extends TypeConverter<ReadChannel, String> {
  const ReadChannelConverter();

  @override
  ReadChannel fromSql(String fromDb) => ReadChannel.fromWire(fromDb);

  @override
  String toSql(ReadChannel value) => value.wireValue;
}
