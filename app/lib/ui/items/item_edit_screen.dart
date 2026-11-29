import 'package:file_selector/file_selector.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/models.dart';
import '../../data/templates.dart';
import '../../services/reminders.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ios_primitives.dart';
import 'attachment_view.dart';

/// Largest attachment Twofold accepts, to keep syncing and backups quick.
const maxAttachmentBytes = 15 * 1024 * 1024;

class ItemEditScreen extends StatefulWidget {
  const ItemEditScreen({super.key, required this.item, required this.isNew});

  final VaultItem item;
  final bool isNew;

  @override
  State<ItemEditScreen> createState() => _ItemEditScreenState();
}

class _CustomDraft {
  _CustomDraft(String label, String value, this.secret)
    : label = TextEditingController(text: label),
      value = TextEditingController(text: value);

  final TextEditingController label;
  final TextEditingController value;
  bool secret;

  void dispose() {
    label.dispose();
    value.dispose();
  }
}

class _ItemEditScreenState extends State<ItemEditScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _whatToDo;
  late final TextEditingController _notes;
  late final Map<String, TextEditingController> _fields;
  late final List<_CustomDraft> _custom;
  late final Set<String> _reminderFields;
  late List<Attachment> _attachments;
  final _hidden = <String>{};
  bool _dirty = false;

  ItemTemplate get _template => widget.item.template;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _title = TextEditingController(text: item.title);
    _whatToDo = TextEditingController(text: item.whatToDo);
    _notes = TextEditingController(text: item.notes);
    _fields = {
      for (final f in _template.fields)
        f.key: TextEditingController(text: item.fields[f.key] ?? ''),
    };
    _custom = [
      for (final c in item.custom) _CustomDraft(c.label, c.value, c.secret),
    ];
    _reminderFields = {for (final r in item.reminders) r.field};
    if (widget.isNew) {
      _reminderFields.addAll(_template.dateFields.map((f) => f.key));
    }
    _attachments = List.of(item.attachments);
    _hidden.addAll(
      _template.fields
          .where((f) => f.kind == FieldKind.secret)
          .map((f) => f.key),
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _whatToDo.dispose();
    _notes.dispose();
    for (final c in _fields.values) {
      c.dispose();
    }
    for (final c in _custom) {
      c.dispose();
    }
    super.dispose();
  }

  void _changed() {
    if (!_dirty) setState(() => _dirty = true);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    HapticFeedback.mediumImpact();
    final app = AppScope.read(context);
    final navigator = Navigator.of(context);
    final fields = {
      for (final e in _fields.entries)
        if (e.value.text.trim().isNotEmpty) e.key: e.value.text.trim(),
    };
    final item = widget.item.copyWith(
      title: _title.text.trim(),
      fields: fields,
      custom: [
        for (final c in _custom)
          if (c.label.text.trim().isNotEmpty || c.value.text.trim().isNotEmpty)
            CustomField(
              label: c.label.text.trim(),
              value: c.value.text.trim(),
              secret: c.secret,
            ),
      ],
      whatToDo: _whatToDo.text.trim(),
      notes: _notes.text.trim(),
      reminders: [
        for (final key in _reminderFields)
          if (fields.containsKey(key)) Reminder(field: key),
      ],
      attachments: _attachments,
    );
    try {
      await app.saveItem(item);
      if (widget.isNew && fields.keys.any(_reminderFields.contains)) {
        await app.reminders.requestPermission();
      }
      navigator.pop();
    } on Object catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<bool> _confirmDiscard() async =>
      !_dirty ||
      await confirm(
        context,
        title: 'Discard changes?',
        message: 'What you typed here hasn\'t been saved.',
        action: 'Discard',
        destructive: true,
      );

  Future<void> _addAttachment(String source) async {
    HapticFeedback.lightImpact();
    final app = AppScope.read(context);
    try {
      Uint8ListAndName? picked;
      if (source == 'file') {
        final file = await app.whileAway(() => openFile());
        if (file != null) {
          picked = (
            bytes: await file.readAsBytes(),
            name: file.name,
            mime: file.mimeType ?? _guessMime(file.name),
          );
        }
      } else {
        final image = await app.whileAway(
          () => ImagePicker().pickImage(
            source: source == 'camera'
                ? ImageSource.camera
                : ImageSource.gallery,
            imageQuality: 85,
            maxWidth: 2400,
          ),
        );
        if (image != null) {
          picked = (
            bytes: await image.readAsBytes(),
            name: image.name,
            mime: image.mimeType ?? 'image/jpeg',
          );
        }
      }
      if (picked == null) return;
      if (picked.bytes.length > maxAttachmentBytes) {
        if (mounted) {
          showMessage(
            context,
            'That file is over 15 MB. Try a smaller scan or photo.',
          );
        }
        return;
      }
      final attachment = await app.addAttachment(
        picked.bytes,
        picked.name,
        picked.mime,
      );
      setState(() {
        _attachments = [..._attachments, attachment];
        _dirty = true;
      });
    } on Object catch (e) {
      if (mounted) showError(context, e);
    }
  }

  static String _guessMime(String name) {
    final ext = name.split('.').last.toLowerCase();
    return switch (ext) {
      'pdf' => 'application/pdf',
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'heic' => 'image/heic',
      'webp' => 'image/webp',
      _ => 'application/octet-stream',
    };
  }

  Future<void> _pickDate(String key) async {
    HapticFeedback.selectionClick();
    FocusManager.instance.primaryFocus?.unfocus();
    final current = parseFieldDate(_fields[key]!.text) ?? DateTime.now();
    DateTime? picked;
    if (isApple(context)) {
      var chosen = current;
      final done = await showCupertinoModalPopup<bool>(
        context: context,
        builder: (context) => Container(
          color: context.tf.surfaceElevated,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    TfNavTextButton(
                      label: 'Cancel',
                      onPressed: () => Navigator.pop(context, false),
                    ),
                    const Spacer(),
                    TfNavTextButton(
                      label: 'Done',
                      bold: true,
                      onPressed: () => Navigator.pop(context, true),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
                SizedBox(
                  height: 216,
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: current,
                    minimumYear: 1900,
                    maximumYear: 2200,
                    onDateTimeChanged: (d) => chosen = d,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      if (done == true) picked = chosen;
    } else {
      picked = await showDatePicker(
        context: context,
        initialDate: current,
        firstDate: DateTime(1900),
        lastDate: DateTime(2200),
      );
    }
    if (picked == null) return;
    _fields[key]!.text = formatFieldDate(picked);
    _changed();
    setState(() {});
  }

  /// One template field as a form row (or rows, for dates with reminders).
  List<Widget> _fieldRows(FieldSpec f, {required bool last}) {
    final tf = context.tf;
    final controller = _fields[f.key]!;
    final action = last ? TextInputAction.done : TextInputAction.next;
    switch (f.kind) {
      case FieldKind.date:
        final date = parseFieldDate(controller.text);
        return [
          InkWell(
            onTap: () => _pickDate(f.key),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: f.label,
                floatingLabelBehavior: FloatingLabelBehavior.always,
                suffixIcon: date == null
                    ? Icon(CupertinoIcons.calendar, size: 20, color: tf.accent)
                    : IconButton(
                        tooltip: 'Clear ${f.label.toLowerCase()}',
                        icon: Icon(
                          CupertinoIcons.xmark_circle_fill,
                          size: 19,
                          color: tf.inkTertiary,
                        ),
                        onPressed: () => setState(() {
                          controller.clear();
                          _dirty = true;
                        }),
                      ),
              ),
              child: Text(
                date == null ? 'Not set' : formatDate(date),
                style: context.type.body.copyWith(
                  color: date == null ? tf.inkTertiary : tf.accent,
                ),
              ),
            ),
          ),
          if (date != null)
            TfRow(
              leading: TfIconTile(
                icon: CupertinoIcons.bell_fill,
                color: TfTint.red(context),
                size: 26,
              ),
              title: 'Remind us',
              subtitle: '30, 7 and 1 days before',
              accessory: TfAccessory.none,
              trailing: Switch.adaptive(
                value: _reminderFields.contains(f.key),
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    v
                        ? _reminderFields.add(f.key)
                        : _reminderFields.remove(f.key);
                    _dirty = true;
                  });
                },
              ),
            ),
        ];
      case FieldKind.secret:
        final hidden = _hidden.contains(f.key);
        final canGenerate = f.key != 'pin';
        return [
          TextFormField(
            controller: controller,
            obscureText: hidden,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: action,
            style: hidden ? null : monoStyle(context, letterSpacing: 0.4),
            onChanged: (_) => _changed(),
            decoration: InputDecoration(
              labelText: f.label,
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (canGenerate)
                    IconButton(
                      tooltip: 'Generate strong password',
                      icon: Icon(
                        CupertinoIcons.wand_stars,
                        size: 20,
                        color: tf.accent,
                      ),
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        controller.text = AppScope.read(context)
                            .crypto
                            .passwords
                            .generate();
                        setState(() {
                          _hidden.remove(f.key);
                          _dirty = true;
                        });
                      },
                    ),
                  IconButton(
                    tooltip: hidden ? 'Show' : 'Hide',
                    icon: Icon(
                      hidden ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
                      size: 20,
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(
                        () =>
                            hidden ? _hidden.remove(f.key) : _hidden.add(f.key),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ];
      case FieldKind.multiline:
        return [
          TextFormField(
            controller: controller,
            minLines: 1,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => _changed(),
            decoration: InputDecoration(labelText: f.label),
          ),
        ];
      case FieldKind.number ||
          FieldKind.phone ||
          FieldKind.url ||
          FieldKind.text:
        return [
          TextFormField(
            controller: controller,
            onChanged: (_) => _changed(),
            textInputAction: action,
            autocorrect: f.kind == FieldKind.text,
            keyboardType: switch (f.kind) {
              FieldKind.number => const TextInputType.numberWithOptions(
                decimal: true,
              ),
              FieldKind.phone => TextInputType.phone,
              FieldKind.url => TextInputType.url,
              _ => TextInputType.text,
            },
            autofillHints: switch (f.kind) {
              FieldKind.phone => const [AutofillHints.telephoneNumber],
              FieldKind.url => const [AutofillHints.url],
              _ => null,
            },
            inputFormatters: f.kind == FieldKind.number
                ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))]
                : null,
            textCapitalization: f.kind == FieldKind.text
                ? TextCapitalization.sentences
                : TextCapitalization.none,
            decoration: InputDecoration(labelText: f.label),
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final readFirst = widget.item.type == 'read_first';
    final fields = _template.fields;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _confirmDiscard()) navigator.pop();
      },
      child: Form(
        key: _form,
        child: TfPage(
          title: widget.isNew ? 'New ${_template.label.toLowerCase()}' : 'Edit',
          largeTitle: false,
          leading: TfNavTextButton(
            label: 'Cancel',
            onPressed: () => Navigator.maybePop(context),
          ),
          actions: [
            TfNavTextButton(label: 'Save', bold: true, onPressed: _save),
          ],
          slivers: [
            SliverResponsive(
              maxWidth: 640,
              sliver: SliverList.list(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                    child: Row(
                      children: [
                        TemplateBadge(template: _template, size: 44),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _template.label,
                            style: context.type.title3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TfSection(
                    topGap: 16,
                    children: [
                      TextFormField(
                        controller: _title,
                        autofocus: widget.isNew,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        style: context.type.headline,
                        onChanged: (_) => _changed(),
                        decoration: InputDecoration(
                          labelText: 'Title',
                          hintText: _template.titleHint.isEmpty
                              ? null
                              : _template.titleHint,
                        ),
                        validator: (v) => (v ?? '').trim().isEmpty && !readFirst
                            ? 'Give it a title'
                            : null,
                      ),
                      if (readFirst)
                        TextFormField(
                          controller: _notes,
                          minLines: 8,
                          maxLines: 30,
                          textCapitalization: TextCapitalization.sentences,
                          onChanged: (_) => _changed(),
                          decoration: const InputDecoration(
                            labelText: 'Your note to the family',
                            alignLabelWithHint: true,
                            hintText:
                                'What should they do first? Who should they '
                                'call? Where are the important papers?',
                          ),
                        ),
                    ],
                  ),
                  if (fields.isNotEmpty)
                    TfSection(
                      header: 'Details',
                      dividerInset: 16,
                      children: [
                        for (final (i, f) in fields.indexed)
                          ..._fieldRows(f, last: i == fields.length - 1),
                      ],
                    ),
                  TfSection(
                    header: 'Your own fields',
                    dividerInset: 16,
                    children: [
                      for (final (i, c) in _custom.indexed)
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: c.label,
                                onChanged: (_) => _changed(),
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: const InputDecoration(
                                  labelText: 'Label',
                                ),
                              ),
                            ),
                            Container(
                              width: 0.5,
                              height: 36,
                              color: tf.hairline,
                            ),
                            Expanded(
                              flex: 3,
                              child: TextField(
                                controller: c.value,
                                obscureText: c.secret,
                                onChanged: (_) => _changed(),
                                decoration: const InputDecoration(
                                  labelText: 'Value',
                                ),
                              ),
                            ),
                            TfMenuButton(
                              label: 'Field options',
                              actions: [
                                TfMenuAction(
                                  label: c.secret ? 'Show value' : 'Hide value',
                                  icon: c.secret
                                      ? CupertinoIcons.eye
                                      : CupertinoIcons.eye_slash,
                                  onPressed: () => setState(() {
                                    c.secret = !c.secret;
                                    _dirty = true;
                                  }),
                                ),
                                TfMenuAction(
                                  label: 'Remove field',
                                  icon: CupertinoIcons.trash,
                                  destructive: true,
                                  onPressed: () => setState(() {
                                    _custom.removeAt(i).dispose();
                                    _dirty = true;
                                  }),
                                ),
                              ],
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Icon(
                                  CupertinoIcons.ellipsis_circle,
                                  size: 22,
                                  color: tf.accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                      TfRow(
                        leading: Icon(
                          CupertinoIcons.plus_circle_fill,
                          size: 24,
                          color: TfTint.green(context),
                        ),
                        title: 'Add a field',
                        accessory: TfAccessory.none,
                        onTap: () => setState(() {
                          _custom.add(_CustomDraft('', '', false));
                          _dirty = true;
                        }),
                      ),
                    ],
                  ),
                  if (!readFirst) ...[
                    TfSection(
                      header: 'What to do',
                      footer:
                          'What your family should do with this in an '
                          'emergency: who to call, which helpline, where '
                          'the original papers are.',
                      children: [
                        TextFormField(
                          controller: _whatToDo,
                          minLines: 2,
                          maxLines: 8,
                          textCapitalization: TextCapitalization.sentences,
                          onChanged: (_) => _changed(),
                          decoration: const InputDecoration(
                            hintText: 'Call the helpline before admission…',
                          ),
                        ),
                      ],
                    ),
                    TfSection(
                      header: 'Notes',
                      children: [
                        TextFormField(
                          controller: _notes,
                          minLines: 2,
                          maxLines: 12,
                          textCapitalization: TextCapitalization.sentences,
                          onChanged: (_) => _changed(),
                          decoration: const InputDecoration(
                            hintText: 'Anything else worth knowing',
                          ),
                        ),
                      ],
                    ),
                  ],
                  TfSection(
                    header: 'Documents',
                    footer:
                        'Scans and photos are encrypted on this phone and '
                        'shared only with your family. Up to 15 MB each.',
                    children: [
                      for (final a in _attachments)
                        AttachmentTile(
                          attachment: a,
                          onRemove: () {
                            HapticFeedback.lightImpact();
                            setState(() {
                              _attachments = _attachments
                                  .where((x) => x.id != a.id)
                                  .toList();
                              _dirty = true;
                            });
                          },
                        ),
                      TfRow(
                        leading: TfIconTile(
                          icon: CupertinoIcons.doc_text_viewfinder,
                          color: TfTint.blue(context),
                        ),
                        title: 'Scan a document',
                        tinted: true,
                        accessory: TfAccessory.none,
                        onTap: () => _addAttachment('camera'),
                      ),
                      TfRow(
                        leading: TfIconTile(
                          icon: CupertinoIcons.photo_fill,
                          color: TfTint.orange(context),
                        ),
                        title: 'Choose a photo',
                        tinted: true,
                        accessory: TfAccessory.none,
                        onTap: () => _addAttachment('gallery'),
                      ),
                      TfRow(
                        leading: TfIconTile(
                          icon: CupertinoIcons.folder_fill,
                          color: TfTint.teal(context),
                        ),
                        title: 'Choose a file',
                        tinted: true,
                        accessory: TfAccessory.none,
                        onTap: () => _addAttachment('file'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

typedef Uint8ListAndName = ({Uint8List bytes, String name, String mime});
