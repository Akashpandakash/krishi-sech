import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_motion.dart';

class AppPageRoute<T> extends PageRouteBuilder<T> {
  AppPageRoute({
    required WidgetBuilder builder,
    required RouteSettings settings,
  }) : super(
         settings: settings,
         transitionDuration: AppMotion.page,
         reverseTransitionDuration: AppMotion.pageReverse,
         pageBuilder: (context, animation, secondaryAnimation) =>
             builder(context),
         transitionsBuilder: (context, animation, secondaryAnimation, child) {
           if (AppMotion.reduceMotion(context)) return child;
           final curved = CurvedAnimation(
             parent: animation,
             curve: AppMotion.emphasizedCurve,
             reverseCurve: AppMotion.exitCurve,
           );
           return FadeTransition(
             opacity: curved,
             child: SlideTransition(
               position: Tween<Offset>(
                 begin: const Offset(0.025, 0.012),
                 end: Offset.zero,
               ).animate(curved),
               child: child,
             ),
           );
         },
       );
}
