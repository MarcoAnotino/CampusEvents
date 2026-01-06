# Configuración de Email SMTP para Cloud Functions

Este documento explica la configuración de correos electrónicos en Cloud Functions.

## 📧 Configuración Actual

Las credenciales SMTP están en el archivo `src/config/email_config.ts`, que usa **las mismas credenciales** que `lib/config/email_config.dart`.

**El archivo `email_config.ts` está en `.gitignore` por seguridad.**

## ⚙️ Actualizar Credenciales

Si necesitas cambiar el email o password, edita **ambos archivos**:

1. `lib/config/email_config.dart`
2. `functions/src/config/email_config.ts`

Asegúrate que los valores sean **idénticos** en ambos archivos:

- `username` / `EmailConfig.username`
- `password` / `EmailConfig.password`

## 🚀 Desplegar las funciones

```bash
cd functions
npm run build
firebase deploy --only functions
```

## 🔐 Obtener App Password de Gmail

Si no tienes un App Password de Gmail:

1. **Habilitar verificación en 2 pasos**:

   - Ve a https://myaccount.google.com/security
   - Activa "Verificación en 2 pasos"

2. **Crear App Password**:

   - Ve a https://myaccount.google.com/apppasswords
   - Crea una nueva contraseña de aplicación
   - Nombre sugerido: "Campus Events Functions"
   - Copia la contraseña de 16 caracteres (sin espacios)

3. **Usar en Firebase**:
   ```bash
   firebase functions:config:set \
     gmail.email="tu-email@gmail.com" \
     gmail.password="abc def hij klm nopq" # Sin espacios: abcdefhijklmnopq
   ```

## ✅ Probar el envío de correos

### Aprobar un organizador

1. Registrar un organizador nuevo
2. Como admin, ir a "Organizadores pendientes"
3. Aprobar al organizador
4. **Verificar**:
   - El organizador debería recibir un correo electrónico en ~1-2 minutos
   - Revisar logs en Firebase Console > Functions > Logs

### Ver logs

```bash
# Ver logs en tiempo real
firebase functions:log --only onUserStatusChanged

# O en Firebase Console
# https://console.firebase.google.com/project/{tu-proyecto}/functions/logs
```

Busca mensajes como:

```
✅ Correo de aprobación enviado a email@example.com
📧 Email enviado exitosamente a email@example.com: <message-id>
```

## 🐛 Troubleshooting

### ❌ Error: Gmail credentials not configured

**Problema**: Las credenciales no están configuradas

**Solución**:

```bash
# Verificar que están configuradas
firebase functions:config:get

# Si no aparecen, configurarlas
firebase functions:config:set gmail.email="..." gmail.password="..."

# Re-desplegar
firebase deploy --only functions
```

### ❌ Email no llega

**Posibles causas**:

1. App Password incorrecta
2. Email en carpeta de spam
3. Límite diario de Gmail alcanzado (500/día)

**Solución**:

```bash
# Ver logs detallados
firebase functions:log --only onUserStatusChanged
```

### ❌ Error de autenticación SMTP

**Problema**: Credenciales incorrectas

**Solución**:

1. Regenerar App Password en Google
2. Actualizar en Firebase:
   ```bash
   firebase functions:config:set gmail.password="nueva-password"
   firebase deploy --only functions
   ```

## 📊 Límites de Gmail

- **Gmail gratuito**: ~500 emails/día
- **Google Workspace**: ~2000 emails/día

Para Campus Events, estos límites son suficientes.

## 🔄 Migración desde colección `mail`

La versión anterior usaba una colección de Firestore llamada `mail`. Ahora usamos SMTP directamente, lo cual es:

✅ **Más rápido** - El correo se envía inmediatamente
✅ **Más confiable** - No depende de extensiones de terceros  
✅ **Más simple** - Misma configuración que el resto de la app

## 📝 Notas importantes

1. **Mismo email**: Usa el mismo email que configuraste en `lib/config/email_config.dart`
2. **Mismo App Password**: Puedes usar el mismo App Password
3. **Seguridad**: Las credenciales se almacenan seguras en Firebase y no se muestran en logs
4. **Producción**: En producción, considera usar SendGrid o similares para mayor escalabilidad

## ✅ Checklist de configuración

- [ ] App Password generada en Google
- [ ] Credenciales configuradas con `firebase functions:config:set`
- [ ] Configuración verificada con `firebase functions:config:get`
- [ ] Funciones desplegadas con `firebase deploy --only functions`
- [ ] Prueba de aprobación de organizador realizada
- [ ] Correo recibido exitosamente
- [ ] Logs verificados sin errores
