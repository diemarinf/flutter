import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/session_provider.dart';
import '../theme.dart';

class ValidacionScreen extends StatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onSuccess;

  static const Color brandBlue = Color(0xFF003399);
  static const Color brandGreen = Color(0xFF008A4B);

  const ValidacionScreen({
    super.key,
    required this.onBack,
    required this.onSuccess,
  });

  @override
  State<ValidacionScreen> createState() => _ValidacionScreenState();
}

class _ValidacionScreenState extends State<ValidacionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _rutController = TextEditingController();
  final _birthdateController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _acceptedTerms = true;
  bool _obscurePassword = true;

  bool _isValidRut(String value) {
    final cleaned = value.replaceAll(RegExp(r'[^0-9kK]'), '').toUpperCase();
    if (cleaned.length < 2) return false;

    final body = cleaned.substring(0, cleaned.length - 1);
    final verifier = cleaned.substring(cleaned.length - 1);
    if (!RegExp(r'^\d+$').hasMatch(body)) return false;

    var sum = 0;
    var multiplier = 2;
    for (var index = body.length - 1; index >= 0; index--) {
      sum += int.parse(body[index]) * multiplier;
      multiplier = multiplier == 7 ? 2 : multiplier + 1;
    }

    final remainder = 11 - (sum % 11);
    final expected = remainder == 11
        ? '0'
        : remainder == 10
            ? 'K'
            : remainder.toString();
    return expected == verifier;
  }

  @override
  void dispose() {
    _rutController.dispose();
    _birthdateController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthdate() async {
    final initialDate = DateTime.tryParse(_birthdateController.text) ?? DateTime(1985, 5, 12);
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      helpText: 'Fecha de nacimiento',
    );

    if (picked == null) return;
    setState(() {
      _birthdateController.text =
          '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_acceptedTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debes aceptar los términos para continuar.'),
        ),
      );
      return;
    }

    final session = context.read<SessionProvider>();
    await session.login(
      rut: _rutController.text.trim(),
      birthdate: _birthdateController.text.trim(),
      password: _passwordController.text.trim(),
      phone: _phoneController.text.trim(),
    );

    if (!mounted) return;

    if (session.user != null) {
      widget.onSuccess();
    }
  }

  void _loginAsTestUser() {
    setState(() {
      _rutController.text = '15930807-3';
      _birthdateController.text = '1985-05-12';
      _passwordController.text = 'Password123!';
      _phoneController.text = '+56912345678';
    });
    _submit();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: session.loading ? null : widget.onBack,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
                    tooltip: 'Volver',
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: 56,
                  height: 56,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: ValidacionScreen.brandBlue.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.shield_outlined,
                    size: 30,
                    color: ValidacionScreen.brandBlue,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Validemos tu identidad',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Para ofrecerte una mejor experiencia, necesitamos validar tu identidad.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: PhColors.greyText,
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: session.loading ? null : () {
                      // Simulación de navegación a ClaveÚnica
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Redirigiendo a ClaveÚnica...')),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF003399),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.network(
                          'https://rsc.claveunica.gob.cl/logo-cu-blanco.png',
                          height: 24,
                          errorBuilder: (_, __, ___) => const Icon(Icons.lock_outline, size: 24),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'Ingresar con ClaveÚnica',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Row(
                  children: [
                    Expanded(child: Divider(color: Color(0xFFE5E7EB))),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'o ingresa tus datos',
                        style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
                      ),
                    ),
                    Expanded(child: Divider(color: Color(0xFFE5E7EB))),
                  ],
                ),
                const SizedBox(height: 20),
                _LabeledField(
                  label: 'RUT',
                  child: TextFormField(
                    controller: _rutController,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      hintText: '12.345.678-5',
                      hintStyle: TextStyle(color: Colors.grey.shade500),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      focusedBorder: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                        borderSide: BorderSide(color: ValidacionScreen.brandBlue),
                      ),
                    ),
                    validator: (value) {
                      final v = value?.trim() ?? '';
                      if (v.isEmpty) return 'El RUT es obligatorio';
                      if (!_isValidRut(v)) return 'El RUT no es válido';
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: 'Fecha de nacimiento',
                  child: GestureDetector(
                    onTap: session.loading ? null : _pickBirthdate,
                    child: AbsorbPointer(
                      child: TextFormField(
                        controller: _birthdateController,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                          ),
                          focusedBorder: const OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                            borderSide: BorderSide(color: ValidacionScreen.brandBlue),
                          ),
                          suffixIcon: const Icon(Icons.calendar_month_outlined, color: Color(0xFF9CA3AF)),
                        ),
                        validator: (value) {
                          final v = value?.trim() ?? '';
                          if (v.isEmpty) return 'La fecha de nacimiento es obligatoria';
                          return null;
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: 'Contraseña (Opcional)',
                  child: TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      hintText: '••••••••',
                      hintStyle: TextStyle(color: Colors.grey.shade500),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      focusedBorder: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                        borderSide: BorderSide(color: ValidacionScreen.brandBlue),
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: const Color(0xFF9CA3AF),
                        ),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: 'Número de teléfono',
                  child: TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      focusedBorder: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                        borderSide: BorderSide(color: ValidacionScreen.brandBlue),
                      ),
                    ),
                    onFieldSubmitted: (_) {
                      if (!session.loading) {
                        _submit();
                      }
                    },
                    validator: (value) {
                      final v = value?.trim() ?? '';
                      if (v.isEmpty) return 'El número de teléfono es obligatorio';
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 18),
                InkWell(
                  onTap: () => setState(() => _acceptedTerms = !_acceptedTerms),
                  borderRadius: BorderRadius.circular(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        margin: const EdgeInsets.only(top: 2),
                        decoration: BoxDecoration(
                          color: _acceptedTerms ? ValidacionScreen.brandGreen : Colors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: _acceptedTerms ? ValidacionScreen.brandGreen : const Color(0xFFD1D5DB),
                          ),
                        ),
                        child: _acceptedTerms
                            ? const Icon(Icons.check, size: 14, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text.rich(
                          TextSpan(
                            text: 'Acepto los ',
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.45,
                              color: Color(0xFF4B5563),
                            ),
                            children: [
                              TextSpan(
                                text: 'Términos y Condiciones',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: ValidacionScreen.brandBlue,
                                ),
                              ),
                              TextSpan(text: ' y la '),
                              TextSpan(
                                text: 'Política de Privacidad',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: ValidacionScreen.brandBlue,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: session.loading ? null : _loginAsTestUser,
                  icon: const Icon(Icons.person_search_outlined),
                  label: const Text('Ingresar como Vecino de Prueba'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ValidacionScreen.brandBlue,
                    side: const BorderSide(color: ValidacionScreen.brandBlue),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
                const SizedBox(height: 16),
                if (session.error != null && session.error!.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: PhColors.red.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: PhColors.red.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      session.error!,
                      style: const TextStyle(
                        color: PhColors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: session.loading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ValidacionScreen.brandGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: session.loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Continuar',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: session.loading ? null : _submit,
                  child: const Text.rich(
                    TextSpan(
                      text: '¿Ya tienes cuenta? ',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                      children: [
                        TextSpan(
                          text: 'Inicia sesión',
                          style: TextStyle(
                            color: ValidacionScreen.brandGreen,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'La validación real de identidad y estado de tarjeta la hace el backend al iniciar sesión.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.child,
  });

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Color(0xFF374151),
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}
