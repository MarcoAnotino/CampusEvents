# Guía de Desarrollo: Verificación de Cuentas

Para facilitar el desarrollo sin necesidad de enviar emails reales constantemente, tienes dos opciones:

## 1. Código Maestro (Recomendado) 🚀

He implementado un "código maestro" o backdoor para desarrollo.

**Instrucciones:**
1. Regístrate normalmente en la app con cualquier email (ej: `test1@unam.mx`)
2. Cuando llegue a la pantalla de verificación, ingresa el código:
   
   👉 **123456**

3. ¡Listo! La cuenta se verifica automáticamente sin checar Firestore ni emails.

## 2. Verificación Manual desde Firebase

Si prefieres hacerlo manualmente desde la consola:

1. Ve a [Firebase Console](https://console.firebase.google.com)
2. Entra a **Firestore Database**
3. Entra a la colección **users**
4. Busca el documento del usuario (por su UID)
5. Busca el campo `emailVerified` (estará en `false`)
6. Cámbialo a `true`
7. (Opcional) Reinicia la app o navega para que detecte el cambio (aunque el código maestro es más rápido porque hace la transición de UI).

---

> [!NOTE]
> El código maestro **123456** funciona aunque no hayas configurado las credenciales SMTP todavía.

> [!TIP]
> **Limpieza automática**: Los códigos de verificación se eliminan automáticamente de Firestore después de usarse exitosamente. Esto mejora la seguridad y mantiene la base de datos limpia.
