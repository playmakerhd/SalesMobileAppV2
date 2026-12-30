import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/services.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

enum _Step { username, otp, newPassword }

class CustomerPasswordResetScreen extends StatefulWidget {
  const CustomerPasswordResetScreen({super.key});

  @override
  State<CustomerPasswordResetScreen> createState() => _CustomerPasswordResetScreenState();
}

class _CustomerPasswordResetScreenState extends State<CustomerPasswordResetScreen> {
  _Step _step = _Step.username;
  final _usernameCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _otpCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _requestOtp() async {
    if (_usernameCtrl.text.trim().isEmpty) {
      showApiError(context, 'Enter your username first.');
      return;
    }
    setState(() => _submitting = true);
    try {
      await context.read<Services>().customerAuth.requestPasswordResetOtp(
            username: _usernameCtrl.text.trim(),
          );
      if (!mounted) return;
      showApiSuccess(context, 'A verification code has been sent.');
      setState(() => _step = _Step.otp);
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _validateOtp() async {
    if (_otpCtrl.text.trim().isEmpty) {
      showApiError(context, 'Enter the verification code.');
      return;
    }
    setState(() => _submitting = true);
    try {
      await context.read<Services>().customerAuth.validateOtp(
            username: _usernameCtrl.text.trim(),
            otp: _otpCtrl.text.trim(),
          );
      if (!mounted) return;
      setState(() => _step = _Step.newPassword);
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_passwordCtrl.text.length < 8) {
      showApiError(context, 'Password must be at least 8 characters.');
      return;
    }
    if (_passwordCtrl.text != _confirmCtrl.text) {
      showApiError(context, 'Passwords do not match.');
      return;
    }
    setState(() => _submitting = true);
    try {
      await context.read<Services>().customerAuth.resetPassword(
            username: _usernameCtrl.text.trim(),
            otp: _otpCtrl.text.trim(),
            newPassword: _passwordCtrl.text,
          );
      if (!mounted) return;
      showApiSuccess(context, 'Password reset. You can now log in.');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reset Password')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(Gap.lg),
        child: ModernCard(
          padding: const EdgeInsets.all(Gap.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_step == _Step.username) ..._usernameStep(),
              if (_step == _Step.otp) ..._otpStep(),
              if (_step == _Step.newPassword) ..._newPasswordStep(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _usernameStep() => [
        Text('Enter your username', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: Gap.sm),
        const Text('We will send a one-time verification code.'),
        const SizedBox(height: Gap.md),
        TextField(
          controller: _usernameCtrl,
          decoration: const InputDecoration(labelText: 'Username'),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _requestOtp(),
        ),
        const SizedBox(height: Gap.lg),
        FilledButton(
          onPressed: _submitting ? null : _requestOtp,
          child: _submitting
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Send Code'),
        ),
      ];

  List<Widget> _otpStep() => [
        Text('Enter the verification code', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: Gap.sm),
        Text('Sent to the account for ${_usernameCtrl.text}'),
        const SizedBox(height: Gap.md),
        TextField(
          controller: _otpCtrl,
          decoration: const InputDecoration(labelText: 'Verification code'),
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _validateOtp(),
        ),
        const SizedBox(height: Gap.lg),
        FilledButton(
          onPressed: _submitting ? null : _validateOtp,
          child: _submitting
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Verify'),
        ),
        TextButton(
          onPressed: _submitting ? null : _requestOtp,
          child: const Text('Resend code'),
        ),
      ];

  List<Widget> _newPasswordStep() => [
        Text('Set a new password', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: Gap.md),
        TextField(
          controller: _passwordCtrl,
          decoration: const InputDecoration(labelText: 'New password'),
          obscureText: true,
        ),
        const SizedBox(height: Gap.md),
        TextField(
          controller: _confirmCtrl,
          decoration: const InputDecoration(labelText: 'Confirm password'),
          obscureText: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _resetPassword(),
        ),
        const SizedBox(height: Gap.lg),
        FilledButton(
          onPressed: _submitting ? null : _resetPassword,
          child: _submitting
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Reset Password'),
        ),
      ];
}
