import 'package:flutter/material.dart' hide showDialog, showModalBottomSheet;
import 'package:flutter/material.dart'
    as material
    show showDialog, showModalBottomSheet;

abstract final class AppMotion {
  static const fast = Duration(milliseconds: 120);
  static const standard = Duration(milliseconds: 200);
  static const page = Duration(milliseconds: 240);
  static const pageReverse = Duration(milliseconds: 220);
  static const modal = Duration(milliseconds: 200);
  static const modalReverse = Duration(milliseconds: 180);

  static const emphasizedCurve = Cubic(0.2, 0, 0, 1);
  static const standardCurve = Cubic(0.2, 0, 0, 1);
  static const exitCurve = Cubic(0.4, 0, 1, 1);

  static bool reduceMotion(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    return media?.disableAnimations == true ||
        media?.accessibleNavigation == true;
  }

  static AnimationStyle modalStyle(BuildContext context) =>
      reduceMotion(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          curve: emphasizedCurve,
          duration: modal,
          reverseCurve: exitCurve,
          reverseDuration: modalReverse,
        );

  static Future<T?> showDialog<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool barrierDismissible = true,
    Color? barrierColor,
    String? barrierLabel,
    bool useSafeArea = true,
    bool useRootNavigator = true,
    RouteSettings? routeSettings,
    bool? requestFocus,
  }) => material.showDialog<T>(
    context: context,
    builder: builder,
    barrierDismissible: barrierDismissible,
    barrierColor: barrierColor,
    barrierLabel: barrierLabel,
    useSafeArea: useSafeArea,
    useRootNavigator: useRootNavigator,
    routeSettings: routeSettings,
    requestFocus: requestFocus,
    animationStyle: modalStyle(context),
  );

  static Future<T?> showBottomSheet<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    Color? backgroundColor,
    String? barrierLabel,
    double? elevation,
    ShapeBorder? shape,
    Clip? clipBehavior,
    BoxConstraints? constraints,
    Color? barrierColor,
    bool isScrollControlled = false,
    bool useRootNavigator = false,
    bool isDismissible = true,
    bool enableDrag = true,
    bool? showDragHandle,
    bool useSafeArea = false,
    RouteSettings? routeSettings,
    bool? requestFocus,
  }) => material.showModalBottomSheet<T>(
    context: context,
    builder: builder,
    backgroundColor: backgroundColor,
    barrierLabel: barrierLabel,
    elevation: elevation,
    shape: shape,
    clipBehavior: clipBehavior,
    constraints: constraints,
    barrierColor: barrierColor,
    isScrollControlled: isScrollControlled,
    useRootNavigator: useRootNavigator,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    showDragHandle: showDragHandle,
    useSafeArea: useSafeArea,
    routeSettings: routeSettings,
    requestFocus: requestFocus,
    sheetAnimationStyle: modalStyle(context),
  );
}
