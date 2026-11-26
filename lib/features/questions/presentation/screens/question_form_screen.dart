import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/question.dart';
import '../providers/question_providers.dart';

class QuestionFormScreen extends ConsumerStatefulWidget {
  const QuestionFormScreen({super.key, this.topicId, this.editId});

  final String? topicId;
  final String? editId;

  @override
  ConsumerState<QuestionFormScreen> createState() => _QuestionFormScreenState();
}

class _QuestionDraft {
  _QuestionDraft(this.id);

  final int id;
  final promptCtrl = TextEditingController();
  final answerCtrl = TextEditingController();
  final promptFocus = FocusNode();

  void dispose() {
    promptCtrl.dispose();
    answerCtrl.dispose();
    promptFocus.dispose();
  }
}

class _QuestionFormScreenState extends ConsumerState<QuestionFormScreen> {
  static const _maxQuestions = 20;

  final _formKey = GlobalKey<FormState>();
  final List<_QuestionDraft> _drafts = [_QuestionDraft(0)];
  int _nextDraftId = 1;

  QuestionType _type = QuestionType.bidirectional;
  bool _loading = false;
  bool _initialised = false;
  Question? _editingQuestion;

  bool get _isEditing => widget.editId != null;
  bool get _canAddMore => !_isEditing && _drafts.length < _maxQuestions;

  @override
  void dispose() {
    for (final draft in _drafts) {
      draft.dispose();
    }
    super.dispose();
  }

  void _addDraft() {
    if (!_canAddMore) return;
    final draft = _QuestionDraft(_nextDraftId++);
    setState(() => _drafts.add(draft));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) draft.promptFocus.requestFocus();
    });
  }

  void _removeDraft(int index) {
    if (_drafts.length <= 1) return;
    final removed = _drafts[index];
    setState(() => _drafts.removeAt(index));
    WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
  }

  @override
  Widget build(BuildContext context) {
    if (_isEditing && !_initialised) {
      final questionAsync = ref.watch(questionByIdProvider(widget.editId!));
      return questionAsync.when(
        loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (e, _) => Scaffold(body: Center(child: Text(e.toString()))),
        data: (q) {
          if (q != null && !_initialised) {
            _editingQuestion = q;
            _type = q.type;
            _drafts.first.promptCtrl.text = q.prompt;
            _drafts.first.answerCtrl.text = q.expectedAnswer;
            _initialised = true;
          }
          return _buildScaffold();
        },
      );
    }
    return _buildScaffold();
  }

  Widget _buildScaffold() {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Question' : 'New Question'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Type selector
            Text('Question Type', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            _TypeSelector(
              selected: _type,
              onChanged: _isEditing ? null : (t) => setState(() => _type = t),
            ),
            if (_isEditing)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Question type cannot be changed after creation.',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Theme.of(context).colorScheme.outline),
                ),
              ),
            const SizedBox(height: 20),

            for (var i = 0; i < _drafts.length; i++) ...[
              _buildQuestionFields(i),
              const SizedBox(height: 8),
            ],

            if (!_isEditing) ...[
              const SizedBox(height: 4),
              _buildAddButton(),
            ],
            const SizedBox(height: 24),

            _loading
                ? const Center(child: CircularProgressIndicator())
                : FilledButton(
                    onPressed: _submit,
                    child: Text(_submitLabel),
                  ),
          ],
        ),
      ),
    );
  }

  String get _submitLabel {
    if (_isEditing) return 'Save Changes';
    if (_drafts.length == 1) return 'Add Question';
    return 'Add ${_drafts.length} Questions';
  }

  Widget _buildQuestionFields(int index) {
    final draft = _drafts[index];
    final showHeader = !_isEditing && _drafts.length > 1;

    return Column(
      key: ValueKey(draft.id),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader)
          Row(
            children: [
              Text(
                'Question ${index + 1}',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Remove question',
                onPressed: _loading ? null : () => _removeDraft(index),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        TextFormField(
          controller: draft.promptCtrl,
          focusNode: draft.promptFocus,
          decoration: InputDecoration(
            labelText: _promptLabel,
            hintText: _promptHint,
            alignLabelWithHint: true,
          ),
          textCapitalization: TextCapitalization.sentences,
          maxLines: 4,
          maxLength: 2000,
          validator: (v) =>
              v == null || v.trim().isEmpty ? 'This field is required.' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: draft.answerCtrl,
          decoration: InputDecoration(
            labelText: _answerLabel,
            hintText: _answerHint,
            alignLabelWithHint: true,
          ),
          textCapitalization: TextCapitalization.sentences,
          maxLines: 6,
          maxLength: 4000,
          validator: (v) =>
              v == null || v.trim().isEmpty ? 'This field is required.' : null,
        ),
      ],
    );
  }

  Widget _buildAddButton() {
    final atLimit = _drafts.length >= _maxQuestions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: atLimit || _loading ? null : _addDraft,
          icon: const Icon(Icons.add),
          label: Text(
            atLimit ? 'Maximum of $_maxQuestions questions' : 'Add another question',
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${_drafts.length} / $_maxQuestions',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
        ),
      ],
    );
  }

  String get _promptLabel =>
      _type == QuestionType.bidirectional ? 'Front (Prompt) *' : 'Question *';

  String get _promptHint => _type == QuestionType.bidirectional
      ? 'e.g. English: "apple"'
      : 'e.g. Why is composition preferred over inheritance?';

  String get _answerLabel =>
      _type == QuestionType.bidirectional ? 'Back (Answer) *' : 'Reference Answer *';

  String get _answerHint => _type == QuestionType.bidirectional
      ? 'e.g. Russian: "яблоко"'
      : 'e.g. Composition allows changing behaviour at runtime...';

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      final repo = ref.read(questionRepositoryProvider);
      if (_isEditing && _editingQuestion != null) {
        final draft = _drafts.first;
        await repo.updateQuestion(
          _editingQuestion!.copyWith(
            prompt: draft.promptCtrl.text.trim(),
            expectedAnswer: draft.answerCtrl.text.trim(),
          ),
        );
      } else {
        for (final draft in _drafts) {
          await repo.createQuestion(
            topicId: widget.topicId!,
            type: _type,
            prompt: draft.promptCtrl.text.trim(),
            expectedAnswer: draft.answerCtrl.text.trim(),
          );
        }
      }
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

