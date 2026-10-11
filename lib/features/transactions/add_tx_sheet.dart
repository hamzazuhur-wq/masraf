/// ورقة إضافة/تعديل عملية مع إدخال المبلغ والحفظ عبر Supabase.
library;

import 'package:flutter/material.dart';
import '../../core/l10n/app_l10n.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

import '../../core/theme/tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/amount_keypad.dart';
import '../../core/widgets/glass_card.dart';
import '../../data/models/models.dart';
import '../../data/remote/supabase_client.dart';
import '../../state/providers/settings_providers.dart';

class AddTransactionDraft {
  final TxType type;
  final double amount;
  final Currency currency;
  final String category;
  final String? categoryId;
  final String? note;
  final bool hasAttachment;
  final String? attachmentPath;

  const AddTransactionDraft({
    required this.type,
    required this.amount,
    required this.currency,
    required this.category,
    this.categoryId,
    this.note,
    this.hasAttachment = false,
    this.attachmentPath,
  });
}

class AddTransactionCategory {
  final String? id;
  final String label;
  final TxType type;
  final IconData icon;

  const AddTransactionCategory({
    required this.id,
    required this.label,
    required this.type,
    required this.icon,
  });
}

IconData iconForCategory(String name) {
  return switch (name) {
    'إيجار' => Icons.home_outlined,
    'فواتير' => Icons.lightbulb_outline,
    'بقالة' => Icons.shopping_cart_outlined,
    'مأكولات' => Icons.restaurant_outlined,
    'مواصلات' => Icons.directions_bus_outlined,
    'صحة' => Icons.medical_services_outlined,
    'متفرقات' => Icons.category_outlined,
    'راتب' => Icons.payments_outlined,
    'هدايا' => Icons.card_giftcard_outlined,
    _ => Icons.add_circle_outline,
  };
}

class AddTransactionSheet extends StatefulWidget {
  final String workspaceName;
  final String? workspaceId;
  final List<AddTransactionCategory> categories;
  final TxType initialType;
  final String? initialCategory;
  final String? initialAttachmentPath;
  final Future<void> Function(AddTransactionDraft draft)? onSubmit;
  // وضع التعديل
  final String? editingId;
  final double? editingAmount;
  final Currency? editingCurrency;
  final String? editingNote;
  final String? editingCategoryId;
  final Future<void> Function()? onDelete;

  const AddTransactionSheet({
    required this.workspaceName,
    this.workspaceId,
    required this.categories,
    this.initialType = TxType.expense,
    this.initialCategory,
    this.initialAttachmentPath,
    this.onSubmit,
    this.editingId,
    this.editingAmount,
    this.editingCurrency,
    this.editingNote,
    this.editingCategoryId,
    this.onDelete,
    super.key,
  });

