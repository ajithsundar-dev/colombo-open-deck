// Layer:   View
// Purpose: Create or edit a review / trip note.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/colombo_time.dart';
import '../../models/review.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/reviews_viewmodel.dart';
import '../../widgets/rating_stars.dart';
import '../../widgets/state_views.dart';

/// Create or edit a review / trip note. Expects a [ReviewsViewModel] above it.
class ReviewFormScreen extends StatefulWidget {
  const ReviewFormScreen({super.key, required this.stopId, required this.stopName, this.existing});

  final String stopId;
  final String stopName;
  final Review? existing;

  @override
  State<ReviewFormScreen> createState() => _ReviewFormScreenState();
}

class _ReviewFormScreenState extends State<ReviewFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _note = TextEditingController(text: widget.existing?.note);
  late int _rating = widget.existing?.rating ?? 0;
  late bool _private = widget.existing?.isPrivate ?? false;
  late String? _visitedOn = widget.existing?.visitedOn;
  bool _saving = false;
  bool _ratingMissing = false;
  Map<String, String> _serverErrors = {};

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = ColomboTime.today();
    final picked = await showDatePicker(
      context: context,
      initialDate: _visitedOn == null ? today : ColomboTime.parseDate(_visitedOn!),
      firstDate: DateTime(today.year - 5),
      lastDate: today,
      helpText: 'When did you visit?',
    );
    if (picked != null) setState(() => _visitedOn = ColomboTime.dateKey(picked));
  }

  Future<void> _save() async {
    setState(() => _ratingMissing = _rating == 0);
    if (!_formKey.currentState!.validate() || _rating == 0) return;

    final user = context.read<AuthViewModel>().user!;
    final review = Review(
      id: widget.existing?.id ?? '',
      stopId: widget.stopId,
      userId: user.uid,
      userName: user.displayName,
      rating: _rating,
      title: _title.text.trim(),
      note: _note.text.trim(),
      visitedOn: _visitedOn,
      isPrivate: _private,
      createdAt: widget.existing?.createdAt,
    );

    setState(() => _saving = true);
    final result = await context.read<ReviewsViewModel>().save(review, user, isNew: widget.existing == null);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _serverErrors = result.fieldErrors;
    });

    if (result.ok) {
      showSnack(context, result.queued ? 'Saved offline. It will sync when you are back online.' : 'Note saved');
      Navigator.of(context).pop();
    } else {
      _formKey.currentState!.validate();
      showSnack(context, result.error ?? 'Could not save', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'New note' : 'Edit note')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(widget.stopName, style: theme.textTheme.titleMedium),
            const SizedBox(height: 16),
            Text('Your rating', style: theme.textTheme.labelLarge),
            RatingStars(
              rating: _rating.toDouble(),
              size: 32,
              onChanged: (v) => setState(() {
                _rating = v;
                _ratingMissing = false;
              }),
            ),
            if (_ratingMissing)
              Text('Tap a star to rate', style: TextStyle(color: theme.colorScheme.error, fontSize: 12)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Title', hintText: 'e.g. Best sunset spot'),
              validator: (v) {
                if (v == null || v.trim().length < 2) return 'Give your note a short title';
                return _serverErrors['title'];
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _note,
              maxLength: 2000,
              maxLines: 6,
              minLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'Tips, what you liked, what to bring…',
                alignLabelWithHint: true,
              ),
              validator: (_) => _serverErrors['note'],
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined),
              title: const Text('Visited on'),
              subtitle: Text(_visitedOn == null ? 'Not set' : ColomboTime.prettyDate(_visitedOn!)),
              trailing: _visitedOn == null
                  ? null
                  : IconButton(
                      tooltip: 'Clear date',
                      onPressed: () => setState(() => _visitedOn = null),
                      icon: const Icon(Icons.clear),
                    ),
              onTap: _pickDate,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.lock_outline),
              title: const Text('Private trip note'),
              subtitle: const Text('Only you can see it; not counted in the rating'),
              value: _private,
              onChanged: (v) => setState(() => _private = v),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.check),
              label: Text(widget.existing == null ? 'Save note' : 'Save changes'),
            ),
          ],
        ),
      ),
    );
  }
}
