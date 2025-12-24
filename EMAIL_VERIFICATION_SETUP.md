# Configuración de Email Verification con SMTP

## 📋 Pasos para Configurar

### 1. Instalar Dependencias

```bash
cd /Users/marcoanotino/Development/projects/campus_events
flutter pub get
```

### 2. Configurar Gmail App Password

#### a. Habilitar Verificación en 2 Pasos
1. Ve a tu cuenta de Google: https://myaccount.google.com/security
2. Busca "Verificación en 2 pasos"
3. Actívala si no está activada

#### b. Crear App Password
1. Ve a: https://myaccount.google.com/apppasswords
2. Dale click en "Crear contraseña de aplicación"
3. Nombre: `CampusEvents` o `Campus Events Verification`
4. Copia la contraseña generada (16 caracteres)

### 3. Actualizar Credenciales SMTP

Edita el archivo: `lib/config/email_config.dart`

Busca estas líneas y actualiza con tus datos:

```dart
// Línea 13 - Tu email de Gmail
static const String username = 'your-email@gmail.com';  // ← CAMBIAR

// Línea 14 - Tu App Password (16 caracteres sin espacios)
static const String password = 'your-app-password';      // ← CAMBIAR

// Línea 17 - Tu email en el formato "From"
static const String fromEmail = 'CampusEvents <your-email@gmail.com>'; // ← CAMBIAR
```

**Ejemplo:**
```dart
static const String username = 'campus.events.demo@gmail.com';
static const String password = 'abcdwxyz12345678';
static const String fromEmail = 'CampusEvents <campus.events.demo@gmail.com>';
```

### 4. Probar la Aplicación

```bash
# Ejecutar en modo debug
flutter run

# O para ver logs detallados
flutter run -v
```

### 5. Flujo de Prueba

1. **Registrar nuevo usuario** con email institucional válido
2. **Verificar consola** - debe aparecer:
   ```
   🔐 Código de verificación generado para user@example.com: 123456
   ⏰ Expira en: 2024-XX-XX XX:XX:XX
   📧 Email enviado exitosamente...
   ```
3. **Revisar email** - debe llegar en ~1-2 minutos
4. **Ingresar código** en la app
5. **Verificar redirección** a pantalla de selección de escuela

## 🔍 Debugging

### Ver códigos en Firestore Console

1. Ve a: https://console.firebase.google.com
2. Navega a tu proyecto
3. Firestore Database → `verification_codes` collection
4. Busca documento con tu UID
5. Ver campo `code`

### Revisar logs en Flutter

```bash
# En la terminal donde corre flutter run, busca:
🔐 Código de verificación generado...
📧 Email enviado exitosamente...
```

### Problemas comunes

**❌ Email no llega:**
- Verificar credenciales en `email_config.dart`
- Verificar que App Password está bien copiada (sin espacios)
- Revisar carpeta de spam
- Verificar logs en consola

**❌ Código expirado:**
- Los códigos expiran en 10 minutos
- Click en "Reenviar código" para generar uno nuevo

**❌ Código incorrecto:**
- Verificar que el código tenga 6 dígitos
- Copiar exactamente del email (sin espacios)
- Ver código en Firestore Console como alternativa

## 📧 Límites de Gmail

- **Gratis**: ~500 emails/día
- **Google Workspace**: ~2000 emails/día

Para Campus Events, estos límites son más que suficientes.

## 🔒 Seguridad

### Recomendaciones actuales:
- ✅ Usar App Password (no contraseña principal)
- ✅ Código expira en 10 minutos
- ✅ Código se marca como usado después de verificación

### Mejoras futuras (opcional):
- Migrar credenciales a Firebase Remote Config
- Usar variables de entorno con --dart-define
- Agregar rate limiting en Firestore Security Rules

## ✅ Checklist Final

- [ ] `flutter pub get` ejecutado exitosamente
- [ ] App Password generada en Google
- [ ] `email_config.dart` actualizado con credenciales
- [ ] App corriendo sin errores
- [ ] Registro de prueba completado
- [ ] Email recibido con código
- [ ] Verificación exitosa
- [ ] Redirección a select-school funcionando

## 🆘 Ayuda

Si tienes problemas:
1. Revisa los logs en la consola
2. Verifica Firebase Console para ver los códigos
3. Asegúrate que el email es institucional (UNAM/IPN/UAM)
4. Verifica que Firebase está configurado correctamente
