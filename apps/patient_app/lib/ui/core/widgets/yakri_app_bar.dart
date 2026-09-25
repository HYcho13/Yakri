import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';

/// 화면 상단 바.
///
/// Content stays on the page canvas; navigation actions are compact controls.
class YakriAppBar extends AppBar {
  YakriAppBar({
    required BuildContext context,
    required super.title,
    super.actions,
    super.leading,
    super.automaticallyImplyLeading = true,
    super.key,
  }) : super(
         backgroundColor: context.palette.canvas,
         foregroundColor: context.palette.textPrimary,
         elevation: 0,
         scrolledUnderElevation: 0,
         surfaceTintColor: Colors.transparent,
         titleTextStyle: TextStyle(
           color: context.palette.textPrimary,
           fontFamily: 'Pretendard',
           fontSize: 18,
           fontWeight: FontWeight.w800,
           letterSpacing: -0.5,
         ),
       );
}
