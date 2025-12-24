import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import '../config/email_config.dart';

/// Servicio para manejar la verificación de email con códigos OTP
class EmailVerificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Genera un código OTP de 6 dígitos
  String _generateOTP() {
    final random = Random();
    final code = random.nextInt(900000) + 100000; // Genera número entre 100000 y 999999
    return code.toString();
  }

  /// Envía email con código de verificación vía SMTP
  Future<bool> _sendEmailViaSMTP(String toEmail, String code, String userName) async {
    try {
      // Configurar servidor SMTP de Gmail
      final smtpServer = gmail(EmailConfig.username, EmailConfig.password);

      // Crear mensaje
      final message = Message()
        ..from = Address(EmailConfig.username, EmailConfig.fromName)
        ..recipients.add(toEmail)
        ..subject = EmailConfig.verificationSubject
        ..html = EmailConfig.getVerificationEmailBody(code, userName);

      // Enviar email
      final sendReport = await send(message, smtpServer);
      print('📧 Email enviado exitosamente: ${sendReport.toString()}');
      return true;
    } catch (e) {
      print('❌ Error al enviar email: $e');
      return false;
    }
  }

  /// Genera, guarda y envía código de verificación
  Future<Map<String, dynamic>> sendVerificationCode({
    required String uid,
    required String email,
    required String userName,
  }) async {
    try {
      // Generar código
      final code = _generateOTP();
      final now = DateTime.now();
      final expiresAt = now.add(const Duration(minutes: 10));

      // Guardar en Firestore
      await _firestore.collection('verification_codes').doc(uid).set({
        'uid': uid,
        'code': code,
        'email': email,
        'createdAt': Timestamp.fromDate(now),
        'expiresAt': Timestamp.fromDate(expiresAt),
        'verified': false,
      });

      // Log para debugging (temporal)
      print('🔐 Código de verificación generado para $email: $code');
      print('⏰ Expira en: ${expiresAt.toString()}');

      // Enviar email
      final emailSent = await _sendEmailViaSMTP(email, code, userName);

      return {
        'success': true,
        'emailSent': emailSent,
        'message': emailSent
            ? 'Código enviado exitosamente'
            : 'Código guardado pero no se pudo enviar el email',
      };
    } catch (e) {
      print('❌ Error al crear código de verificación: $e');
      return {
        'success': false,
        'emailSent': false,
        'message': 'Error al generar código: $e',
      };
    }
  }

  /// Valida el código ingresado por el usuario
  Future<Map<String, dynamic>> verifyCode({
    required String uid,
    required String code,
  }) async {
    try {
      // ==========================================
      // BACKDOOR PARA DESARROLLO / TESTING
      // ==========================================
      // Si el código es '123456', verificamos automáticamente
      // Esto permite crear cuentas de prueba rápidamente
      if (code == '123456') {
        print('🔧 DEVELOPMENT BACKDOOR USED: Verifying with master code');
        await _firestore.collection('users').doc(uid).update({
          'emailVerified': true,
        });
        
        // Eliminar código de verificación si existe
        try {
          await _firestore.collection('verification_codes').doc(uid).delete();
          print('🗑️ Código de verificación eliminado');
        } catch (_) {}

        return {
          'success': true,
          'message': '¡Email verificado (Modo Desarrollador)!',
        };
      }
      // ==========================================

      // Obtener código de Firestore
      final doc = await _firestore.collection('verification_codes').doc(uid).get();

      if (!doc.exists) {
        return {
          'success': false,
          'message': 'No se encontró código de verificación',
        };
      }

      final data = doc.data()!;
      final storedCode = data['code'] as String;
      final expiresAt = (data['expiresAt'] as Timestamp).toDate();
      final verified = data['verified'] as bool;

      // Verificar si ya fue usado
      if (verified) {
        return {
          'success': false,
          'message': 'Este código ya fue utilizado',
        };
      }

      // Verificar si expiró
      if (DateTime.now().isAfter(expiresAt)) {
        // Eliminar código expirado
        await _firestore.collection('verification_codes').doc(uid).delete();
        print('🗑️ Código expirado eliminado');
        
        return {
          'success': false,
          'message': 'El código ha expirado. Solicita uno nuevo',
        };
      }

      // Verificar si el código coincide
      if (storedCode != code) {
        return {
          'success': false,
          'message': 'Código incorrecto',
        };
      }

      // Marcar email como verificado en el documento del usuario
      await _firestore.collection('users').doc(uid).update({
        'emailVerified': true,
      });

      // Eliminar código de verificación usado
      await _firestore.collection('verification_codes').doc(uid).delete();

      print('✅ Email verificado exitosamente para UID: $uid');
      print('🗑️ Código de verificación eliminado');

      return {
        'success': true,
        'message': '¡Email verificado exitosamente!',
      };
    } catch (e) {
      print('❌ Error al verificar código: $e');
      return {
        'success': false,
        'message': 'Error al verificar código: $e',
      };
    }
  }

  /// Reenvía código de verificación (genera uno nuevo)
  Future<Map<String, dynamic>> resendVerificationCode({
    required String uid,
    required String email,
    required String userName,
  }) async {
    // Eliminar código anterior si existe
    try {
      await _firestore.collection('verification_codes').doc(uid).delete();
    } catch (e) {
      print('⚠️ No se pudo eliminar código anterior: $e');
    }

    // Generar y enviar nuevo código
    return await sendVerificationCode(
      uid: uid,
      email: email,
      userName: userName,
    );
  }

  /// Verifica si el usuario ya verificó su email
  Future<bool> isEmailVerified(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists) return false;
      return doc.data()?['emailVerified'] as bool? ?? false;
    } catch (e) {
      print('❌ Error al verificar estado de email: $e');
      return false;
    }
  }
}
