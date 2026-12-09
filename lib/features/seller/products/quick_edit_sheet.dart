import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/models/product.dart';
import '../../../core/services/seller_service.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';
import 'seller_products_provider.dart';

/// Quick price + stock edit. Returns true when saved, null when dismissed.
Future<bool?> showQuickEditSheet(BuildContext context, Product product) =>
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => QuickEditSheet(product: product),
    );

/// Body of [showQuickEditSheet]; public so goldens can render it directly.
@visibleForTesting
class QuickEditSheet extends ConsumerStatefulWidget {
  const QuickEditSheet({super.key, required this.product});

  final Product product;

  @override
  ConsumerState<QuickEditSheet> createState() => _QuickEditSheetState();
}

class _QuickEditSheetState extends ConsumerState<QuickEditSheet> {
  late final TextEditingController _price = TextEditingController(
    text: _fmt(widget.product.unitPrice),
  );
  late final TextEditingController _stock = TextEditingController(
    text: '${widget.product.stockQuantity}',
  );
  String? _priceError;
  String? _stockError;
  String? _submitError;
  bool _busy = false;

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  void dispose() {
    _price.dispose();
    _stock.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final price = double.tryParse(_price.text.trim().replaceAll(',', '.'));
    final stock = int.tryParse(_stock.text.trim());
    final priceBad = price == null || price <= 0 || !price.isFinite;
    final stockBad = stock == null || stock < 0;
    setState(() {
      _priceError = priceBad ? 'seller.products.priceError'.tr() : null;
      _stockError = stockBad ? 'seller.products.stockError'.tr() : null;
      _submitError = null;
    });
    if (priceBad || stockBad) return;

    setState(() => _busy = true);
    // Captured before the await: the sheet's own context dies on pop.
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await ref
          .read(sellerServiceProvider)
          .updatePriceStock(
            productId: widget.product.id,
            price: price,
            stock: stock,
          );
      ref.invalidate(sellerProductsProvider);
      messenger.showSnackBar(
        SnackBar(content: Text('seller.products.toastSaved'.tr())),
      );
      if (mounted) navigator.pop(true);
    } catch (e) {
      final text = appExceptionText(e);
      messenger.showSnackBar(SnackBar(content: Text(text)));
      if (mounted) {
        setState(() {
          _busy = false;
          _submitError = text;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return SingleChildScrollView(
      key: const Key('sheet.quickEdit'),
      padding: EdgeInsets.fromLTRB(
        VendoraTokens.screenPadding,
        0,
        VendoraTokens.screenPadding,
        VendoraTokens.s24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('seller.products.quickEdit'.tr(), style: tt.titleLarge),
          const SizedBox(height: VendoraTokens.s4),
          Text(
            widget.product.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: tt.bodyMedium!.copyWith(color: t.muted),
          ),
          const SizedBox(height: VendoraTokens.s16),
          AppTextField(
            key: const Key('qe-price'),
            label: 'seller.products.price'.tr(),
            controller: _price,
            enabled: !_busy,
            errorText: _priceError,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
            onChanged: (_) {
              if (_priceError != null) setState(() => _priceError = null);
            },
          ),
          const SizedBox(height: VendoraTokens.s12),
          AppTextField(
            key: const Key('qe-stock'),
            label: 'seller.products.stockLabel'.tr(),
            controller: _stock,
            enabled: !_busy,
            errorText: _stockError,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              if (_stockError != null) setState(() => _stockError = null);
            },
            onSubmitted: (_) => _save(),
          ),
          if (_submitError != null) ...[
            const SizedBox(height: VendoraTokens.s12),
            Semantics(
              liveRegion: true,
              child: Text(
                _submitError!,
                style: tt.bodySmall!.copyWith(color: t.error),
              ),
            ),
          ],
          const SizedBox(height: VendoraTokens.s20),
          AppButton(
            key: const Key('qe-save'),
            label: 'seller.common.save'.tr(),
            expanded: true,
            loading: _busy,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
