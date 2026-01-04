import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import {
  sendNotificationToUser,
  cleanInvalidTokens,
  checkNotificationPreference,
  logNotification,
} from "../utils/fcm";

/**
 * Cloud Function: Se activa cuando se crea un nuevo evento
 *
 * Notifica:
 * 1. Al organizador que su evento fue enviado para aprobación
 * 2. A todos los administradores de la misma escuela para que lo revisen
 */
export const onEventCreated = functions.firestore
  .document("events/{eventId}")
  .onCreate(async (snap, context) => {
    const eventId = context.params.eventId;
    const eventData = snap.data();

    console.log(`Nuevo evento creado: ${eventId}`);

    try {
      const titulo = eventData.titulo || "Sin título";
      const escuela = eventData.escuela;
      const organizadorId = eventData.organizadorId;

      // 1. NOTIFICAR AL ORGANIZADOR (confirmación de envío)
      const sendToOrganizer = await checkNotificationPreference(
        organizadorId,
        "confirmaciones"
      );

      if (sendToOrganizer) {
        const invalidTokensOrg = await sendNotificationToUser(
          organizadorId,
          "Evento enviado para aprobación",
          `Tu evento "${titulo}" ha sido enviado a revisión. Te notificaremos cuando sea aprobado.`,
          {
            type: "eventoEnviado",
            eventId: eventId,
          }
        );

        if (invalidTokensOrg.length > 0) {
          await cleanInvalidTokens(organizadorId, invalidTokensOrg);
        }

        await logNotification({
          userId: organizadorId,
          eventId: eventId,
          tipo: "eventoEnviado",
          success: true,
          tokenUsed: invalidTokensOrg.length === 0 ? "sent" : "partial",
        });

        console.log(`Confirmación enviada al organizador ${organizadorId}`);
      }

      // 2. NOTIFICAR A TODOS LOS ADMINS DE LA MISMA ESCUELA
      let adminQuery = admin
        .firestore()
        .collection("users")
        .where("rol", "==", "admin");

      // Filtrar por escuela si está definida
      if (escuela) {
        adminQuery = adminQuery.where("escuela", "==", escuela);
      }

      const adminsSnapshot = await adminQuery.get();

      if (adminsSnapshot.empty) {
        console.log("No se encontraron administradores para notificar");
        return null;
      }

      console.log(
        `Encontrados ${adminsSnapshot.size} administradores para notificar`
      );

      // Enviar notificación a cada admin
      const adminPromises = adminsSnapshot.docs.map(async (adminDoc) => {
        const adminId = adminDoc.id;

        // Verificar preferencias del admin
        const sendToAdmin = await checkNotificationPreference(
          adminId,
          "nuevoEvento"
        );

        if (!sendToAdmin) {
          console.log(
            `Admin ${adminId} tiene desactivadas las notificaciones de nuevos eventos`
          );
          return;
        }

        const invalidTokensAdmin = await sendNotificationToUser(
          adminId,
          "Nuevo evento pendiente de aprobación",
          `"${titulo}" requiere tu revisión para ser publicado.`,
          {
            type: "eventosPendientes",
            eventId: eventId,
          }
        );

        if (invalidTokensAdmin.length > 0) {
          await cleanInvalidTokens(adminId, invalidTokensAdmin);
        }

        await logNotification({
          userId: adminId,
          eventId: eventId,
          tipo: "eventosPendientes",
          success: true,
          tokenUsed: invalidTokensAdmin.length === 0 ? "sent" : "partial",
        });

        console.log(`Notificación enviada al admin ${adminId}`);
      });

      await Promise.all(adminPromises);

      console.log(`Notificaciones de creación enviadas para evento ${eventId}`);
      return null;
    } catch (error) {
      console.error("Error en onEventCreated:", error);
      return null;
    }
  });
