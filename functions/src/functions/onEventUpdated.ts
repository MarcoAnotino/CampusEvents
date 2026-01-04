import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import {
  sendNotificationToUser,
  cleanInvalidTokens,
  checkNotificationPreference,
  logNotification,
} from "../utils/fcm";

/**
 * Cloud Function: Se activa cuando se actualiza un evento
 *
 * RF-014: Notifica a todos los asistentes si hay cambios en fecha/hora/lugar o cancelación
 */
export const onEventUpdated = functions.firestore
  .document("events/{eventId}")
  .onUpdate(async (change, context) => {
    const eventId = context.params.eventId;
    const beforeData = change.before.data();
    const afterData = change.after.data();

    console.log(`Evento actualizado: ${eventId}`);

    try {
      // Detectar qué cambió
      const cambios: string[] = [];
      let esRelevante = false;

      // Verificar fecha
      const fechaBefore = beforeData.fecha.toDate();
      const fechaAfter = afterData.fecha.toDate();
      if (fechaBefore.getTime() !== fechaAfter.getTime()) {
        const nuevaFecha = fechaAfter.toLocaleDateString("es-MX", {
          weekday: "long",
          year: "numeric",
          month: "long",
          day: "numeric",
        });
        cambios.push(`nueva fecha: ${nuevaFecha}`);
        esRelevante = true;
      }

      // Verificar hora
      if (beforeData.hora !== afterData.hora) {
        cambios.push(`nueva hora: ${afterData.hora}`);
        esRelevante = true;
      }

      // Verificar ubicación
      if (beforeData.ubicacion !== afterData.ubicacion) {
        cambios.push(`nuevo lugar: ${afterData.ubicacion}`);
        esRelevante = true;
      }

      // Verificar cancelación
      const fueCancelado =
        beforeData.estado !== "cancelado" && afterData.estado === "cancelado";
      if (fueCancelado) {
        esRelevante = true;
      }

      // Si no hay cambios relevantes, no hacer nada
      if (!esRelevante) {
        console.log("No hay cambios relevantes en el evento");
        return null;
      }

      // Obtener todos los registros activos del evento
      const registrosSnapshot = await admin
        .firestore()
        .collection("registrations")
        .where("eventoId", "==", eventId)
        .where("estado", "==", "registrado")
        .get();

      if (registrosSnapshot.empty) {
        console.log("No hay asistentes registrados para este evento");
        return null;
      }

      console.log(
        `Encontrados ${registrosSnapshot.size} asistentes registrados`
      );

      // Preparar el mensaje
      let title: string;
      let body: string;
      const tipo = fueCancelado ? "cancelacion" : "cambioEvento";

      if (fueCancelado) {
        title = "Evento cancelado";
        body = `El evento "${afterData.titulo}" ha sido cancelado.`;
        if (afterData.motivoCancelacion) {
          body += ` Motivo: ${afterData.motivoCancelacion}`;
        }
      } else {
        title = "Cambios en tu evento";
        const cambiosText = cambios.join(", ");
        body = `"${afterData.titulo}" ha sido actualizado: ${cambiosText}`;
      }

      // Enviar notificación a cada asistente
      const promises = registrosSnapshot.docs.map(async (doc) => {
        const registroData = doc.data();
        const userId = registroData.usuarioId;

        // Verificar preferencias del usuario
        const sendNotification = await checkNotificationPreference(
          userId,
          "cambiosEvento"
        );

        if (!sendNotification) {
          console.log(
            `Usuario ${userId} tiene desactivadas las notificaciones de cambios`
          );
          return;
        }

        // Enviar la notificación
        const invalidTokens = await sendNotificationToUser(
          userId,
          title,
          body,
          {
            type: tipo,
            eventId: eventId,
            registrationId: doc.id,
          }
        );

        // Limpiar tokens inválidos
        if (invalidTokens.length > 0) {
          await cleanInvalidTokens(userId, invalidTokens);
        }

        // Registrar en log
        await logNotification({
          userId: userId,
          eventId: eventId,
          tipo: tipo,
          success: true,
          tokenUsed: invalidTokens.length === 0 ? "sent" : "partial",
        });

        console.log(`Notificación de ${tipo} enviada a ${userId}`);
      });

      await Promise.all(promises);

      console.log(
        `Notificaciones enviadas a todos los asistentes del evento ${eventId}`
      );
      return null;
    } catch (error) {
      console.error("Error en onEventUpdated:", error);
      return null;
    }
  });
