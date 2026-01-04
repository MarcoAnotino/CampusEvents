# ✅ Configuración de Flutter Completada

## Cambios Realizados

### Android (/android/app/src/main/AndroidManifest.xml)

✅ **Permisos agregados**:

- `POST_NOTIFICATIONS` - Para Android 13+
- `VIBRATE` - Para vibración en notificaciones
- `RECEIVE_BOOT_COMPLETED` - Para notificaciones persistentes
- `INTERNET` - Para conexión FCM

✅ **Metadata FCM**:

- Canal de notificación por defecto: `campus_events_notifications`

### iOS (/ios/Runner/Info.plist)

✅ **Background Modes**:

- `fetch` - Para actualizaciones en background
- `remote-notification` - Para notificaciones push

## Siguiente Paso Requerido

**IMPORTANTE**: Debes ejecutar manualmente (hubo error de permisos en mi terminal):

```bash
cd /Users/marcoanotino/Development/projects/campus_events
flutter pub get
```

Este comando instalará las nuevas dependencias:

- `flutter_local_notifications: ^18.0.1`
- `permission_handler: ^11.3.1`

## Después de `flutter pub get`

Puedes compilar y probar la app:

```bash
# Dispositivo Android
flutter run

# O específicamente
flutter run -d <device-id>
```

**RECUERDA**: FCM solo funciona en **dispositivos reales**, no en emuladores.

## Verificación

Cuando ejecutes la app y hagas login, verifica en Firestore que:

1. `users/{uid}/fcmTokens` - Debe tener al menos un token
2. `users/{uid}/notificationPrefs` - Debe existir con valores por defecto

## Próximos Pasos

1. ✅ Ejecutar `flutter pub get`
2. ✅ Compilar app en dispositivo real
3. ✅ Login y verificar tokens en Firestore
4. ✅ Probar casos de prueba de `TESTING.md`

---

**Estado**: Configuración Android e iOS completada  
**Pendiente**: Instalación de dependencias Flutter (manual)
