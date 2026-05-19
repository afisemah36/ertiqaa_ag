import 'package:flutter/material.dart';

/// Enum représentant les types d'écran supportés
enum ScreenType { phone, tablet7, tablet10 }

/// Utilitaire responsive centralisé pour adapter l'UI
/// aux différentes tailles d'écran (téléphone, tablette 7", tablette 10")
///
/// Breakpoints :
///   - Phone    : < 600dp
///   - Tablet 7": 600–839dp
///   - Tablet 10": ≥ 840dp
class ResponsiveHelper {
  ResponsiveHelper._();

  // ===== BREAKPOINTS =====
  static const double phoneMaxWidth = 600;
  static const double tablet7MaxWidth = 840;

  // ===== SCREEN TYPE DETECTION =====

  /// Détecte le type d'écran en fonction de la largeur
  static ScreenType screenType(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < phoneMaxWidth) return ScreenType.phone;
    if (width < tablet7MaxWidth) return ScreenType.tablet7;
    return ScreenType.tablet10;
  }

  static bool isPhone(BuildContext context) =>
      screenType(context) == ScreenType.phone;

  static bool isTablet7(BuildContext context) =>
      screenType(context) == ScreenType.tablet7;

  static bool isTablet10(BuildContext context) =>
      screenType(context) == ScreenType.tablet10;

  static bool isTablet(BuildContext context) =>
      !isPhone(context);

  // ===== SCALE FACTORS =====

  /// Facteur d'échelle pour les tailles de police
  static double fontScale(BuildContext context) {
    switch (screenType(context)) {
      case ScreenType.phone:
        return 1.0;
      case ScreenType.tablet7:
        return 1.12;
      case ScreenType.tablet10:
        return 1.25;
    }
  }

  /// Facteur d'échelle pour les paddings
  static double paddingScale(BuildContext context) {
    switch (screenType(context)) {
      case ScreenType.phone:
        return 1.0;
      case ScreenType.tablet7:
        return 1.25;
      case ScreenType.tablet10:
        return 1.5;
    }
  }

  /// Facteur d'échelle pour les icônes
  static double iconScale(BuildContext context) {
    switch (screenType(context)) {
      case ScreenType.phone:
        return 1.0;
      case ScreenType.tablet7:
        return 1.15;
      case ScreenType.tablet10:
        return 1.3;
    }
  }

  // ===== SCALED VALUES =====

  /// Met à l'échelle une taille de police
  static double sp(BuildContext context, double baseSize) =>
      baseSize * fontScale(context);

  /// Met à l'échelle un padding
  static double wp(BuildContext context, double basePadding) =>
      basePadding * paddingScale(context);

  /// Met à l'échelle une taille d'icône
  static double iconSize(BuildContext context, double baseSize) =>
      baseSize * iconScale(context);

  /// Retourne un EdgeInsets mis à l'échelle
  static EdgeInsets scaledPadding(
    BuildContext context, {
    double left = 0,
    double top = 0,
    double right = 0,
    double bottom = 0,
  }) {
    final scale = paddingScale(context);
    return EdgeInsets.fromLTRB(
      left * scale,
      top * scale,
      right * scale,
      bottom * scale,
    );
  }

  /// Retourne un EdgeInsets symétrique mis à l'échelle
  static EdgeInsets scaledSymmetricPadding(
    BuildContext context, {
    double horizontal = 0,
    double vertical = 0,
  }) {
    final scale = paddingScale(context);
    return EdgeInsets.symmetric(
      horizontal: horizontal * scale,
      vertical: vertical * scale,
    );
  }

  /// Retourne un EdgeInsets.all mis à l'échelle
  static EdgeInsets scaledAllPadding(
    BuildContext context,
    double value,
  ) {
    return EdgeInsets.all(value * paddingScale(context));
  }

  // ===== LAYOUT HELPERS =====

  /// Nombre de colonnes pour les grilles
  static int gridColumns(BuildContext context) {
    switch (screenType(context)) {
      case ScreenType.phone:
        return 1;
      case ScreenType.tablet7:
        return 2;
      case ScreenType.tablet10:
        return 2;
    }
  }

  /// Largeur maximale du contenu (pour centrer sur tablettes)
  static double? maxContentWidth(BuildContext context) {
    switch (screenType(context)) {
      case ScreenType.phone:
        return null; // pas de contrainte
      case ScreenType.tablet7:
        return 700;
      case ScreenType.tablet10:
        return 800;
    }
  }

  /// Largeur maximale pour les formulaires (login, register)
  static double? maxFormWidth(BuildContext context) {
    switch (screenType(context)) {
      case ScreenType.phone:
        return null;
      case ScreenType.tablet7:
        return 500;
      case ScreenType.tablet10:
        return 550;
    }
  }

  /// Retourne une valeur selon le type d'écran
  static T value<T>(
    BuildContext context, {
    required T phone,
    T? tablet7,
    T? tablet10,
  }) {
    switch (screenType(context)) {
      case ScreenType.phone:
        return phone;
      case ScreenType.tablet7:
        return tablet7 ?? phone;
      case ScreenType.tablet10:
        return tablet10 ?? tablet7 ?? phone;
    }
  }

  /// Taille du rayon d'avatar (CircleAvatar) mise à l'échelle
  static double avatarRadius(BuildContext context, double baseRadius) {
    return baseRadius * fontScale(context);
  }

  /// Hauteur de la SliverAppBar mise à l'échelle
  static double sliverAppBarHeight(BuildContext context, double baseHeight) {
    switch (screenType(context)) {
      case ScreenType.phone:
        return baseHeight;
      case ScreenType.tablet7:
        return baseHeight * 1.2;
      case ScreenType.tablet10:
        return baseHeight * 1.4;
    }
  }
}
