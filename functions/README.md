# Módulo de Notificaciones - Campus Events

Sistema completo de notificaciones push usando Firebase Cloud Messaging (FCM) y Cloud Functions.

## 🎯 Requisitos Implementados

- ✅ **RF-010**: Confirmación al registrarse a evento
- ✅ **RF-014**: Notificar cambios en eventos (fecha/hora/lugar/cancelación)
- ✅ **RF-015**: Recordatorios automáticos (24h, 12h, 1h, 30min)
- ✅ **RF-016**: Notificar al organizador por nuevos registros
- ✅ **RF-017**: Preferencias de notificación personalizables

## 📦 Archivos Importantes

### Backend (Cloud Functions)

- `functions/src/index.ts` - Punto de entrada
- `functions/src/functions/` - 3 Cloud Functions
- `functions/src/utils/fcm.ts` - Utilidades compartidas

### Frontend (Flutter)

- `lib/models/notification_preferences_model.dart` - Modelo de preferencias
- `lib/services/notification_service.dart` - Servicio FCM
- `lib/screens/settings/notification_preferences_screen.dart` - UI preferencias

### Documentación

- `INTEGRATION_GUIDE.md` - Guía completa de integración
- `TESTING.md` - Casos de prueba detallados
- `walkthrough.md` - Resumen de implementación

## 🚀 Quick Start

### 1. Configurar Cloud Functions

```bash
cd functions
npm install
npm run build
firebase deploy --only functions
```

### 2. Configurar Flutter

```bash
flutter pub get
```

### 3. Configurar Permisos

**Android**: Ver `INTEGRATION_GUIDE.md` sección 2.2
**iOS**: Ver `INTEGRATION_GUIDE.md` sección 2.3

### 4. Probar

Ver `TESTING.md` para casos de prueba detallados.

## 📚 Documentación Completa

Lee [INTEGRATION_GUIDE.md](./INTEGRATION_GUIDE.md) para instrucciones paso a paso.

## ⚠️ Importante

- FCM **solo funciona en dispositivos reales**, no en emuladores
- Necesitas desplegar Cloud Functions antes de probar
- Configura Cloud Scheduler para recordatorios automáticos

## 🔐 Seguridad

Las reglas de Firestore están documentadas en `INTEGRATION_GUIDE.md` sección 3.

## 📞 Soporte

Para problemas, ver sección "Troubleshooting" en `INTEGRATION_GUIDE.md` y `TESTING.md`.

---

**Estado**: ✅ Implementación completa  
**Última actualización**: 2025-12-24
