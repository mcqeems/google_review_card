import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/state/async_command.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/utils/maps_url_parser.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/error_banner.dart';
import '../state/auth_controller.dart';

enum _AuthMode { login, register }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.authController, this.themeController});

  final AuthController? authController;
  final ThemeController? themeController;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final AsyncCommand _submitCommand = AsyncCommand();

  _AuthMode _mode = _AuthMode.login;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _submitCommand.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  AuthController _resolveAuthController(BuildContext context) =>
      widget.authController ?? AppScope.of(context).authController;

  ThemeController _resolveThemeController(BuildContext context) =>
      widget.themeController ?? AppScope.of(context).themeController;

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      AppSnackbar.error(context, 'Periksa kembali data akun yang diisi.');
      return;
    }

    final authController = _resolveAuthController(context);
    final isRegister = _mode == _AuthMode.register;

    final user = await _submitCommand.run(
      () => isRegister
          ? authController.signUp(
              name: _nameController.text.trim(),
              email: _emailController.text.trim(),
              password: _passwordController.text,
            )
          : authController.signIn(
              email: _emailController.text.trim(),
              password: _passwordController.text,
            ),
      fallbackError: const AppException(
        type: AppErrorType.unknown,
        title: 'Autentikasi gagal',
        message: 'Tidak dapat memproses permintaan akun saat ini.',
        recoveryHint: 'Silakan coba lagi.',
      ),
    );

    if (!mounted) return;
    if (user != null) {
      AppSnackbar.success(
        context,
        isRegister
            ? 'Akun berhasil dibuat! Selamat datang, ${user.name}.'
            : 'Berhasil masuk sebagai ${user.name}.',
      );
      return;
    }

    final error = _submitCommand.error;
    if (error != null) {
      AppSnackbar.error(context, error.title);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final themeController = _resolveThemeController(context);
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final isDark = themeController.isCurrentlyDark(platformBrightness);
    final isRegister = _mode == _AuthMode.register;

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: isDark ? 'Ganti ke tema terang' : 'Ganti ke tema gelap',
            onPressed: () async {
              final next = await themeController.toggle(
                platformBrightness: platformBrightness,
              );
              if (!context.mounted) return;
              AppSnackbar.info(
                context,
                next == ThemeMode.dark
                    ? 'Tema gelap diaktifkan'
                    : 'Tema terang diaktifkan',
              );
            },
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListenableBuilder(
        listenable: _submitCommand,
        builder: (context, _) {
          final isSubmitting = _submitCommand.isRunning;
          final error = _submitCommand.error;

          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            Icons.qr_code_2_rounded,
                            size: 38,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        header: true,
                        child: Text(
                          'ReviewCard',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isRegister
                            ? 'Buat akun untuk menyimpan dan menyinkronkan kartu QR bisnis kamu.'
                            : 'Masuk untuk mengakses kartu QR Google Review kamu.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 22),
                      SegmentedButton<_AuthMode>(
                        key: const ValueKey('auth_mode_toggle'),
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: _AuthMode.login,
                            label: Text('Masuk'),
                            icon: Icon(Icons.login_rounded, size: 18),
                          ),
                          ButtonSegment(
                            value: _AuthMode.register,
                            label: Text('Daftar'),
                            icon: Icon(
                              Icons.person_add_alt_1_rounded,
                              size: 18,
                            ),
                          ),
                        ],
                        selected: {_mode},
                        onSelectionChanged: isSubmitting
                            ? null
                            : (selection) {
                                _submitCommand.clearError();
                                setState(() => _mode = selection.first);
                              },
                      ),
                      const SizedBox(height: 20),
                      if (isRegister) ...[
                        TextFormField(
                          key: const ValueKey('auth_name_input'),
                          controller: _nameController,
                          enabled: !isSubmitting,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Nama Lengkap',
                            hintText: 'Contoh: Budi Santoso',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          validator: (value) {
                            if (!isRegister) return null;
                            if (value == null || value.trim().length < 2) {
                              return 'Nama minimal 2 karakter.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextFormField(
                        key: const ValueKey('auth_email_input'),
                        controller: _emailController,
                        enabled: !isSubmitting,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          hintText: 'nama@bisnis.com',
                          prefixIcon: Icon(Icons.mail_outline_rounded),
                        ),
                        validator: (value) {
                          if (!MapsUrlParser.isValidEmail(value ?? '')) {
                            return 'Masukkan alamat email yang valid.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const ValueKey('auth_password_input'),
                        controller: _passwordController,
                        enabled: !isSubmitting,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) {
                          if (!isSubmitting) unawaited(_submit());
                        },
                        decoration: InputDecoration(
                          labelText: 'Password',
                          hintText: isRegister
                              ? 'Minimal 8 karakter'
                              : '••••••••',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Tampilkan password'
                                : 'Sembunyikan password',
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Password wajib diisi.';
                          }
                          if (isRegister && value.length < 8) {
                            return 'Password minimal 8 karakter.';
                          }
                          return null;
                        },
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 16),
                        ErrorBanner(
                          error: error,
                          onRetry: isSubmitting ? null : _submit,
                        ),
                      ],
                      const SizedBox(height: 22),
                      FilledButton(
                        key: const ValueKey('auth_submit_button'),
                        onPressed: isSubmitting ? null : _submit,
                        child: isSubmitting
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Flexible(
                                    child: Text(
                                      isRegister
                                          ? 'Mendaftarkan...'
                                          : 'Masuk...',
                                    ),
                                  ),
                                ],
                              )
                            : Text(isRegister ? 'Daftar & Masuk' : 'Masuk'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
