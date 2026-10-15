import 'package:flutter/material.dart';

import '../layout/responsive.dart';
import '../neo/neo_page.dart';
import '../neo/neo_tokens.dart';

/// Fond et thème 3D des écrans d’authentification et d’inscription.
class AuthPageShell extends StatelessWidget {
  const AuthPageShell({
    super.key,
    required this.body,
    this.appBar,
    this.resizeToAvoidBottomInset = true,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) => NeoFormTheme(
        child: Scaffold(
          backgroundColor: NeoColors.bg,
          resizeToAvoidBottomInset: resizeToAvoidBottomInset,
          appBar: appBar,
          body: SizedBox.expand(child: SafeArea(child: body)),
        ),
      );
}

/// Carte 3D des formulaires d’authentification.
class AuthFormCard extends StatelessWidget {
  const AuthFormCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: EdgeInsets.symmetric(horizontal: context.pageHorizontalPadding),
        padding: padding ?? EdgeInsets.all(context.responsiveValue(compact: 16, medium: 20, expanded: 24)),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: NeoColors.edge, width: 2),
          boxShadow: const [BoxShadow(color: NeoColors.ledge, offset: Offset(0, 4))],
        ),
        child: child,
      );
}

/// Alias for non-auth screens using the same shell.
typedef AppPageShell = AuthPageShell;
