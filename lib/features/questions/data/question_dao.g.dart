// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'question_dao.dart';

// ignore_for_file: type=lint
mixin _$QuestionDaoMixin on DatabaseAccessor<AppDatabase> {
  $TopicsTable get topics => attachedDatabase.topics;
  $QuestionsTable get questions => attachedDatabase.questions;
  QuestionDaoManager get managers => QuestionDaoManager(this);
}

class QuestionDaoManager {
  final _$QuestionDaoMixin _db;
  QuestionDaoManager(this._db);
  $$TopicsTableTableManager get topics =>
      $$TopicsTableTableManager(_db.attachedDatabase, _db.topics);
  $$QuestionsTableTableManager get questions =>
      $$QuestionsTableTableManager(_db.attachedDatabase, _db.questions);
}