// ---------------------------------------------------------------------------
// Type selector widget
// ---------------------------------------------------------------------------

class _TypeSelector extends StatelessWidget {
  const _TypeSelector({required this.selected, this.onChanged});
  final QuestionType selected;
  final ValueChanged<QuestionType>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
            child: _TypeOption(
                type: QuestionType.bidirectional,
                selected: selected,
                onChanged: onChanged)),
        const SizedBox(width: 8),
        Expanded(
            child: _TypeOption(
                type: QuestionType.openEnded,
                selected: selected,
                onChanged: onChanged)),
      ],
    );
  }
}

class _TypeOption extends StatelessWidget {
  const _TypeOption(
      {required this.type, required this.selected, this.onChanged});
  final QuestionType type;
  final QuestionType selected;
  final ValueChanged<QuestionType>? onChanged;

  @override
  Widget build(BuildContext context) {
    final isSelected = type == selected;
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onChanged == null ? null : () => onChanged!(type),
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? colors.primary : colors.outlineVariant,
            width: isSelected ? 2 : 1,
          ),
          color: isSelected ? colors.primaryContainer : colors.surface,
        ),
        child: Column(
          children: [
            Icon(
              type == QuestionType.bidirectional
                  ? Icons.swap_horiz
                  : Icons.help_outline,
              color: isSelected ? colors.primary : colors.outline,
            ),
            const SizedBox(height: 4),
            Text(
              type.displayName,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isSelected ? colors.primary : colors.onSurfaceVariant,
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
