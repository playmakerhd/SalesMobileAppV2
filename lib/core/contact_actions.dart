import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/common.dart';
import 'api_exception.dart';

class ContactActions {
  ContactActions._();

  static String? internationalNumber(String raw) {
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('00')) digits = digits.substring(2);
    if (digits.startsWith('0') && digits.length == 11) digits = '234${digits.substring(1)}';
    if (digits.length == 10 && !digits.startsWith('234')) digits = '234$digits';
    return digits.length >= 11 ? digits : null;
  }

  static Future<void> call(BuildContext context, String phone) => _open(
        context,
        Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^\d+]'), '')),
        'No phone app is available on this device.',
      );

  static Future<void> email(BuildContext context, String address, {String? subject}) => _open(
        context,
        Uri(
          scheme: 'mailto',
          path: address.trim(),
          query: subject == null ? null : 'subject=${Uri.encodeComponent(subject)}',
        ),
        'No email app is set up on this device.',
      );

  static Future<void> whatsapp(BuildContext context, String phone, {String? message}) async {
    final number = internationalNumber(phone);
    if (number == null) {
      showApiError(context, ApiException('$phone doesn\'t look like a full phone number for WhatsApp.'));
      return;
    }
    await _open(
      context,
      Uri.https('wa.me', '/$number', message == null ? null : {'text': message}),
      'WhatsApp couldn\'t be opened on this device.',
    );
  }

  static Future<void> website(BuildContext context, String url) {
    final withScheme = url.startsWith(RegExp(r'https?://')) ? url : 'https://$url';
    return _open(context, Uri.parse(withScheme), 'No browser is available on this device.');
  }

  static Future<void> _open(BuildContext context, Uri uri, String failure) async {
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!opened && context.mounted) showApiError(context, ApiException(failure));
  }
}
