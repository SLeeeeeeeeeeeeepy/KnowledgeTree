import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/topic.dart';
import '../providers/topic_providers.dart';

class TopicFormScreen extends ConsumerStatefulWidget {
  const TopicFormScreen({super.key, this.parentId, this.editId});

  /// When creating a subtopic.
  final String? parentId;

  /// When editing an existing topic.
  final String? editId;

  @override
  ConsumerState<TopicFormScreen> createState() => _TopicFormScreenState();
}

class _TopicFormScreenState extends ConsumerState<TopicFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  bool _loading = false;
  bool _initialised = false;
  Topic? _editingTopic;

  bool get _isEditing => widget.editId != null;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isEditing && !_initialised) {
      final topicAsync = ref.watch(topicByIdProvider(widget.editId!));
      return topicAsync.when(
        loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (e, _) => Scaffold(body: Center(child: Text(e.toString()))),
        data: (topic) {
          if (topic != null && !_initialised) {
            _editingTopic = topic;
            _titleCtrl.text = topic.title;
            _descCtrl.text = topic.description ?? '';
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
        title: Text(_isEditing ? 'Edit Topic' : 'New Topic'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Title *',
                hintText: 'e.g. Data Structures',
              ),
              textCapitalization: TextCapitalization.sentences,
              maxLength: 200,
              autofocus: !_isEditing,
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Title is required.' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descCtrl,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                hintText: 'Brief description of this topic',
                alignLabelWithHint: true,
              ),
              textCapitalization: TextCapitalization.sentences,
              maxLines: 4,
              maxLength: 2000,
            ),
            const SizedBox(height: 24),
            _loading
                ? const Center(child: CircularProgressIndicator())
                : FilledButton(
                    onPressed: _submit,
                    child: Text(_isEditing ? 'Save Changes' : 'Create Topic'),
                  ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      final repo = ref.read(topicRepositoryProvider);
      if (_isEditing && _editingTopic != null) {
        await repo.updateTopic(
          _editingTopic!.copyWith(
            title: _titleCtrl.text.trim(),
            description: _descCtrl.text.trim().isNotEmpty ? _descCtrl.text.trim() : null,
          ),
        );
      } else {
        await repo.createTopic(
          parentId: widget.parentId,
          title: _titleCtrl.text.trim(),
          description: _descCtrl.text.trim().isNotEmpty ? _descCtrl.text.trim() : null,
        );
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
