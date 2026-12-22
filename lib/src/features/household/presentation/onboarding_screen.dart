import 'package:brisk/src/core/exceptions.dart';
import 'package:brisk/src/features/household/application/household_actions.dart';
import 'package:brisk/src/features/household/domain/household.dart';
import 'package:brisk/src/features/household/domain/join_code.dart';
import 'package:brisk/src/features/household/presentation/scan_invite_screen.dart';
import 'package:brisk/src/features/settings/presentation/settings_screen.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

enum OnboardingMode { create, join }

/// First screen on a new device: pick a name and create or join a household.
class OnboardingScreen extends ConsumerStatefulWidget {
  const new({super.key, this.initialCode});

  /// Code from an invitation link: opens the join form with it filled in.
  final String? initialCode;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _memberName = TextEditingController();
  final _householdName = TextEditingController();
  final _code = TextEditingController();

  OnboardingMode _mode = OnboardingMode.create;
  bool _busy = false;
  String? _codeError;

  @override
  void initState() {
    super.initState();
    _applyInvitation();
  }

  @override
  void didUpdateWidget(OnboardingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCode != oldWidget.initialCode) _applyInvitation();
  }

  void _applyInvitation() {
    final code = widget.initialCode;
    if (code == null || !JoinCode.isValid(code)) return;
    _mode = OnboardingMode.join;
    _code.text = JoinCode.format(code);
    _codeError = null;
  }

  @override
  void dispose() {
    _memberName.dispose();
    _householdName.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final creating = _mode == OnboardingMode.create;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.home_outlined,
                          size: 64,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l10n.welcomeTitle,
                          style: theme.textTheme.headlineMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.welcomeBody,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 32),
                        SegmentedButton<OnboardingMode>(
                          segments: [
                            ButtonSegment(
                              value: OnboardingMode.create,
                              label: Text(l10n.onboardingCreate),
                              icon: const Icon(Icons.add_home_outlined),
                            ),
                            ButtonSegment(
                              value: OnboardingMode.join,
                              label: Text(l10n.onboardingJoin),
                              icon: const Icon(Icons.group_add_outlined),
                            ),
                          ],
                          selected: {_mode},
                          onSelectionChanged: _busy
                              ? null
                              : (selection) => setState(() {
                                  _mode = selection.single;
                                  _codeError = null;
                                }),
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          key: const Key('onboarding.memberName'),
                          controller: _memberName,
                          enabled: !_busy,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          maxLength: Member.maxNameLength,
                          decoration: InputDecoration(
                            labelText: l10n.onboardingYourName,
                            helperText: l10n.onboardingYourNameHelper,
                            border: const OutlineInputBorder(),
                          ),
                          validator: (value) =>
                              Member.cleanName(value ?? '') == null
                              ? l10n.onboardingYourNameEmpty
                              : null,
                        ),
                        const SizedBox(height: 12),
                        if (creating)
                          TextFormField(
                            key: const Key('onboarding.householdName'),
                            controller: _householdName,
                            enabled: !_busy,
                            textCapitalization: TextCapitalization.sentences,
                            textInputAction: TextInputAction.done,
                            maxLength: Household.maxNameLength,
                            decoration: InputDecoration(
                              labelText: l10n.onboardingHouseholdName,
                              hintText: l10n.onboardingHouseholdNameHint,
                              border: const OutlineInputBorder(),
                            ),
                            validator: (value) => (value ?? '').trim().isEmpty
                                ? l10n.onboardingHouseholdNameEmpty
                                : null,
                            onFieldSubmitted: (_) => _submit(),
                          )
                        else
                          TextFormField(
                            key: const Key('onboarding.code'),
                            controller: _code,
                            enabled: !_busy,
                            textCapitalization: TextCapitalization.characters,
                            textInputAction: TextInputAction.done,
                            autocorrect: false,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp('[a-zA-Z0-9- ]'),
                              ),
                              LengthLimitingTextInputFormatter(
                                JoinCode.length + 2,
                              ),
                            ],
                            decoration: InputDecoration(
                              labelText: l10n.onboardingCode,
                              helperText: l10n.onboardingCodeHelper,
                              hintText: 'ABCD-1234',
                              errorText: _codeError,
                              border: const OutlineInputBorder(),
                              suffixIcon: IconButton(
                                key: const Key('onboarding.scan'),
                                tooltip: l10n.actionScanQr,
                                icon: const Icon(Icons.qr_code_scanner),
                                onPressed: _busy ? null : _scan,
                              ),
                            ),
                            validator: (value) => JoinCode.isValid(value ?? '')
                                ? null
                                : l10n.onboardingCodeInvalid,
                            onChanged: (_) {
                              if (_codeError != null) {
                                setState(() => _codeError = null);
                              }
                            },
                            onFieldSubmitted: (_) => _submit(),
                          ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: _busy ? null : _submit,
                          child: _busy
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  creating
                                      ? l10n.onboardingCreateAction
                                      : l10n.onboardingJoinAction,
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // The phone may be in a language the person does not read.
            const Align(
              alignment: AlignmentDirectional.topEnd,
              child: Padding(
                padding: EdgeInsets.all(4),
                child: LanguageButton(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _scan() async {
    final code = await ref.read(inviteScannerProvider)(context);
    if (code == null || !mounted) return;
    setState(() {
      _code.text = JoinCode.format(code);
      _codeError = null;
    });
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final memberName = Member.cleanName(_memberName.text)!;
    final actions = ref.read(householdActionsProvider);

    setState(() => _busy = true);
    try {
      if (_mode == OnboardingMode.create) {
        await actions.create(
          name: _householdName.text.trim(),
          memberName: memberName,
        );
      } else {
        await actions.join(code: _code.text, memberName: memberName);
      }
      // The router leaves this screen once the session is stored.
    } on NotFoundException {
      if (mounted) setState(() => _codeError = l10n.onboardingCodeNotFound);
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorConnection)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
