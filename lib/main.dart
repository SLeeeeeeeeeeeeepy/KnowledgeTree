import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/database/app_database.dart';
import 'core/database/database_provider.dart';
import 'core/database/sample_data.dart';
import 'core/theme/theme_provider.dart';
import 'features/questions/data/question_repository.dart';
import 'features/topics/data/topic_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase();

  final hasSeeded = prefs.getBool('has_seeded_sample_data') ?? false;
  if (!hasSeeded) {
    final topicRepo = TopicRepository(db);
    final existingTopics = await topicRepo.getAllTopics();
    if (existingTopics.isEmpty) {
      final questionRepo = QuestionRepository(db);
      await SampleDataLoader.loadSampleData(topicRepo, questionRepo);
    }
    await prefs.setBool('has_seeded_sample_data', true);
  }

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const KnowledgeTreeApp(),
    ),
  );
}
