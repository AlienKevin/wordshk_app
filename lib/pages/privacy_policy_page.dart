import 'package:flutter/material.dart';
import 'package:wordshk/l10n/generated/app_localizations.dart';
import 'package:wordshk/widgets/privacy_policy.dart';

class PrivacyPolicyPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.privacyPolicy),
      ),
      body: PrivacyPolicy(),
    );
  }
}
