import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import {
  sendNotificationToUser,
  cleanInvalidTokens,
  checkNotificationPreference,
  logNotification,
} from "../utils/fcm";

/**
 * Cloud Function: Se activa cuando se crea un nuevo registro a un evento
 *
 * RF-010: Envía confirmación al usuario que se registró
 * RF-016: Notifica al organizador sobre el nuevo registro
 */
export const onRegistrationCreated = functions.firestore
  .document("registrations/{registrationId}")
  .onCreate(async (snap, context) => {
    const registrationData = snap.data();
    const registrationId = context.params.registrationId;

    console.log(`Nuevo registro creado: ${registrationId}`);

    const usuarioId = registrationData.usuarioId;
    const eventoId = registrationData.eventoId;

    try {
      // Obtener datos del evento
      const eventoDoc = await admin
        .firestore()
        .collection("events")
        .doc(eventoId)
        .get();

      if (!eventoDoc.exists) {
        console.error(`Evento ${eventoId} no encontrado`);
        return null;
      }

      const eventoData = eventoDoc.data()!;

      // 1. ENVIAR CONFIRMACIÓN AL USUARIO (RF-010)
      const sendConfirmation = await checkNotificationPreference(
        usuarioId,
        "confirmaciones"
      );

      if (sendConfirmation) {
        const fecha = eventoData.fecha.toDate();
        const fechaStr = fecha.toLocaleDateString("es-MX", {
          weekday: "long",
          year: "numeric",
          month: "long",
          day: "numeric",
        });

        const invalidTokensUser = await sendNotificationToUser(
          usuarioId,
          "¡Registro confirmado!",
          `Te has registrado a "${eventoData.titulo}" el ${fechaStr} a las ${eventoData.hora} en ${eventoData.ubicacion}`,
          {
            type: "confirmacion",
            eventId: eventoId,
            registrationId: registrationId,
          }
        );

        // Limpiar tokens inválidos del usuario
        if (invalidTokensUser.length > 0) {
          await cleanInvalidTokens(usuarioId, invalidTokensUser);
        }

        // Registrar en log
        await logNotification({
          userId: usuarioId,
          eventId: eventoId,
          tipo: "confirmacion",
          success: true,
          tokenUsed: invalidTokensUser.length === 0 ? "sent" : "partial",
        });

        console.log(`Confirmación enviada a ${usuarioId}`);
      } else {
        console.log(
          `Usuario ${usuarioId} tiene desactivadas las confirmaciones`
        );
      }

      // 2. NOTIFICAR A TODOS LOS ORGANIZADORES DE LA ESCUELA (RF-016)
      const escuela = eventoData.escuela;

      let organizersQuery = admin
        .firestore()
        .collection("users")
        .where("rol", "==", "organizador");

      // Filtrar por escuela si está definida
      if (escuela) {
        organizersQuery = organizersQuery.where("escuela", "==", escuela);
      }

      const organizersSnapshot = await organizersQuery.get();

      if (organizersSnapshot.empty) {
        console.log("No se encontraron organizadores para notificar");
      } else {
        console.log(
          `Notificando a ${organizersSnapshot.size} organizadores sobre el nuevo registro`
        );

        // Obtener nombre del usuario que se registró
        const nombreUsuario = registrationData.nombreUsuario || "Un usuario";
        const asistentesActuales = eventoData.asistentes || 0;

        const organizerPromises = organizersSnapshot.docs.map(
          async (organizerDoc) => {
            const organizerId = organizerDoc.id;

            const sendToOrganizer = await checkNotificationPreference(
              organizerId,
              "nuevoRegistro"
            );

            if (!sendToOrganizer) {
              console.log(
                `Organizador ${organizerId} tiene desactivadas las notificaciones de nuevos registros`
              );
              return;
            }

            const invalidTokensOrg = await sendNotificationToUser(
              organizerId,
              "Nuevo registro en tu evento",
              `${nombreUsuario} se ha registrado a "${eventoData.titulo}". Asistentes: ${asistentesActuales}/${eventoData.capacidad}`,
              {
                type: "nuevoRegistro",
                eventId: eventoId,
                registrationId: registrationId,
                userId: usuarioId,
              }
            );

            // Limpiar tokens inválidos del organizador
            if (invalidTokensOrg.length > 0) {
              await cleanInvalidTokens(organizerId, invalidTokensOrg);
            }

            // Registrar en log
            await logNotification({
              userId: organizerId,
              eventId: eventoId,
              tipo: "nuevoRegistro",
              success: true,
              tokenUsed: invalidTokensOrg.length === 0 ? "sent" : "partial",
            });

            console.log(
              `Notificación de nuevo registro enviada a organizador ${organizerId}`
            );
          }
        );

        await Promise.all(organizerPromises);
      }

      return null;
    } catch (error) {
      console.error("Error en onRegistrationCreated:", error);
      return null;
    }
  });
