import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/services/photo_picker.dart';
import '../../../../domain/models/book.dart';
import '../../../core/forms/form_view_model.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/action_row.dart';
import '../../../core/widgets/app_chip.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/book_cover.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/field_frame.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/load_error.dart';
import '../../../core/widgets/primary_button.dart';
import '../view_models/book_detail_view_model.dart';
import '../view_models/book_form_view_model.dart';
import '../view_models/book_photo_view_model.dart';
import 'book_skeletons.dart';

/// M04 - Ajouter un livre.
class AddBookView extends StatelessWidget {
  const AddBookView({super.key});

  @override
  Widget build(BuildContext context) => const _BookForm(book: null);
}

/// M04 - Modifier un livre.
class EditBookView extends ConsumerWidget {
  const EditBookView({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Once loaded, the form stays, even if the book is loading again.
    return switch (ref.watch(bookDetailViewModelProvider(id))) {
      AsyncValue(:final value?) => _BookForm(book: value.book),
      AsyncValue(isLoading: true) => Scaffold(
        appBar: AppBar(),
        body: const BookDetailSkeleton(),
      ),
      AsyncValue(:final error) => Scaffold(
        appBar: AppBar(),
        body: Padding(
          padding: const EdgeInsets.all(AppSpacing.inset),
          child: LoadError(
            error: error!,
            onRetry: ref.read(bookDetailViewModelProvider(id).notifier).reload,
          ),
        ),
      ),
    };
  }
}

class _BookForm extends ConsumerStatefulWidget {
  const _BookForm({required this.book});

  /// Null for a new book.
  final Book? book;

  @override
  ConsumerState<_BookForm> createState() => _BookFormState();
}

class _BookFormState extends ConsumerState<_BookForm> {
  late final _book = widget.book;
  late final _title = TextEditingController(text: _book?.title);
  late final _author = TextEditingController(text: _book?.author);
  late final _description = TextEditingController(text: _book?.description);
  late BookCategory? _category = _book?.category;
  late BookCondition? _condition = _book?.condition;

  /// Fields that can have an error, from top to bottom.
  final _fields = {
    for (final name in const [
      'title',
      'author',
      'category',
      'condition',
      'description',
    ])
      name: GlobalKey(),
  };

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final isSaved = await ref
        .read(bookFormViewModelProvider.notifier)
        .save(
          BookDraft(
            title: _title.text,
            author: _author.text,
            category: _category,
            condition: _condition,
            description: _description.text,
          ),
          id: _book?.id,
        );
    if (isSaved) return _close();
    if (mounted) _showFirstError();
  }

  /// The form is longer than the screen: the error can be out of sight.
  void _showFirstError() {
    final errors = ref.read(bookFormViewModelProvider).fieldErrors;
    final name = _fields.keys.where(errors.containsKey).firstOrNull;
    final field = _fields[name]?.currentContext;
    if (field == null) return;
    Scrollable.ensureVisible(
      field,
      alignment: 0.1,
      duration: const Duration(milliseconds: 200),
    );
  }

  Future<void> _resendPhoto() async {
    final isSent = await ref
        .read(bookFormViewModelProvider.notifier)
        .resendPhoto();
    if (isSent) _close();
  }

  /// Back to the library, or to the detail of the book.
  void _close() {
    if (mounted) context.pop();
  }

  /// The server refused the photo: another one is chosen, then sent.
  Future<void> _replacePhoto() async {
    final refused = ref.read(bookPhotoViewModelProvider).bytes;
    await _choosePhoto();
    if (!mounted) return;
    final photo = ref.read(bookPhotoViewModelProvider).bytes;
    if (!identical(photo, refused)) await _resendPhoto();
  }

  Future<void> _choosePhoto() async {
    FocusScope.of(context).unfocus();
    final source = await showAppSheet<PhotoSource>(
      context,
      title: 'Photo de couverture',
      children: (context) => [
        ActionRow(
          icon: Icons.photo_camera_outlined,
          label: 'Prendre une photo',
          onTap: () => Navigator.pop(context, PhotoSource.camera),
        ),
        ActionRow(
          icon: Icons.photo_library_outlined,
          label: 'Choisir dans la galerie',
          onTap: () => Navigator.pop(context, PhotoSource.gallery),
        ),
      ],
    );
    if (source == null || !mounted) return;
    await ref.read(bookPhotoViewModelProvider.notifier).pick(source);
  }

