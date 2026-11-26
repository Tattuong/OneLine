import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_scope.dart';
import '../core/services/photo_service.dart';
import '../models/line_entry.dart';
import '../widgets/ink_ui.dart';

class ComposeScreen extends StatefulWidget {
  final DateTime date;
  const ComposeScreen({super.key, required this.date});
  @override
  State<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends State<ComposeScreen> {
  final _text = TextEditingController();
  String _mood = 'navy';
  String? _photo;
  LineEntry? _original;
  bool _initialized = false;
  bool _saving = false;
  bool _picking = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _original = AppScope.of(context).store.entryOn(widget.date);
    _text.text = _original?.text ?? '';
    _mood = _original?.moodId ?? 'navy';
    _photo = _original?.photoPath;
    _initialized = true;
  }

  bool get _dirty =>
      _text.text != (_original?.text ?? '') ||
      _mood != (_original?.moodId ?? 'navy') ||
      _photo != _original?.photoPath;

  Future<void> _leave() async {
    if (!_dirty) {
      Navigator.pop(context);
      return;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave this line?'),
        content: const Text('Your changes have not been saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep writing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.pop(context);
  }

  Future<void> _save() async {
    if (_saving || _picking) return;
    final scope = AppScope.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final earned = await scope.store.saveEntry(
        LineEntry(
          dateKey: LineEntry.keyOf(widget.date),
          text: _text.text,
          moodId: _mood,
          photoPath: _photo,
          updatedAt: scope.store.now.millisecondsSinceEpoch,
          extra: _original?.extra ?? {},
        ),
      );
      if (scope.store.remindersOn) {
        try {
          await scope.reminders.setEnabled(
            true,
            writtenToday: scope.store.today != null,
          );
        } catch (_) {
          /* The saved sentence does not depend on notifications. */
        }
      }
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, earned > 0 ? 'Line saved. +$earned stars' : 'Line saved.');
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error is FormatException
              ? error.message.toString()
              : 'Could not save your line. Please try again.';
        });
      }
    }
  }

  Future<void> _pickPhoto() async {
    setState(() => _picking = true);
    try {
      final photo = await PhotoService.pick();
      if (photo != null && mounted) setState(() => _photo = photo);
    } catch (_) {
      if (mounted) {
        toast(context, 'Could not open your photos. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).store;
    final dateLabel = DateFormat('d MMMM yyyy', 'en').format(widget.date);
    final allowedMoods = moods.entries.take(
      store.feature('feat_mood_plus') ? 8 : 4,
    );
    return PopScope(
      canPop: !_dirty || _saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: InkPage(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Back',
            onPressed: _leave,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          title: Text('OneLine', style: serif(24)),
          actions: [
            TextButton(
              key: const Key('save-line'),
              onPressed: _saving || _picking ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(
                      'Save',
                      style: TextStyle(
                        color: navy,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
            const SizedBox(width: 14),
          ],
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 32, 22, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const Key('line-text'),
                controller: _text,
                style: serif(26),
                maxLines: null,
                minLines: 4,
                maxLength: null,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {
                  _error = null;
                }),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: 'What stayed with you today?',
                  hintStyle: serif(26, color: muted),
                  contentPadding: EdgeInsets.zero,
                  semanticCounterText: 'Characters used',
                  label: Text(
                    dateLabel,
                    style: const TextStyle(fontFamily: 'Outfit', fontSize: 12),
                  ),
                  floatingLabelBehavior: FloatingLabelBehavior.never,
                ),
              ),
              const SizedBox(height: 33),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '${_text.text.characters.length} / ${store.maxChars}',
                  style: TextStyle(
                    color: _text.text.characters.length > store.maxChars
                        ? Colors.red
                        : navy,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              InkStroke(color: moodColor(_mood)),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              const SizedBox(height: 30),
              if (_photo != null)
                Stack(
                  children: [
                    PhotoView(path: _photo!, aspectRatio: 1.45),
                    Positioned(
                      right: 10,
                      top: 10,
                      child: IconButton.filled(
                        tooltip: 'Remove photo',
                        style: IconButton.styleFrom(backgroundColor: navy),
                        onPressed: () => setState(() => _photo = null),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              Center(
                child: TextButton.icon(
                  onPressed: _picking ? null : _pickPhoto,
                  icon: const Icon(Icons.attach_file_rounded, color: navy),
                  label: Text(
                    _picking ? 'Opening photos…' : 'One photo',
                    style: const TextStyle(color: navy, fontSize: 17),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Pick a mood',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 16,
                runSpacing: 12,
                children: [
                  for (final mood in allowedMoods)
                    Semantics(
                      button: true,
                      selected: _mood == mood.key,
                      label: '${mood.key} mood',
                      child: InkWell(
                        onTap: () => setState(() => _mood = mood.key),
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _mood == mood.key
                                  ? mood.value
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          padding: const EdgeInsets.all(5),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: mood.value,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'One sentence. That is enough.',
                style: serif(17, color: muted),
              ),
              if (_original != null)
                Padding(
                  padding: const EdgeInsets.only(top: 22),
                  child: TextButton.icon(
                    onPressed: () async {
                      final delete = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Delete this line?'),
                          content: const Text(
                            'This sentence and its photo link will be removed.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Keep'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      );
                      if (delete == true) {
                        try {
                          await store.deleteEntry(_original!.dateKey);
                          if (context.mounted) Navigator.pop(context);
                        } catch (_) {
                          if (context.mounted) {
                            toast(
                              context,
                              'Could not delete. Please try again.',
                            );
                          }
                        }
                      }
                    },
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Delete line'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
