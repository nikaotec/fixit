import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../models/quotation_model.dart';
import '../services/firestore_quotation_service.dart';
import '../theme/app_typography.dart';
import '../theme/app_colors.dart';
import '../widgets/neumorphic_container.dart';
import '../widgets/neumorphic_button.dart';
import '../widgets/voice_suffix_icon.dart';

class QuotationEditorScreen extends StatefulWidget {
  final String orderId;
  final String? initialDescription;
  final List<QuotationItem>? initialItems;

  const QuotationEditorScreen({
    super.key,
    required this.orderId,
    this.initialDescription,
    this.initialItems,
  });

  @override
  State<QuotationEditorScreen> createState() => _QuotationEditorScreenState();
}

class _QuotationEditorScreenState extends State<QuotationEditorScreen> {
  bool _isLoading = false;

  late List<QuotationItem> _items = widget.initialItems?.toList() ?? [];
  List<QuotationLabor> _laborItems = [];
  double _discount = 0.0;

  @override
  void initState() {
    super.initState();
    // If we want to load an existing quotation for this order:
    _loadExistingDraft();
  }

  Future<void> _loadExistingDraft() async {
    setState(() => _isLoading = true);
    try {
      final quotations = await FirestoreQuotationService.streamByOrderId(
        widget.orderId,
      ).first;
      final existing = quotations.where((q) => q.status == 'draft').firstOrNull;
      if (existing != null) {
        setState(() {
          _items = existing.items;
          _laborItems = existing.labor;
          _discount = existing.discount ?? 0.0;
        });
      }
    } catch (e) {
      debugPrint('Error loading draft quotation: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  double get _subtotalParts => _items.fold(0, (sum, item) => sum + item.total);
  double get _subtotalLabor =>
      _laborItems.fold(0, (sum, labor) => sum + labor.total);
  double get _total => _subtotalParts + _subtotalLabor - _discount;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          'Orçamento Rápid',
          style: AppTypography.headline3.copyWith(
            color: isDark ? Colors.white : AppColors.textPrimary,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(
          color: isDark ? Colors.white : AppColors.textPrimary,
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                if (widget.initialDescription != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16.0),
                    child: Text(
                      'Referência: ${widget.initialDescription}',
                      style: AppTypography.bodyText.copyWith(
                        color: isDark ? AppColors.slate300 : AppColors.slate600,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),

                _buildSectionHeader('Peças e Componentes', isDark),
                ..._items.asMap().entries.map(
                  (entry) => _buildItemCard(entry.key, entry.value, isDark),
                ),
                const SizedBox(height: 8),
                NeumorphicButton(
                  onPressed: _showAddPartDialog,
                  isPrimary: false,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_shopping_cart, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text(
                        'Busca Inteligente de Peças',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
                _buildSectionHeader('Mão de Obra', isDark),
                ..._laborItems.asMap().entries.map(
                  (entry) => _buildLaborCard(entry.key, entry.value, isDark),
                ),
                const SizedBox(height: 8),
                NeumorphicButton(
                  onPressed: _showAddLaborDialog,
                  isPrimary: false,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.handyman, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text(
                        'Adicionar Serviço',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
                _buildTotalsCard(isDark),

                const SizedBox(height: 32),
                NeumorphicButton(
                  onPressed: _saveAndPreview,
                  isPrimary: true,
                  child: Text(AppLocalizations.of(context)!.saveAndViewPrint),
                ),
              ],
            ),
    );
  }

  Widget _buildSectionHeader(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title,
        style: AppTypography.headline3.copyWith(
          color: isDark ? Colors.white : AppColors.textPrimary,
          fontSize: 18,
        ),
      ),
    );
  }

  Widget _buildItemCard(int index, QuotationItem item, bool isDark) {
    return NeumorphicContainer(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      color: isDark ? AppColors.slate800 : AppColors.surfaceLight,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: AppTypography.bodyText.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Qtd: ${item.quantity}  |  Unitário: R\$ ${item.price.toStringAsFixed(2)}',
                  style: AppTypography.caption,
                ),
              ],
            ),
          ),
          Text(
            'R\$ ${item.total.toStringAsFixed(2)}',
            style: AppTypography.headline3.copyWith(
              fontSize: 16,
              color: AppColors.primary,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.danger),
            onPressed: () => setState(() => _items.removeAt(index)),
          ),
        ],
      ),
    );
  }

  Widget _buildLaborCard(int index, QuotationLabor labor, bool isDark) {
    return NeumorphicContainer(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      color: isDark ? AppColors.slate800 : AppColors.surfaceLight,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  labor.description,
                  style: AppTypography.bodyText.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text('${labor.hours} ${AppLocalizations.of(context)!.hours}', style: AppTypography.caption),
              ],
            ),
          ),
          Text(
            'R\$ ${labor.total.toStringAsFixed(2)}',
            style: AppTypography.headline3.copyWith(
              fontSize: 16,
              color: AppColors.primary,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.danger),
            onPressed: () => setState(() => _laborItems.removeAt(index)),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalsCard(bool isDark) {
    return NeumorphicContainer(
      padding: const EdgeInsets.all(16),
      color: isDark ? AppColors.slate900 : AppColors.slate100,
      child: Column(
        children: [
          _buildTotalRow('Subtotal Peças', _subtotalParts, isDark),
          const SizedBox(height: 8),
          _buildTotalRow('Mão de Obra', _subtotalLabor, isDark),
          if (_discount > 0) ...[
            const SizedBox(height: 8),
            _buildTotalRow('Desconto', -_discount, isDark, isDiscount: true),
          ],
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TOTAL',
                style: AppTypography.headline3.copyWith(
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
              Text(
                'R\$ ${_total.toStringAsFixed(2)}',
                style: AppTypography.headline1.copyWith(
                  color: AppColors.primary,
                  fontSize: 24,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTotalRow(
    String label,
    double value,
    bool isDark, {
    bool isDiscount = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTypography.bodyText.copyWith(
            color: isDark ? AppColors.slate300 : AppColors.slate600,
          ),
        ),
        Text(
          'R\$ ${value.toStringAsFixed(2)}',
          style: AppTypography.bodyText.copyWith(
            color: isDiscount
                ? AppColors.danger
                : (isDark ? Colors.white : AppColors.textPrimary),
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Future<void> _showAddPartDialog() async {
    // In a full implementation, this could open a search sheet with integrations to inventory
    // OR call the AffiliateSearchService to dynamically fetch prices from MercadoLivre.
    // For now, we simulate adding a part manually.

    final nameController = TextEditingController();
    final priceController = TextEditingController();
    final qtyController = TextEditingController(text: '1');

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(AppLocalizations.of(context)!.addPartTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'Descrição da Peça',
                  suffixIcon: VoiceSuffixIcon(controller: nameController),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: priceController,
                      decoration: const InputDecoration(
                        labelText: 'Preço Custo/Mercado Livre',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: qtyController,
                      decoration: const InputDecoration(labelText: 'Qtd'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.isNotEmpty &&
                    priceController.text.isNotEmpty) {
                  final price =
                      double.tryParse(
                        priceController.text.replaceAll(',', '.'),
                      ) ??
                      0;
                  final qty = int.tryParse(qtyController.text) ?? 1;

                  // Add markup (e.g. 30%)
                  final finalPrice = price * 1.30;

                  setState(() {
                    _items.add(
                      QuotationItem(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        name: nameController.text,
                        quantity: qty,
                        price: finalPrice,
                      ),
                    );
                  });
                  Navigator.pop(context);
                }
              },
              child: Text(AppLocalizations.of(context)!.addWithMargin),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showAddLaborDialog() async {
    final descController = TextEditingController(
      text: 'Serviço de Reparo Padrão',
    );
    final priceController = TextEditingController();
    final hoursController = TextEditingController(text: '1.0');

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(AppLocalizations.of(context)!.addService),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: descController,
                decoration: InputDecoration(
                  labelText: 'Descrição',
                  suffixIcon: VoiceSuffixIcon(controller: descController),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: priceController,
                      decoration: const InputDecoration(
                        labelText: 'Valor Total (R\$)',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: hoursController,
                      decoration: const InputDecoration(
                        labelText: 'Horas (Est.)',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            ElevatedButton(
              onPressed: () {
                if (descController.text.isNotEmpty &&
                    priceController.text.isNotEmpty) {
                  final total =
                      double.tryParse(
                        priceController.text.replaceAll(',', '.'),
                      ) ??
                      0;
                  final hours =
                      double.tryParse(
                        hoursController.text.replaceAll(',', '.'),
                      ) ??
                      1.0;

                  setState(() {
                    _laborItems.add(
                      QuotationLabor(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        description: descController.text,
                        hours: hours,
                        price: total / hours,
                      ),
                    );
                  });
                  Navigator.pop(context);
                }
              },
              child: Text(AppLocalizations.of(context)!.addTitle),
            ),
          ],
        );
      },
    );
  }

  Future<void> _saveAndPreview() async {
    if (_items.isEmpty && _laborItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.addAtLeastOneItemError),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Create and save Quotation
      final quotation = QuotationModel(
        id: '', // Will be generated by Firestore
        orderId: widget.orderId,
        status: 'draft',
        items: _items,
        labor: _laborItems,
        discount: _discount,
        createdAt: DateTime.now(),
      );

      await FirestoreQuotationService.create(quotation);

      if (mounted) {
        // Navigate to preview
        // Navigator.pushNamed(context, '/quotation-preview', arguments: savedId);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.errorSavingQuotation(e.toString()))),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
