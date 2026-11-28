import 'package:drift/drift.dart';

class LocalReactions extends Table {
  TextColumn get id => text()();
  TextColumn get roomId => text()();
  TextColumn get messageId => text()();
  TextColumn get userId => text()();
  TextColumn get emoji => text()();
  TextColumn get createdAt => text()();

  @override
  Set<Column<Object>>? get primaryKey => <Column<Object>>{id};
}
