import 'dart:convert';
import 'dart:typed_data';

/// One question/answer pair taken from an import file.
class ImportedQuestion {
  const ImportedQuestion({required this.prompt, required this.answer});

  final String prompt;
  final String answer;

  @override
  bool operator ==(Object other) =>
      other is ImportedQuestion &&
      other.prompt == prompt &&
      other.answer == answer;

  @override
  int get hashCode => Object.hash(prompt, answer);
}

/// Lines that could not be imported, numbered as they appear in the file.
class QuestionImportParseResult {
  const QuestionImportParseResult({
    required this.questions,
    required this.skippedLineNumbers,
  });

  final List<ImportedQuestion> questions;

  /// 1-based line numbers, including blank lines, so they match a text editor.
  final List<int> skippedLineNumbers;
}

/// How many questions were saved, and which source lines were rejected.
class QuestionImportResult {
  const QuestionImportResult({
    required this.imported,
    required this.skippedLineNumbers,
  });

  final int imported;
  final List<int> skippedLineNumbers;

  int get skippedLines => skippedLineNumbers.length;
}

/// Decodes import-file bytes as UTF-8.
///
/// Throws [FormatException] when the bytes are not valid UTF-8.
String decodeQuestionImportBytes(Uint8List bytes) => utf8.decode(bytes);

/// Parses a `.txt` import.
///
/// One line is one question. The first `::` splits the question from the
/// answer. Surrounding spaces on each side are removed. Blank lines are
/// ignored. A line is skipped when it has no `::`, or when the question or
/// the answer is empty after trimming.
QuestionImportParseResult parseQuestionImportFile(String content) {
  final text = content.startsWith('\uFEFF') ? content.substring(1) : content;
  final lines = text.split(RegExp(r'\r\n|\n|\r'));
  final questions = <ImportedQuestion>[];
  final skippedLineNumbers = <int>[];

  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (line.trim().isEmpty) continue;

    final separator = line.indexOf('::');
    if (separator < 0) {
      skippedLineNumbers.add(i + 1);
      continue;
    }

    final prompt = line.substring(0, separator).trim();
    final answer = line.substring(separator + 2).trim();
    if (prompt.isEmpty || answer.isEmpty) {
      skippedLineNumbers.add(i + 1);
      continue;
    }

    questions.add(ImportedQuestion(prompt: prompt, answer: answer));
  }

  return QuestionImportParseResult(
    questions: questions,
    skippedLineNumbers: skippedLineNumbers,
  );
}
