// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'practice_result_dao.dart';

// ignore_for_file: type=lint
mixin _$PracticeResultDaoMixin on DatabaseAccessor<AppDatabase> {
  $TopicsTable get topics => attachedDatabase.topics;
  $QuestionsTable get questions => attachedDatabase.questions;
  $PracticeResultsTable get practiceResults => attachedDatabase.practiceResults;
  PracticeResultDaoManager get managers => PracticeResultDaoManager(this);
}

class PracticeResultDaoManager {
  final _$PracticeResultDaoMixin _db;
  PracticeResultDaoManager(this._db);
  $$TopicsTableTableManager get topics =>
      $$TopicsTableTableManager(_db.attachedDatabase, _db.topics);
  $$QuestionsTableTableManager get questions =>
      $$QuestionsTableTableManager(_db.attachedDatabase, _db.questions);
  $$PracticeResultsTableTableManager get practiceResults =>
      $$PracticeResultsTableTableManager(
        _db.attachedDatabase,
        _db.practiceResults,
      );
}
