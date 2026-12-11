
import 'package:flutter/material.dart';

import 'pizzeria_background.dart';

const authGold = Color(0xFFE0B34C);
const authCream = Color(0xFFE4D9C5);
const authMuted = Color(0xFF9C8EA3);
const authRed = Color(0xFFE57373);
const authBackground = Color(0xFF100D15);
const authPanel = Color(0xFF1B1622);
const authBorder = Color(0xFF514657);

const authFieldStyle = TextStyle(
  color: authCream,
  fontSize: 14,
);

InputDecoration authDecoration(
    String label,
    IconData icon, {
      Widget? suffixIcon,
    }) {
  return InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(
      color: authMuted,
      fontSize: 13,
    ),
    floatingLabelStyle: const TextStyle(
      color: authGold,
    ),
    prefixIcon: Icon(
      icon,
      color: authGold,
      size: 20,
    ),
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: authBackground,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 14,
      vertical: 14,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(4),
      borderSide: const BorderSide(
        color: authBorder,
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(4),
      borderSide: const BorderSide(
        color: authGold,
        width: 1.5,
      ),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(4),
      borderSide: const BorderSide(
        color: authRed,
      ),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(4),
      borderSide: const BorderSide(
        color: authRed,
        width: 1.5,
      ),
    ),
    errorStyle: const TextStyle(
      color: authRed,
      fontSize: 11,
    ),
    errorMaxLines: 3,
  );
}

String? authEmailValidator(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Introduz o email';
  }

  if (!value.contains('@') || !value.contains('.')) {
    return 'Email inválido';
  }

  return null;
}

class AuthTerminal extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Widget> children;
  final VoidCallback? onBack;

  const AuthTerminal({
    super.key,
    required this.formKey,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.children,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: authBackground,
      resizeToAvoidBottomInset: true,
      body: PizzeriaBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 460,
                ),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: authPanel.withValues(
                      alpha: 0.96,
                    ),
                    borderRadius:
                    BorderRadius.circular(6),
                    border: Border.all(
                      color: authGold.withValues(
                        alpha: 0.55,
                      ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: 0.6,
                        ),
                        blurRadius: 22,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment:
                      CrossAxisAlignment.stretch,
                      children: [
                        if (onBack != null)
                          Align(
                            alignment:
                            Alignment.centerLeft,
                            child: IconButton(
                              onPressed: onBack,
                              tooltip: 'Voltar',
                              color: authGold,
                              icon: const Icon(
                                Icons.arrow_back_rounded,
                              ),
                            ),
                          ),

                        Center(
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: authGold.withValues(
                                alpha: 0.08,
                              ),
                              borderRadius:
                              BorderRadius.circular(5),
                              border: Border.all(
                                color: authGold,
                              ),
                            ),
                            child: Icon(
                              icon,
                              color: authGold,
                              size: 28,
                            ),
                          ),
                        ),

                        const SizedBox(height: 10),

                        const Text(
                          'FAZBEAR ENTERTAINMENT',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: authMuted,
                            fontSize: 10,
                            letterSpacing: 2,
                            fontFamily: 'monospace',
                          ),
                        ),

                        const SizedBox(height: 7),

                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: authGold,
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'monospace',
                            letterSpacing: 1,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          subtitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: authMuted,
                            fontSize: 10,
                            fontFamily: 'monospace',
                            letterSpacing: 1,
                          ),
                        ),

                        const SizedBox(height: 10),

                        const Divider(
                          color: authBorder,
                        ),

                        const SizedBox(height: 14),

                        ...children,

                        const SizedBox(height: 10),

                        const Divider(
                          color: authBorder,
                        ),

                        const SizedBox(height: 7),

                        const Text(
                          'SISTEMA INTERNO · ACESSO AUTORIZADO',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: authMuted,
                            fontSize: 9,
                            letterSpacing: 1,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AuthPasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String>? validator;

  const AuthPasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
  });

  @override
  State<AuthPasswordField> createState() =>
      _AuthPasswordFieldState();
}

class _AuthPasswordFieldState
    extends State<AuthPasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscure,
      autocorrect: false,
      enableSuggestions: false,
      cursorColor: authGold,
      style: authFieldStyle,
      decoration: authDecoration(
        widget.label,
        Icons.lock_outline_rounded,
        suffixIcon: IconButton(
          tooltip: _obscure
              ? 'Mostrar palavra-passe'
              : 'Ocultar palavra-passe',
          onPressed: () {
            setState(() {
              _obscure = !_obscure;
            });
          },
          icon: Icon(
            _obscure
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            color: authMuted,
            size: 20,
          ),
        ),
      ),
      validator: widget.validator,
    );
  }
}

class AuthSubmitButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback onPressed;

  const AuthSubmitButton({
    super.key,
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: authGold,
          foregroundColor: authBackground,
          disabledBackgroundColor:
          const Color(0xFF53472F),
          disabledForegroundColor: authCream,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        child: loading
            ? const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: authCream,
          ),
        )
            : Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontWeight: FontWeight.w900,
            fontSize: 13,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }
}

class AuthLink extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const AuthLink({
    super.key,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: authGold,
        disabledForegroundColor: authMuted,
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class AuthError extends StatelessWidget {
  final String? message;

  const AuthError({
    super.key,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    if (message == null || message!.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: authRed.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: authRed.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: authRed,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message!,
              style: const TextStyle(
                color: authRed,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
