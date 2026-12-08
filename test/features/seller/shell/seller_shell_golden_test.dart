import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vendora_mobile/features/seller/shell/seller_shell.dart';
import 'package:vendora_mobile/features/seller/today/today_screen.dart';

import '../../../support/screen_golden.dart';
import '../../../support/signed_in.dart';

void main() {
  screenGolden(
    'seller_shell_today',
    overrides: signedInOverrides(role: 'CORPORATE', storeId: 7),
    home: () => Router.withConfig(
      config: GoRouter(
        initialLocation: '/seller/today',
        routes: [
          ShellRoute(
            builder: (context, state, child) => SellerShell(child: child),
            routes: [
              GoRoute(
                path: '/seller/today',
                builder: (context, state) => const TodayScreen(),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
