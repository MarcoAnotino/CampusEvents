import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import {
  sendNotificationToUser,
  cleanInvalidTokens,
  checkNotificationPreference,
  logNotification,
} from "../utils/fcm";

/**
 * Cloud Function: Se activa cuando cambia el estado de moderación de un evento
 *
 * Notifica:
 * - Si aprobado: al organizador y a todos los estudiantes de la escuela
 * - Si rechazado: al organizador con el motivo del rechazo
 */
export const onEventStatusChanged = functions.firestore
  .document("events/{eventId}")
  .onUpdate(async (change, context) => {
    const eventId = context.params.eventId;
    const beforeData = change.before.data();
    const afterData = change.after.data();

    const estadoAntes = beforeData.estadoModeracion;
    const estadoDespues = afterData.estadoModeracion;

    // Solo procesar si cambió el estado de moderación
    if (estadoAntes === estadoDespues) {
      return null;
    }

    console.log(
      `Estado de moderación cambió: ${estadoAntes} -> ${estadoDespues} para evento ${eventId}`
    );

    try {
      const titulo = afterData.titulo || "Sin título";
      const escuela = afterData.escuela;
      const organizadorId = afterData.organizadorId;

      // CASO 1: EVENTO APROBADO
      if (estadoDespues === "aprobado" && estadoAntes === "pendiente") {
        console.log(`Evento ${eventId} fue aprobado`);

        // 1.1 Notificar al organizador
        const sendToOrganizer = await checkNotificationPreference(
          organizadorId,
          "cambiosEvento"
        );

        if (sendToOrganizer) {
          const invalidTokensOrg = await sendNotificationToUser(
            organizadorId,
            "¡Evento aprobado!",
            `Tu evento "${titulo}" ha sido aprobado y ya es visible para los estudiantes.`,
            {
              type: "eventoAprobado",
              eventId: eventId,
            }
          );

          if (invalidTokensOrg.length > 0) {
            await cleanInvalidTokens(organizadorId, invalidTokensOrg);
          }

          await logNotification({
            userId: organizadorId,
            eventId: eventId,
            tipo: "eventoAprobado",
            success: true,
            tokenUsed: invalidTokensOrg.length === 0 ? "sent" : "partial",
          });

          console.log(`Notificación de aprobación enviada a ${organizadorId}`);
        }

        // 1.2 Notificar a todos los estudiantes de la escuela
        let studentsQuery = admin
          .firestore()
          .collection("users")
          .where("rol", "==", "estudiante");

        if (escuela) {
          studentsQuery = studentsQuery.where("escuela", "==", escuela);
        }

        const studentsSnapshot = await studentsQuery.get();

        if (studentsSnapshot.empty) {
          console.log("No hay estudiantes para notificar");
        } else {
          console.log(
            `Notificando a ${studentsSnapshot.size} estudiantes sobre nuevo evento`
          );

          const fecha = afterData.fecha.toDate();
          const fechaStr = fecha.toLocaleDateString("es-MX", {
            weekday: "long",
            day: "numeric",
            month: "long",
          });

          const studentPromises = studentsSnapshot.docs.map(
            async (studentDoc) => {
              const studentId = studentDoc.id;

              // Verificar preferencia de nuevo evento
              const sendToStudent = await checkNotificationPreference(
                studentId,
                "nuevoEvento"
              );

              if (!sendToStudent) {
                return;
              }

              const invalidTokensStudent = await sendNotificationToUser(
                studentId,
                "Nuevo evento disponible",
                `"${titulo}" el ${fechaStr} a las ${afterData.hora}`,
                {
                  type: "nuevoEvento",
                  eventId: eventId,
                }
              );

              if (invalidTokensStudent.length > 0) {
                await cleanInvalidTokens(studentId, invalidTokensStudent);
              }

              await logNotification({
                userId: studentId,
                eventId: eventId,
                tipo: "nuevoEvento",
                success: true,
                tokenUsed:
                  invalidTokensStudent.length === 0 ? "sent" : "partial",
              });
            }
          );

          await Promise.all(studentPromises);
          console.log("Notificaciones de nuevo evento enviadas a estudiantes");
        }
      }

      // CASO 2: EVENTO RECHAZADO
      if (estadoDespues === "rechazado") {
        console.log(`Evento ${eventId} fue rechazado`);

        const sendToOrganizer = await checkNotificationPreference(
          organizadorId,
          "cambiosEvento"
        );

        if (sendToOrganizer) {
          const motivoRechazo = afterData.motivoRechazo || "No especificado";

          const invalidTokensOrg = await sendNotificationToUser(
            organizadorId,
            "Evento rechazado",
            `Tu evento "${titulo}" ha sido rechazado. Motivo: ${motivoRechazo}`,
            {
              type: "eventoRechazado",
              eventId: eventId,
            }
          );

          if (invalidTokensOrg.length > 0) {
            await cleanInvalidTokens(organizadorId, invalidTokensOrg);
          }

          await logNotification({
            userId: organizadorId,
            eventId: eventId,
            tipo: "eventoRechazado",
            success: true,
            tokenUsed: invalidTokensOrg.length === 0 ? "sent" : "partial",
          });

          console.log(`Notificación de rechazo enviada a ${organizadorId}`);
        }
      }

      return null;
    } catch (error) {
      console.error("Error en onEventStatusChanged:", error);
      return null;
    }
  });
