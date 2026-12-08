import 'package:easy_localization/easy_localization.dart';

/// "1 item" / "3 items" (seller.orders.itemOne / itemMany).
String sellerItemCount(int n) =>
    (n == 1 ? 'seller.orders.itemOne' : 'seller.orders.itemMany').tr(
      args: ['$n'],
    );
