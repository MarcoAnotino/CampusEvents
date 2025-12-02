import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import '../../providers/auth_provider.dart';
import '../../utils/institution_utils.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({Key? key}) : super(key: key);

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthProvider>().clearError();
    });
  }

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _nameController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String _selectedRole = 'estudiante';
  String? _detectedInstitution;
  bool _isInstitutional = false;

  // ========= NOMBRE =========
  bool _isNameValid() => _nameController.text.trim().isNotEmpty;

  // ========= CONTRASEÑA =========
  bool _hasMinLength() => _passwordController.text.length >= 8;

  bool _hasLetter() =>
      RegExp(r'[A-Za-zÁÉÍÓÚáéíóúÑñ]').hasMatch(_passwordController.text);

  bool _hasNumber() => RegExp(r'\d').hasMatch(_passwordController.text);

  bool _hasSpecial() => RegExp(r'[^A-Za-z0-9]').hasMatch(_passwordController.text);


  bool _isPasswordValid() {
    return _hasMinLength() && _hasLetter() && _hasNumber() && _hasSpecial();
  }

  bool _doPasswordsMatch() {
    return _passwordController.text == _confirmPasswordController.text;
  }

  void _updateInstitution(String email) {
    final inst = detectInstitution(email.trim());
    setState(() {
      _detectedInstitution = inst == 'OTRA' ? null : inst;
      _isInstitutional = isInstitutionalEmail(email.trim());
    });
  }

  Widget _buildRuleRow(String text, bool met) {
    return Row(
      children: [
        Icon(
          met ? Icons.check_circle : Icons.cancel,
          size: 16,
          color: met ? Colors.green : Colors.red,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: met ? Colors.green : Colors.red,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final nameNotEmpty = _nameController.text.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Crear Cuenta'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Únete a CampusEvents',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Completa tu información para registrarte',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 30),

                // ===== NOMBRE =====
                TextField(
                  controller: _nameController,
                  onChanged: (_) => setState(() {}),
                  textCapitalization: TextCapitalization.words,
                  inputFormatters: [
                    // Solo letras (incluyendo acentos) y espacios
                    FilteringTextInputFormatter.allow(
                      RegExp(r"[A-Za-zÁÉÍÓÚáéíóúÑñ\s]"),
                    ),
                  ],
                  decoration: InputDecoration(
                    labelText: 'Nombre Completo',
                    hintText: 'Juan Pérez',
                    prefixIcon: const Icon(Icons.person_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Colors.grey.shade300,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (nameNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: _buildRuleRow(
                      'El nombre no debe contener números',
                      _isNameValid(),
                    ),
                  ),

                const SizedBox(height: 16),

                // ===== EMAIL =====
                TextField(
                  controller: _emailController,
                  onChanged: (value) {
                    _updateInstitution(value);
                    context.read<AuthProvider>().clearError();
                  },
                  decoration: InputDecoration(
                    labelText: 'Email Institucional',
                    hintText: 'juan@escuela.edu.mx',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Colors.grey.shade300,
                      ),
                    ),
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 8),
                if (_emailController.text.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Row(
                      children: [
                        Icon(
                          _isInstitutional
                              ? Icons.check_circle
                              : Icons.cancel,
                          size: 16,
                          color:
                          _isInstitutional ? Colors.green : Colors.red,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _isInstitutional
                                ? 'Correo institucional válido (${_detectedInstitution})'
                                : 'Solo se permiten correos institucionales UNAM, IPN o UAM',
                            style: TextStyle(
                              fontSize: 12,
                              color: _isInstitutional
                                  ? Colors.green
                                  : Colors.red,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 16),

                // ===== ROL =====
                DropdownButtonFormField<String>(
                  value: _selectedRole,
                  decoration: InputDecoration(
                    labelText: 'Tipo de Usuario',
                    prefixIcon: const Icon(Icons.assignment_ind_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Colors.grey.shade300,
                      ),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'estudiante',
                      child: Text('Estudiante'),
                    ),
                    DropdownMenuItem(
                      value: 'organizador',
                      child: Text('Organizador de Eventos'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedRole = value;
                      });
                    }
                  },
                ),

                const SizedBox(height: 16),

                // ===== CONTRASEÑA =====
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    hintText: '••••••••',
                    prefixIcon: const Icon(Icons.lock_outlined),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Colors.grey.shade300,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Reglas de contraseña (checklist)
                if (_passwordController.text.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildRuleRow(
                          'Mínimo 8 caracteres',
                          _hasMinLength(),
                        ),
                        const SizedBox(height: 4),
                        _buildRuleRow(
                          'Debe incluir al menos una letra',
                          _hasLetter(),
                        ),
                        const SizedBox(height: 4),
                        _buildRuleRow(
                          'Debe incluir al menos un número',
                          _hasNumber(),
                        ),
                        const SizedBox(height: 4),
                        _buildRuleRow(
                          'Debe incluir al menos un símbolo especial',
                          _hasSpecial(),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 16),

                // ===== CONFIRMAR CONTRASEÑA =====
                TextField(
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirmPassword,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Confirmar Contraseña',
                    hintText: '••••••••',
                    prefixIcon: const Icon(Icons.lock_outlined),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscureConfirmPassword =
                          !_obscureConfirmPassword;
                        });
                      },
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Colors.grey.shade300,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                if (_confirmPasswordController.text.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Row(
                      children: [
                        Icon(
                          _doPasswordsMatch()
                              ? Icons.check_circle
                              : Icons.cancel,
                          size: 16,
                          color: _doPasswordsMatch()
                              ? Colors.green
                              : Colors.red,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Las contraseñas coinciden',
                          style: TextStyle(
                            fontSize: 12,
                            color: _doPasswordsMatch()
                                ? Colors.green
                                : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 30),

                // ===== BOTÓN REGISTRO =====
                Consumer<AuthProvider>(
                  builder: (context, authProvider, _) {
                    final canSubmit =
                        _isNameValid() &&
                            _isPasswordValid() &&
                            _doPasswordsMatch() &&
                            _emailController.text.isNotEmpty &&
                            _isInstitutional &&
                            !authProvider.isLoading;

                    return Column(
                      children: [
                        if (authProvider.errorMessage != null)
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.red.shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  color: Colors.red.shade700,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    authProvider.errorMessage!,
                                    style: TextStyle(
                                      color: Colors.red.shade700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (authProvider.errorMessage != null)
                          const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: !canSubmit
                                ? null
                                : () async {
                              final institucion =
                              detectInstitution(
                                _emailController.text.trim(),
                              );

                              final router = GoRouter.of(context);

                              final success =
                              await authProvider.register(
                                email:
                                _emailController.text.trim(),
                                password: _passwordController.text,
                                nombre: _nameController.text.trim(),
                                rol: _selectedRole,
                                institucion: institucion,
                              );

                              if (success && mounted) {
                                router.go('/select-school');
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue.shade700,
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(12),
                              ),
                            ),
                            child: authProvider.isLoading
                                ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                                : const Text(
                              'Crear Cuenta',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 16),

                // ===== LINK LOGIN =====
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('¿Ya tienes cuenta? '),
                    GestureDetector(
                      onTap: () {
                        context.pop();
                      },
                      child: Text(
                        'Inicia Sesión',
                        style: TextStyle(
                          color: Colors.blue.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _nameController.dispose();
    super.dispose();
  }
}
