import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../core/store.dart';
import '../ui/liquid_theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.store});
  final ResearchStore store;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final email = TextEditingController(),
      password = TextEditingController(),
      name = TextEditingController();
  bool registering = false, busy = false, hidden = true;
  String? message;
  bool success = false;
  ResearchStore get s => widget.store;
  String get callback =>
      kIsWeb ? Uri.base.origin : 'kz.rhizon://login-callback';
  Future<void> submit({bool reset = false}) async {
    if (!s.configured) {
      setState(() {
        success = false;
        message = s.t(
          'Подключите Supabase в настройках сборки. Пока доступен Demo Mode.',
          'Configure Supabase to sign in. Demo Mode is available.',
        );
      });
      return;
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.text.trim()) ||
        (!reset && password.text.length < 8) ||
        (!reset && registering && name.text.trim().isEmpty)) {
      setState(() {
        success = false;
        message = s.t(
          'Укажите корректный email, имя и пароль от 8 символов.',
          'Enter a valid email, name and a password of at least 8 characters.',
        );
      });
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      message = null;
      success = false;
    });
    try {
      if (reset) {
        await s.cloud.auth.resetPasswordForEmail(
          email.text.trim(),
          redirectTo: callback,
        );
        message = s.t(
          'Письмо для восстановления отправлено. Проверьте почту.',
          'Password reset email sent. Check your inbox.',
        );
      } else if (registering) {
        await s.cloud.auth.signUp(
          email: email.text.trim(),
          password: password.text,
          data: {'full_name': name.text.trim()},
          emailRedirectTo: callback,
        );
        message = s.t(
          'Кабинет создан. Подтвердите email по ссылке в письме.',
          'Account created. Confirm your email using the link in your inbox.',
        );
      } else {
        await s.cloud.auth.signInWithPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }
      success = true;
    } catch (e) {
      message = e.toString();
      success = false;
    }
    if (mounted) {
      setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  void toggle() {
    setState(() {
      registering = !registering;
      message = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;
    return Scaffold(
      body: PortalBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 20 : 40,
                  vertical: 18,
                ),
                child: Row(
                  children: [
                    BrandMark(compact: compact),
                    const Spacer(),
                    TextButton(
                      onPressed: busy ? null : toggle,
                      child: Text(
                        s.t(
                          registering ? 'Войти' : 'Создать аккаунт',
                          registering ? 'Sign in' : 'Create account',
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => s.settings(en: !s.english),
                      child: Text(s.english ? 'RU' : 'EN'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 410),
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Container(
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF101C24),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0x40528183),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.eco_outlined,
                                  color: mint,
                                  size: 34,
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              s.t(
                                registering
                                    ? 'Начните исследование.'
                                    : 'С возвращением.',
                                registering
                                    ? 'Begin your research.'
                                    : 'Welcome back.',
                              ),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: compact ? 31 : 35,
                                fontWeight: FontWeight.w700,
                                height: 1.2,
                                letterSpacing: -.8,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              s.t(
                                registering
                                    ? 'Создайте личное пространство для изучения корней.'
                                    : 'Ваше исследование продолжается.',
                                registering
                                    ? 'Create your personal space for root research.'
                                    : 'Your research continues here.',
                              ),
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: quiet, height: 1.6),
                            ),
                            const SizedBox(height: 34),
                            if (registering) ...[
                              field(
                                name,
                                s.t('Имя исследователя', 'Researcher name'),
                                Icons.person_outline,
                                hints: const [AutofillHints.name],
                              ),
                              const SizedBox(height: 14),
                            ],
                            field(
                              email,
                              s.t('Адрес электронной почты', 'Email address'),
                              Icons.mail_outline,
                              hints: const [AutofillHints.email],
                              emailInput: true,
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: password,
                              obscureText: hidden,
                              autofillHints: [
                                registering
                                    ? AutofillHints.newPassword
                                    : AutofillHints.password,
                              ],
                              decoration: InputDecoration(
                                labelText: s.t('Пароль', 'Password'),
                                prefixIcon: const Icon(
                                  Icons.lock_outline,
                                  size: 20,
                                ),
                                suffixIcon: IconButton(
                                  tooltip: s.t(
                                    hidden
                                        ? 'Показать пароль'
                                        : 'Скрыть пароль',
                                    hidden ? 'Show password' : 'Hide password',
                                  ),
                                  icon: Icon(
                                    hidden
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      setState(() => hidden = !hidden),
                                ),
                              ),
                              onSubmitted: (_) => submit(),
                            ),
                            if (!registering)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: busy
                                      ? null
                                      : () => submit(reset: true),
                                  child: Text(
                                    s.t('Забыли пароль?', 'Forgot password?'),
                                    style: const TextStyle(
                                      color: quiet,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            if (message != null)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                child: Text(
                                  message!,
                                  style: TextStyle(
                                    color: success
                                        ? mint
                                        : const Color(0xFFFFB4AB),
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: busy ? null : submit,
                              child: busy
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          s.t(
                                            registering
                                                ? 'Создать кабинет'
                                                : 'Войти',
                                            registering
                                                ? 'Create workspace'
                                                : 'Sign in',
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        const Icon(
                                          Icons.arrow_forward,
                                          size: 18,
                                        ),
                                      ],
                                    ),
                            ),
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                const Expanded(
                                  child: Divider(color: Color(0x30FFFFFF)),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                  child: Text(
                                    s.t(
                                      'или познакомьтесь с RHIZON',
                                      'or explore RHIZON',
                                    ),
                                    style: const TextStyle(
                                      color: quiet,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const Expanded(
                                  child: Divider(color: Color(0x30FFFFFF)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            OutlinedButton.icon(
                              onPressed: s.enterDemo,
                              icon: const Icon(
                                Icons.science_outlined,
                                size: 19,
                              ),
                              label: Text(
                                s.t('Открыть Demo Mode', 'Explore Demo Mode'),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              s.t(
                                'Ваши наблюдения. Ваши открытия.',
                                'Your observations. Your discoveries.',
                              ),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFF8199A6),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 18),
                child: Text(
                  s.t(
                    'RHIZON · Интеллектуальная платформа исследования корней',
                    'RHIZON · Root Intelligence Platform',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF8199A6),
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget field(
    TextEditingController controller,
    String label,
    IconData icon, {
    List<String>? hints,
    bool emailInput = false,
  }) => TextField(
    controller: controller,
    autofillHints: hints,
    keyboardType: emailInput ? TextInputType.emailAddress : TextInputType.name,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
    ),
  );
}
