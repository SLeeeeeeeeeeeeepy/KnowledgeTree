import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/question_import.dart';
import '../providers/question_providers.dart';

/// Imports a `.txt` file into the topic that is currently open.
class ImportQuestionsButton extends ConsumerStatefulWidget {
  const ImportQuestionsButton({super.key, required this.topicId});

  final String topicId;

  @override
  ConsumerState<ImportQuestionsButton> createState() =>
      _ImportQuestionsButtonState();
}

class _ImportQuestionsButtonState extends ConsumerState<ImportQuestionsButton> {
  bool _busy = false;

  Future<void> _import() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Import questions',
        type: FileType.custom,
        allowedExtensions: const ['txt'],
      );
      if (!mounted || file == null) return;
      if (!_isTxt(file)) {
        _snack('Choose a .txt file.');
        return;
      }

      final bytes = await file.readAsBytes();
      if (!mounted) return;

      final String content;
      try {
        content = decodeQuestionImportBytes(bytes);
      } on FormatException {
        _snack('Could not read this file. Save it as UTF-8 text.');
        return;
      }

      final result = await ref
          .read(questionRepositoryProvider)
          .importQuestionsFromText(topicId: widget.topicId, content: content);
      if (!mounted) return;
      await _present(result);
    } catch (e) {
      if (mounted) _snack('Could not import questions: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _isTxt(PlatformFile file) {
    final extension = file.extension?.toLowerCase();
    if (extension == 'txt') return true;
    return file.name.toLowerCase().endsWith('.txt');
  }

  Future<void> _present(QuestionImportResult result) async {
    if (result.imported > 0 && result.skippedLineNumbers.isEmpty) {
      final noun = result.imported == 1 ? 'question' : 'questions';
      _snack('Added ${result.imported} $noun.');
      return;
    }

    final title = result.imported == 0
        ? 'No questions added'
        : 'Import finished';
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(_resultMessage(result)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Each line: Question :: Answer',
      child: TextButton.icon(
        onPressed: _busy ? null : _import,
        icon: _busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.upload_file_outlined, size: 18),
        label: const Text('Import'),
      ),
    );
  }
}

String _resultMessage(QuestionImportResult result) {
  final buffer = StringBuffer();
  if (result.imported == 0) {
    if (result.skippedLineNumbers.isEmpty) {
      buffer.write('This file has no questions.');
    } else {
      buffer.write(
        'No questions were added. ${_skippedSentence(result.skippedLineNumbers)}',
      );
    }
  } else {
    final noun = result.imported == 1 ? 'question' : 'questions';
    buffer.write(
      'Added ${result.imported} $noun to this topic. ${_skippedSentence(result.skippedLineNumbers)}',
    );
  }
  buffer.write('\n\nEach line should look like:\nQuestion :: Answer');
  return buffer.toString();
}

String _skippedSentence(List<int> lines) {
  if (lines.length == 1) return 'Skipped invalid line ${lines.single}.';
  if (lines.length <= 8) return 'Skipped invalid lines ${lines.join(', ')}.';
  return 'Skipped ${lines.length} invalid lines.';
}
