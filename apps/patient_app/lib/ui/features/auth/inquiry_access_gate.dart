import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/auth/view_models/inquiry_access_view_model.dart';
import 'package:yakri_patient/ui/features/auth/views/agreement_screen.dart';
import 'package:yakri_patient/ui/features/auth/views/auth_screen.dart';

Future<bool> ensureInquiryAccess({
  required BuildContext context,
  required AuthRepository authRepository,
  required AgreementRepository agreementRepository,
}) async {
  final viewModel = InquiryAccessViewModel(
    authRepository,
    agreementRepository,
  );
  if (viewModel.requiresAuthentication) {
    final authenticated = await Navigator.of(context).push<bool>(
      YakriRoute<bool>(
        builder: (_) => AuthScreen(
          repository: authRepository,
          agreementRepository: agreementRepository,
        ),
      ),
    );
    if (!context.mounted || authenticated != true) return false;
  }

  final agreementStatus = await viewModel.checkAgreementAccess();
  if (!context.mounted) return false;
  if (agreementStatus == AgreementAccessStatus.accepted) return true;

  if (agreementStatus == AgreementAccessStatus.required) {
    final accepted = await Navigator.of(context).push<bool>(
      YakriRoute<bool>(
        builder: (_) => AgreementScreen(repository: agreementRepository),
      ),
    );
    return context.mounted && accepted == true;
  }

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(viewModel.errorMessage!)),
  );
  return false;
}
