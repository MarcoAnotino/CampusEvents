import * as admin from "firebase-admin";

/**
 * Envía una notificación FCM a un usuario específico
 * @param userId - UID del usuario destinatario
 * @param title - Título de la notificación
 * @param body - Cuerpo de la notificación
 * @param data - Datos adicionales (eventId, type, etc.)
 * @returns Array de tokens inválidos que deben ser limpiados
 */
export async function sendNotificationToUser(
  userId: string,
  title: string,
  body: string,
  data: { [key: string]: string }
): Promise<string[]> {
  const invalidTokens: string[] = [];

  try {
    // Obtener el documento del usuario
    const userDoc = await admin
      .firestore()
      .collection("users")
      .doc(userId)
      .get();

    if (!userDoc.exists) {
      console.log(`Usuario ${userId} no encontrado`);
      return invalidTokens;
    }

    const userData = userDoc.data();
    const tokens = userData?.fcmTokens || [];

    if (tokens.length === 0) {
      console.log(`Usuario ${userId} no tiene tokens FCM`);
      return invalidTokens;
    }

    // Preparar el mensaje
    const message: admin.messaging.MulticastMessage = {
      notification: {
        title,
        body,
      },
      data,
      tokens,
      android: {
        priority: "high",
        notification: {
          sound: "default",
          channelId: "campus_events_notifications",
        },
      },
      apns: {
        payload: {
          aps: {
            sound: "default",
            badge: 1,
          },
        },
      },
    };

    // Enviar el mensaje
    const response = await admin.messaging().sendEachForMulticast(message);

    console.log(
      `Notificación enviada a ${userId}: ${response.successCount} éxitos, ${response.failureCount} fallos`
    );

    // Recopilar tokens inválidos
    response.responses.forEach((resp, idx) => {
      if (!resp.success) {
        const errorCode = resp.error?.code;
        if (
          errorCode === "messaging/invalid-registration-token" ||
          errorCode === "messaging/registration-token-not-registered"
        ) {
          invalidTokens.push(tokens[idx]);
        }
      }
    });

    return invalidTokens;
  } catch (error) {
    console.error(`Error enviando notificación a ${userId}:`, error);
    return invalidTokens;
  }
}

/**
 * Limpia tokens FCM inválidos del array de un usuario
 */
export async function cleanInvalidTokens(
  userId: string,
  invalidTokens: string[]
): Promise<void> {
  if (invalidTokens.length === 0) return;

  try {
    await admin
      .firestore()
      .collection("users")
      .doc(userId)
      .update({
        fcmTokens: admin.firestore.FieldValue.arrayRemove(...invalidTokens),
      });

    console.log(
      `Limpiados ${invalidTokens.length} tokens inválidos de ${userId}`
    );
  } catch (error) {
    console.error(`Error limpiando tokens de ${userId}:`, error);
  }
}

/**
 * Verifica si el usuario tiene activada una preferencia específica de notificación
 */
export async function checkNotificationPreference(
  userId: string,
  preferenceKey: string
): Promise<boolean> {
  try {
    const userDoc = await admin
      .firestore()
      .collection("users")
      .doc(userId)
      .get();

    if (!userDoc.exists) {
      return true; // Por defecto, si no existe el usuario, permitir
    }

    const userData = userDoc.data();
    const prefs = userData?.notificationPrefs || {};

    // Si no existe la preferencia, asumimos que está activada
    if (prefs[preferenceKey] === undefined) {
      return true;
    }

    return prefs[preferenceKey] === true;
  } catch (error) {
    console.error(
      `Error verificando preferencia ${preferenceKey} de ${userId}:`,
      error
    );
    return true; // En caso de error, permitir la notificación
  }
}

/**
 * Obtiene el tiempo de recordatorio preferido del usuario (en horas)
 */
export async function getUserReminderTime(userId: string): Promise<number> {
  try {
    const userDoc = await admin
      .firestore()
      .collection("users")
      .doc(userId)
      .get();

    if (!userDoc.exists) {
      return 24; // Por defecto 24 horas
    }

    const userData = userDoc.data();
    const prefs = userData?.notificationPrefs || {};

    return prefs.recordatorioTiempo || 24;
  } catch (error) {
    console.error(
      `Error obteniendo tiempo de recordatorio de ${userId}:`,
      error
    );
    return 24;
  }
}

/**
 * Registra una notificación en el log para deduplicación y seguimiento
 */
export async function logNotification(logData: {
  userId: string;
  eventId?: string;
  tipo: string;
  timestampSlot?: Date;
  success: boolean;
  tokenUsed?: string;
}): Promise<void> {
  try {
    await admin
      .firestore()
      .collection("notificationsLog")
      .add({
        ...logData,
        sentAt: admin.firestore.FieldValue.serverTimestamp(),
      });
  } catch (error) {
    console.error("Error registrando notificación:", error);
  }
}

/**
 * Verifica si ya se ha enviado una notificación específica
 */
export async function hasBeenSent(
  userId: string,
  eventId: string,
  tipo: string,
  timestampSlot?: Date
): Promise<boolean> {
  try {
    let query = admin
      .firestore()
      .collection("notificationsLog")
      .where("userId", "==", userId)
      .where("eventId", "==", eventId)
      .where("tipo", "==", tipo)
      .where("success", "==", true);

    if (timestampSlot) {
      query = query.where("timestampSlot", "==", timestampSlot);
    }

    const snapshot = await query.limit(1).get();
    return !snapshot.empty;
  } catch (error) {
    console.error("Error verificando si notificación fue enviada:", error);
    return false; // En caso de error, permitir el envío
  }
}