  bool get isEditing => editingId != null;

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  late TxType _type;
  late Currency _currency;
  AddTransactionCategory? _category;
  String _amount = '';
  String? _attachmentPath;
  bool _hasAttachment = false;
  bool _isSubmitting = false;
  bool _isDeleting = false;
  bool _isAddingCategory = false;
  bool _showAllCategories = false;
  String? _error;
  String? _nudge; // One UI 8.5 Nudges — اقتراح من الحافظة
  late List<AddTransactionCategory> _localCategories;
  final _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _localCategories = List<AddTransactionCategory>.from(widget.categories);
    _type = widget.isEditing && widget.editingAmount != null
        ? widget.initialType
        : widget.initialType;
    // if editing, override type/currency from editing values if provided
    if (widget.isEditing) {
      // type is passed via initialType when editing
      _currency = widget.editingCurrency ?? Currency.tryCode;
      // amount as integer string (آلة حاسبة — أعداد صحيحة فقط)
      if (widget.editingAmount != null) {
        final v = widget.editingAmount!;
        _amount = v.toInt().toString();
      }
      _noteController.text = widget.editingNote ?? '';
      // category by id if available, else by label
      if (widget.editingCategoryId != null) {
        _category = widget.categories.cast<AddTransactionCategory?>().firstWhere(
              (c) => c?.id == widget.editingCategoryId,
              orElse: () => null,
            );
      }
      if (_category == null && widget.initialCategory != null) {
        _category = widget.categories.cast<AddTransactionCategory?>().firstWhere(
              (c) => c?.label == widget.initialCategory,
              orElse: () => null,
            );
      }
    } else {
      _currency = Currency.tryCode;
      _category = widget.categories.cast<AddTransactionCategory?>().firstWhere(
            (category) => category?.label == widget.initialCategory,
            orElse: () => null,
          );
    }
    _attachmentPath = widget.initialAttachmentPath;
    _hasAttachment = _attachmentPath != null;
    // إذا جاي من مشاركة: اختار فواتير تلقائياً إذا ما في تصنيف محدد
    if (_attachmentPath != null && _category == null && !widget.isEditing) {
      _category = widget.categories.cast<AddTransactionCategory?>().firstWhere(
            (c) => c?.label == context.tr('cat_invoices'),
            orElse: () => null,
          );
    }
    // One UI 8.5 Nudges — افحص الحافظة واقترح لصق بنقرة واحدة
    _checkClipboardNudge();
  }

  Future<void> _checkClipboardNudge() async {
    if (widget.isEditing) return; // لا تقترح فوق رقم قيد التعديل
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim();
      if (text == null || text.isEmpty) return;
      // نظّف: اسمح 0-9 + × ÷ − + ومسافات وفواصل
      var cleaned = text.replaceAll(RegExp(r'[,\s]'), '').replaceAll('x', '×').replaceAll('X', '×');
      // احتفظ فقط بأرقام وعمليات
      if (!RegExp(r'^[0-9+\-×÷*/]+$').hasMatch(cleaned)) return;
      cleaned = cleaned.replaceAll('*', '×').replaceAll('/', '÷').replaceAll('-', '−');
      if (cleaned.length > 18) return;
      // جرّب تقييمه — لو صحيح اعرضه
      final val = evaluateCalcExpression(cleaned);
      if (val == null && !RegExp(r'^[0-9]+$').hasMatch(cleaned)) return;
      if (!mounted) return;
      setState(() => _nudge = cleaned);
    } catch (_) {}
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  List<AddTransactionCategory> get _categories =>
      _localCategories.where((category) => category.type == _type).toList();

  void _changeType(TxType type) {
    setState(() {
      _type = type;
      _showAllCategories = false;
      // keep category if editing and same type, otherwise clear
      if (widget.isEditing) {
        // try keep same category if compatible
        if (_category != null && _category!.type != type) {
          _category = null;
        }
      } else {
        _category = null;
      }
      _error = null;
    });
  }

  Future<void> _addCategory() async {
    if (widget.workspaceId == null) {
      setState(() => _error = context.tr('auto_084'));
      return;
    }
    final nameCtrl = TextEditingController();
    String selectedIcon = '📦';
    const icons = ['🛒','🏠','💡','🍔','🚌','🏥','🎁','💰','📦','🧾','☕','👕','🎮','⛽','📚','💊'];
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: AppTokens.bgOf(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            _type == TxType.expense ? context.tr('auto_085') : context.tr('auto_086'),
            style: AppTokens.h1,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  textDirection: TextDirection.rtl,
                  decoration: InputDecoration(
                    labelText: context.tr('auto_087'),
                    hintText: _type == TxType.expense ? context.tr('auto_088') : context.tr('auto_089'),
                    filled: true,
                    fillColor: AppTokens.glassFillOf(context),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTokens.hairlineOf(context))),
                  ),
                ),
                SizedBox(height: 14),
                Text(context.tr('auto_090'), style: AppTokens.caption.copyWith(fontWeight: FontWeight.w700)),
                SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: icons.map((ic) => InkWell(
                    onTap: () => setD(() => selectedIcon = ic),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: selectedIcon == ic ? AppTokens.inkOf(context) : AppTokens.glassFillOf(context),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: selectedIcon == ic ? AppTokens.inkOf(context) : AppTokens.hairlineOf(context)),
                      ),
                      child: Center(child: Text(ic, style: TextStyle(fontSize: 22))),
                    ),
                  )).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.tr('cancel'))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTokens.inkOf(context), foregroundColor: AppTokens.bgOf(context), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(ctx, {'name': name, 'icon': selectedIcon});
              },
              child: Text(context.tr('auto_091')),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    if (result == null) return;
    final name = result['name']!;
    final icon = result['icon']!;
    setState(() { _isAddingCategory = true; _error = null; });
    try {
      await insertWorkspaceCategory(workspaceId: widget.workspaceId!, name: name, icon: icon, type: _type, budget: 0);
      // جلب التصنيف الجديد من Supabase لمعرفة الـ id
      final row = await supabase.from('categories').select('id, name, icon, type').eq('workspace_id', widget.workspaceId!).eq('name', name).order('created_at', ascending: false).limit(1).maybeSingle();
      final catToAdd = row != null
          ? AddTransactionCategory(id: row['id'] as String, label: name, type: _type, icon: _iconFromEmoji(icon))
          : AddTransactionCategory(id: null, label: name, type: _type, icon: _iconFromEmoji(icon));
      if (!mounted) return;
      setState(() {
        _localCategories.add(catToAdd);
        _category = catToAdd;
        _isAddingCategory = false;
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('cat_added', {'name': name}))));
    } catch (e) {
      if (!mounted) return;
      setState(() { _isAddingCategory = false; _error = context.tr('err_add_cat_simple', {'error': e.toString()}); });
    }
  }

  IconData _iconFromEmoji(String emoji) {
    return switch (emoji) {
      '🛒' => Icons.shopping_cart_outlined,
      '🏠' => Icons.home_outlined,
      '💡' => Icons.lightbulb_outline,
      '🍔' => Icons.restaurant_outlined,
      '🚌' => Icons.directions_bus_outlined,
      '🏥' => Icons.medical_services_outlined,
      '🎁' => Icons.card_giftcard_outlined,
      '💰' => Icons.payments_outlined,
      '🧾' => Icons.receipt_long_outlined,
      '☕' => Icons.coffee_outlined,
      '👕' => Icons.checkroom_outlined,
      '🎮' => Icons.sports_esports_outlined,
      '⛽' => Icons.local_gas_station_outlined,
      '📚' => Icons.menu_book_outlined,
      '💊' => Icons.medication_outlined,
      _ => Icons.category_outlined,
    };
  }

  Future<void> _submit() async {
    final calc = _amount.trim().replaceAll('×', '*').replaceAll('÷', '/').replaceAll('−', '-');
    int? amountInt;
    // جرّب تقييم كتعبير حسابي أولاً
    if (calc.contains(RegExp(r'[+\-*/]'))) {
      // استخدم الدالة من amount_keypad
      amountInt = _evaluate(_amount);
    } else {
      amountInt = int.tryParse(_amount.replaceAll(RegExp(r'[^0-9-]'), ''));
    }
    if (amountInt == null || amountInt <= 0) {
      setState(() => _error = context.tr('auto_092'));
      return;
    }
    final amount = amountInt.toDouble();
    if (_category == null) {
      setState(() => _error = context.tr('auto_093'));
      return;
    }
    if (widget.onSubmit != null && _category!.id == null) {
      setState(() => _error = context.tr('auto_094'));
      return;
    }

    final draft = AddTransactionDraft(
      type: _type,
      amount: amount,
      currency: _currency,
      category: _category!.label,
      categoryId: _category!.id,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      hasAttachment: _hasAttachment || _attachmentPath != null,
      attachmentPath: _attachmentPath,
    );

    if (widget.onSubmit == null) {
      Navigator.of(context).pop(draft);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      await widget.onSubmit!(draft);
      if (mounted) {
        if (draft.attachmentPath != null) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('auto_095'))));
        }
        Navigator.of(context).pop(draft);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _error = context.tr('err_save_tx', {'error': error.toString()});
        });
      }
    }
  }

  Future<void> _delete() async {
    if (widget.onDelete == null) return;
    setState(() {
      _isDeleting = true;
      _error = null;
    });
    try {
      await widget.onDelete!();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isDeleting = false;
          _error = context.tr('err_delete_simple', {'error': e.toString()});
        });
      }
    }
  }

  Future<void> _pickAttachment() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppTokens.bgOf(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(height: 8),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: AppTokens.hairlineOf(context), borderRadius: BorderRadius.circular(2))),
          ListTile(leading: Icon(Icons.photo_camera_outlined), title: Text(context.tr('auto_096')), onTap: () => Navigator.pop(ctx, 'camera')),
          ListTile(leading: Icon(Icons.photo_library_outlined), title: Text(context.tr('auto_097')), onTap: () => Navigator.pop(ctx, 'gallery')),
          ListTile(leading: Icon(Icons.picture_as_pdf_outlined), title: Text(context.tr('auto_130')), onTap: () => Navigator.pop(ctx, 'file')),
          SizedBox(height: 8),
        ]),
      ),
    );
    if (choice == null) return;
    try {
      if (choice == 'file') {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: [
            'pdf',
            'jpg', 'jpeg', 'png', 'webp', 'heic',
            'xls', 'xlsx',
            'doc', 'docx',
            'csv', 'txt',
          ],
          withData: false,
        );
        if (result == null || result.files.isEmpty) return;
        final picked = result.files.single;
        if (picked.path == null) return;
        setState(() {
          _attachmentPath = picked.path;
          _hasAttachment = true;
          _error = null;
        });
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('auto_131', {'name': picked.name})), duration: const Duration(seconds: 2)));
        return;
      }
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (picked == null) return;
      setState(() {
        _attachmentPath = picked.path;
        _hasAttachment = true;
        _error = null;
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('picked_will_upload', {'name': picked.name})), duration: const Duration(seconds: 2)));
    } catch (e) {
      if (mounted) setState(() => _error = context.tr('err_pick_image', {'error': e.toString()}));
    }
  }

  int? _evaluate(String expr) => evaluateCalcExpression(expr);

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.isEditing;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AppSheet(
              title: isEditing ? context.tr('edit_tx_title', {'name': widget.workspaceName}) : context.tr('add_tx_title_ws', {'name': widget.workspaceName}),
              onClose: () => Navigator.of(context).pop(),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.78,
                ),
                child: SingleChildScrollView(
                                  padding: EdgeInsets.only(bottom: 24),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                _TypeToggle(type: _type, onChanged: _changeType),
                SizedBox(height: 14),
                _AmountDisplay(
                  amount: _amount,
                  currency: _currency,
                  onCurrencyChanged: (currency) =>
                      setState(() => _currency = currency),
                ),
                SizedBox(height: 4),
                if (_nudge != null) ...[
                  _NudgeChip(
                    text: _nudge!,
                    onTap: () => setState(() {
                      _amount = _nudge!;
                      _nudge = null;
                      _error = null;
                    }),
                    onDismiss: () => setState(() => _nudge = null),
                  ),
                  SizedBox(height: 6),
                ],
                AmountKeypad(
                  value: _amount,
                  onChanged: (value) => setState(() {
                    _amount = value;
                    _error = null;
                  }),
                ),
                SizedBox(height: 8),
                Text(
                  context.tr('category'),
                  style: AppTokens.body.copyWith(fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ...(() {
                      final base = _showAllCategories ? _categories : _categories.take(5).toList();
                      // لو التصنيف المختار مخفي بعد الـ 5، أظهره حتى ما يضيع الاختيار
                      if (!_showAllCategories && _category != null && !_categories.take(5).any((c) => c.id == _category!.id && c.label == _category!.label) && _categories.any((c) => c.id == _category!.id && c.label == _category!.label)) {
                        base.add(_category!);
                      }
                      return base;
                    }()).map(
                      (option) => _CategoryTile(
                        option: option,
                        selected: _category?.id == option.id && _category?.label == option.label,
                        onTap: () => setState(() {
                          _category = option;
                          _error = null;
                        }),
                      ),
                    ),
                    _AddCategoryTile(
                      isLoading: _isAddingCategory,
                      onTap: _isAddingCategory ? null : _addCategory,
                    ),
                    if (_categories.length > 5)
                      _MoreTile(
                        expanded: _showAllCategories,
                        remaining: _categories.length - 5,
                        onTap: () => setState(() => _showAllCategories = !_showAllCategories),
                      ),
                  ],
                ),
                SizedBox(height: 14),
                TextField(
                  controller: _noteController,
                  textDirection: TextDirection.rtl,
                  maxLines: 1,
                  style: AppTokens.body,
                  decoration: InputDecoration(
                    labelText: context.tr('auto_098'),
                    prefixIcon: Icon(Icons.notes_outlined),
                    filled: true,
                    fillColor: AppTokens.glassFillOf(context),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTokens.rField),
                      borderSide: BorderSide(color: AppTokens.hairlineOf(context)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTokens.rField),
                      borderSide: BorderSide(color: AppTokens.hairlineOf(context)),
                    ),
                  ),
                ),
                SizedBox(height: 10),
                if (_attachmentPath != null) ...[
                  GlassCard(
                    margin: EdgeInsets.zero,
                    padding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.image_outlined,
                          size: 20,
                          color: AppTokens.inkSoftOf(context),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _attachmentPath!.split('/').last.split('\\').last,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTokens.caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppTokens.inkOf(context),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: context.tr('remove'),
                          icon: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppTokens.inkSoftOf(context),
                          ),
                          onPressed: () => setState(() {
                            _attachmentPath = null;
                            _hasAttachment = false;
                          }),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 8),
                ],
                OutlinedButton.icon(
                  onPressed: _isSubmitting || _isDeleting ? null : _pickAttachment,
                  icon: Icon(
                    _attachmentPath != null
                        ? Icons.check_circle_outline
                        : Icons.attach_file_outlined,
                  ),
                  label: Text(
                    _attachmentPath != null
                        ? context.tr('auto_099')
                        : context.tr('auto_100'),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTokens.inkOf(context),
                    side: BorderSide(color: AppTokens.hairlineOf(context)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTokens.rField),
                    ),
                    padding: EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
                if (_error != null) ...[
                  SizedBox(height: 10),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: AppTokens.caption.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                SizedBox(height: 14),
                AppButton(
                  label: _isSubmitting
                      ? context.tr('auto_101')
                      : (isEditing ? context.tr('auto_102') : context.tr('auto_091')),
                  onPressed: _isSubmitting || _isDeleting ? null : _submit,
                ),
                if (isEditing && widget.onDelete != null) ...[
                  SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _isDeleting || _isSubmitting ? null : _delete,
                    icon: Icon(
                      _isDeleting ? Icons.hourglass_empty : Icons.delete_outline,
                      color: Colors.red.shade700,
                    ),
                    label: Text(
                      _isDeleting ? context.tr('auto_103') : context.tr('auto_104'),
                      style: TextStyle(color: Colors.red.shade700),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.red.shade200),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTokens.rField),
                      ),
                      padding: EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ],
                SizedBox(height: MediaQuery.of(context).viewPadding.bottom + 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeToggle extends StatelessWidget {
  final TxType type;
  final ValueChanged<TxType> onChanged;

  const _TypeToggle({required this.type, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ToggleItem(
            label: context.tr('filter_expense'),
            selected: type == TxType.expense,
            onTap: () => onChanged(TxType.expense),
          ),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _ToggleItem(
            label: context.tr('income_short'),
            selected: type == TxType.income,
            onTap: () => onChanged(TxType.income),
          ),
        ),
      ],
    );
  }
}