  @override
  Widget build(BuildContext context) {
    final form = ref.watch(bookFormViewModelProvider);
    final viewModel = ref.read(bookFormViewModelProvider.notifier);
    final photo = ref.watch(bookPhotoViewModelProvider);
    final book = _book;
    if (viewModel.bookWithoutPhoto case final savedBook?) {
      return _PhotoNotSent(
        book: savedBook,
        isNew: book == null,
        photo: photo,
        form: form,
        onResend: _resendPhoto,
        onReplace: _replacePhoto,
        onSkip: _close,
      );
    }

    final hasCover = photo.bytes != null || book?.coverUrl != null;
    final errors = form.fieldErrors;
    return FormPage(
      message: form.message,
      actions: [
        PrimaryButton(
          label: book == null ? 'Publier le livre' : 'Enregistrer',
          sendingLabel: book == null ? 'Publication' : 'Enregistrement',
          isSending: form.isSending,
          onPressed: _submit,
        ),
      ],
      children: [
        Text(
          book == null ? 'Ajouter un livre' : 'Modifier le livre',
          style: AppTextStyles.headline,
        ),
        const SizedBox(height: AppSpacing.section),
        _PhotoField(
          cover: hasCover
              ? BookCover(
                  title: _title.text,
                  photo: photo.bytes,
                  coverUrl: book?.coverUrl,
                  size: CoverSize.medium,
                )
              : null,
          onChoose: form.isSending ? null : _choosePhoto,
        ),
        if (photo.error case final error?) ...[
          const SizedBox(height: AppSpacing.inset),
          ErrorLine(error),
        ],
        const SizedBox(height: AppSpacing.inset),
        AppTextField(
          key: _fields['title'],
          label: 'Titre',
          controller: _title,
          error: errors['title'],
          onChanged: (_) => viewModel.clearError('title'),
          textCapitalization: TextCapitalization.sentences,
          readOnly: form.isSending,
        ),
        const SizedBox(height: AppSpacing.inset),
        AppTextField(
          key: _fields['author'],
          label: 'Auteur',
          controller: _author,
          error: errors['author'],
          onChanged: (_) => viewModel.clearError('author'),
          textCapitalization: TextCapitalization.words,
          readOnly: form.isSending,
        ),
        const SizedBox(height: AppSpacing.inset),
        AppSelectField(
          key: _fields['category'],
          label: 'Catégorie',
          hint: 'Choisir une catégorie',
          value: _category,
          options: BookCategory.values,
          labelOf: (category) => category.label,
          onChanged: (category) {
            setState(() => _category = category);
            viewModel.clearError('category');
          },
          error: errors['category'],
          readOnly: form.isSending,
        ),
        const SizedBox(height: AppSpacing.inset),
        _ConditionField(
          key: _fields['condition'],
          value: _condition,
          onChanged: form.isSending
              ? null
              : (condition) {
                  setState(() => _condition = condition);
                  viewModel.clearError('condition');
                },
          error: errors['condition'],
        ),
        const SizedBox(height: AppSpacing.inset),
        AppTextField(
          key: _fields['description'],
          label: 'Description',
          controller: _description,
          hint: "Le sujet, l'édition, les défauts du livre",
          error: errors['description'],
          onChanged: (_) => viewModel.clearError('description'),
          textCapitalization: TextCapitalization.sentences,
          lines: 4,
          readOnly: form.isSending,
        ),
      ],
    );
  }
}

class _PhotoField extends StatelessWidget {
  const _PhotoField({required this.cover, required this.onChoose});

  /// Null while there is no photo.
  final Widget? cover;
  final VoidCallback? onChoose;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppSpacing.inset,
      children: [
        SizedBox(
          width: 96,
          child:
              cover ??
              AspectRatio(
                aspectRatio: 2 / 3,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.bgSurface,
                    borderRadius: BorderRadius.circular(AppRadius.cover),
                  ),
                  child: const Icon(
                    Icons.add_a_photo_outlined,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Photo de couverture', style: AppTextStyles.label),
              const SizedBox(height: AppSpacing.tight),
              Text(
                'Facultative. JPEG ou PNG, 5 Mo maximum.',
                style: AppTextStyles.supporting.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.list),
              OutlinedButton(
                onPressed: onChoose,
                child: Text(
                  cover == null ? 'Ajouter une photo' : 'Changer la photo',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The four conditions, two per line: nothing moves when one is selected.
class _ConditionField extends StatelessWidget {
  const _ConditionField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.error,
  });

  final BookCondition? value;
  final ValueChanged<BookCondition>? onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    Widget chip(BookCondition condition) => Expanded(
      child: AppChip(
        label: condition.label,
        isSelected: condition == value,
        onTap: onChanged == null ? null : () => onChanged(condition),
      ),
    );
    const all = BookCondition.values;
    return FieldFrame(
      label: 'État du livre',
      error: error,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: 'État du livre',
        child: Column(
          spacing: AppSpacing.icon,
          children: [
            for (var i = 0; i < all.length; i += 2)
              Row(
                spacing: AppSpacing.icon,
                children: [chip(all[i]), chip(all[i + 1])],
              ),
          ],
        ),
      ),
    );
  }
}

/// The book is saved, only its photo is missing.
class _PhotoNotSent extends StatelessWidget {
  const _PhotoNotSent({
    required this.book,
    required this.isNew,
    required this.photo,
    required this.form,
    required this.onResend,
    required this.onReplace,
    required this.onSkip,
  });

  final Book book;
  final bool isNew;
  final BookPhoto photo;
  final FormStatus form;
  final VoidCallback onResend;
  final VoidCallback onReplace;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    // Sending the same photo again would be refused again.
    final isRefused = form.errorCode == BookFormViewModel.invalidCover;
    return FormPage(
      message: photo.error ?? form.message,
      actions: [
        PrimaryButton(
          label: isRefused ? 'Changer la photo' : 'Renvoyer la photo',
          sendingLabel: 'Envoi de la photo',
          isSending: form.isSending,
          onPressed: isRefused ? onReplace : onResend,
        ),
        OutlinedButton(
          onPressed: form.isSending ? null : onSkip,
          child: Text(
            book.coverUrl == null
                ? 'Continuer sans photo'
                : 'Garder la photo actuelle',
          ),
        ),
      ],
      children: [
        Text(
          isNew
              ? 'Votre livre est publié'
              : 'Vos modifications sont enregistrées',
          style: AppTextStyles.headline,
        ),
        const SizedBox(height: AppSpacing.section),
        Text(
          isNew
              ? 'Les autres membres peuvent déjà le trouver, mais la photo '
                    "n'a pas été envoyée."
              : "La photo n'a pas été envoyée.",
          style: AppTextStyles.body,
        ),
        const SizedBox(height: AppSpacing.section),
        Center(
          child: SizedBox(
            width: 160,
            child: BookCover(
              title: book.title,
              author: book.author,
              photo: photo.bytes,
            ),
          ),
        ),
      ],
    );
  }
}
