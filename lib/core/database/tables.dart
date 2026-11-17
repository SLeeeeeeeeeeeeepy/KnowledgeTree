// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint

// Database tables for Knowledge Tree app.
// Run: dart run build_runner build --delete-conflicting-outputs

import 'package:drift/drift.dart';

// ---------------------------------------------------------------------------
// Tables
// ---------------------------------------------------------------------------

@DataClassName('DbTopic')
class Topics extends Table {
  TextColumn get id => text()();
  TextColumn get parentId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('DbQuestion')
class Questions extends Table {
  TextColumn get id => text()();
  TextColumn get topicId => text().references(Topics, #id, onDelete: KeyAction.cascade)();
  TextColumn get type => text()(); // BIDIRECTIONAL | OPEN_ENDED
  TextColumn get prompt => text()();
  TextColumn get expectedAnswer => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('DbPracticeResult')
class PracticeResults extends Table {
  TextColumn get id => text()();
  TextColumn get questionId => text().references(Questions, #id, onDelete: KeyAction.cascade)();
  TextColumn get direction => text().nullable()(); // FORWARD | REVERSE | null for open-ended
  TextColumn get rating => text()(); // AGAIN | PARTIAL | KNOWN
  DateTimeColumn get answeredAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