class _ToggleItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ToggleItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.rField),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppTokens.inkOf(context) : AppTokens.glassFillOf(context),
          borderRadius: BorderRadius.circular(AppTokens.rField),
          border: Border.all(
            color: selected ? AppTokens.inkOf(context) : AppTokens.hairlineOf(context),
          ),
          boxShadow: AppTokens.compactShadow,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTokens.body.copyWith(
            fontWeight: FontWeight.w800,
            color: selected ? AppTokens.bgOf(context) : AppTokens.inkOf(context),
          ),
        ),
      ),
    );
  }
}

class _AmountDisplay extends StatelessWidget {
  final String amount;
  final Currency currency;
  final ValueChanged<Currency> onCurrencyChanged;

  const _AmountDisplay({
    required this.amount,
    required this.currency,
    required this.onCurrencyChanged,
  });

  @override
  Widget build(BuildContext context) {
    final expr = amount.isEmpty ? '0' : amount;
    final preview = evaluateCalcExpression(amount);
    final isExpr = preview != null && preview.toString() != amount.replaceAll(RegExp(r'[×÷−+]'), '');
    final previewText = isExpr ? '= ${preview.toString()}' : null;

    return GlassCard(
      strong: true,
      raised: true,
      margin: EdgeInsets.zero,
      padding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Column(
        children: [
          Text(
            context.tr('auto_105'),
            style: AppTokens.caption.copyWith(color: AppTokens.inkSoftOf(context), fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 6),
          // أنيميشن سامسونج: ينزلق من اليمين مع تكبير ناعم
          CalcAnimatedDisplay(text: expr, style: AppTokens.display.copyWith(letterSpacing: 0.5)),
          // عنصر خفي للاختبارات — يحافظ على ValueKey القديم
          Text(expr, key: const ValueKey('entered-amount'), style: TextStyle(fontSize: 0, color: Colors.transparent)),
          if (previewText != null) ...[
            SizedBox(height: 4),
            CalcAnimatedDisplay(
              text: previewText,
              style: AppTokens.h1.copyWith(color: AppTokens.inkSoftOf(context)),
            ),
          ],
          SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _CurrencyItem(
                label: context.tr('currency_try'),
                selected: currency == Currency.tryCode,
                onTap: () => onCurrencyChanged(Currency.tryCode),
              ),
              SizedBox(width: 8),
              _CurrencyItem(
                label: context.tr('currency_usd_label'),
                selected: currency == Currency.usd,
                onTap: () => onCurrencyChanged(Currency.usd),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CurrencyItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CurrencyItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.rCircle),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppTokens.inkOf(context) : AppTokens.glassFillOf(context),
          borderRadius: BorderRadius.circular(AppTokens.rCircle),
          border: Border.all(
            color: selected ? AppTokens.inkOf(context) : AppTokens.hairlineOf(context),
          ),
          boxShadow: AppTokens.compactShadow,
        ),
        child: Text(
          label,
          style: AppTokens.caption.copyWith(
            color: selected ? AppTokens.bgOf(context) : AppTokens.inkOf(context),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// One UI 8.5 Nudges — حبة اقتراح من الحافظة، لصق بنقرة واحدة
class _NudgeChip extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final VoidCallback onDismiss;
  const _NudgeChip({required this.text, required this.onTap, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: EdgeInsetsDirectional.only(start: 14, end: 6, top: 8, bottom: 8),
          decoration: BoxDecoration(
            color: AppTokens.glassFillOf(context, strong: true),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppTokens.glassBorderOf(context)),
            boxShadow: AppTokens.compactShadow,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.content_paste_rounded, size: 16, color: AppTokens.inkSoftOf(context)),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  context.tr('paste_clip', {'text': text}),
                  style: AppTokens.caption.copyWith(fontWeight: FontWeight.w800, color: AppTokens.inkOf(context)),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(width: 6),
              InkWell(
                onTap: onDismiss,
                borderRadius: BorderRadius.circular(999),
                child: Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close_rounded, size: 14, color: AppTokens.inkSoftOf(context)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final AddTransactionCategory option;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.rField),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 82,
        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppTokens.inkOf(context) : AppTokens.glassFillOf(context),
          borderRadius: BorderRadius.circular(AppTokens.rField),
          border: Border.all(
            color: selected ? AppTokens.inkOf(context) : AppTokens.hairlineOf(context),
          ),
          boxShadow: AppTokens.compactShadow,
        ),
        child: Column(
          children: [
            Icon(
              option.icon,
              color: selected ? AppTokens.bgOf(context) : AppTokens.inkSoftOf(context),
              size: 21,
            ),
            SizedBox(height: 5),
            Text(
              option.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTokens.caption.copyWith(
                color: selected ? AppTokens.bgOf(context) : AppTokens.inkOf(context),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddCategoryTile extends StatelessWidget {
  final bool isLoading;
  final VoidCallback? onTap;
  const _AddCategoryTile({required this.isLoading, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.rField),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 82,
        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 9),
        decoration: BoxDecoration(
          color: AppTokens.glassFillOf(context),
          borderRadius: BorderRadius.circular(AppTokens.rField),
          border: Border.all(color: AppTokens.hairlineOf(context), width: 1.2),
          boxShadow: AppTokens.compactShadow,
        ),
        child: Column(
          children: [
            isLoading
                ? SizedBox(width: 21, height: 21, child: CircularProgressIndicator(strokeWidth: 2, color: AppTokens.inkSoftOf(context)))
                : Icon(Icons.add_circle_outline, color: AppTokens.inkSoftOf(context), size: 21),
            SizedBox(height: 5),
            Text(
              context.tr('auto_106'),
              maxLines: 1,
              textAlign: TextAlign.center,
              style: AppTokens.caption.copyWith(color: AppTokens.inkOf(context), fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreTile extends StatelessWidget {
  final bool expanded;
  final int remaining;
  final VoidCallback onTap;
  const _MoreTile({required this.expanded, required this.remaining, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.rField),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 82,
        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 9),
        decoration: BoxDecoration(
          color: expanded ? AppTokens.inkOf(context) : AppTokens.glassFillOf(context),
          borderRadius: BorderRadius.circular(AppTokens.rField),
          border: Border.all(color: expanded ? AppTokens.inkOf(context) : AppTokens.hairlineOf(context), width: 1.2),
          boxShadow: AppTokens.compactShadow,
        ),
        child: Column(
          children: [
            Icon(expanded ? Icons.expand_less : Icons.expand_more, color: expanded ? AppTokens.bgOf(context) : AppTokens.inkSoftOf(context), size: 21),
            SizedBox(height: 5),
            Text(
              expanded ? context.tr('auto_107') : '+$remaining',
              maxLines: 1,
              textAlign: TextAlign.center,
              style: AppTokens.caption.copyWith(color: expanded ? AppTokens.bgOf(context) : AppTokens.inkOf(context), fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}