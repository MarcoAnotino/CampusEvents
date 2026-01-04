import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import {
  sendNotificationToUser,
  cleanInvalidTokens,
  checkNotificationPreference,
  getUserReminderTime,
  logNotification,
  hasBeenSent,
} from "../utils/fcm";

/**
 * Cloud Function: Ejecutada por Cloud Scheduler para enviar recordatorios
 *
 * RF-015: Envía recordatorios antes de eventos próximos (24h, 12h, 1h, 30min)
 * Cron: Ejecutar cada 5 minutos
 */
export const scheduledReminders = functions.pubsub
  .schedule("*/5 * * * *") // Cada 5 minutos
  .timeZone("America/Mexico_City")
  .onRun(async (_context) => {
    console.log("Iniciando búsqueda de eventos para recordatorios...");

    const now = new Date();

    try {
      // Definir ventanas de tiempo a verificar (en minutos desde ahora)
      // Agregamos margen de ±5 min para capturar eventos
      const timeWindows = [
        { hours: 24, label: "24 horas", margin: 5 },
        { hours: 12, label: "12 horas", margin: 5 },
        { hours: 1, label: "1 hora", margin: 5 },
        { hours: 0.5, label: "30 minutos", margin: 5 },
      ];

      for (const window of timeWindows) {
        const targetTime = new Date(
          now.getTime() + window.hours * 60 * 60 * 1000
        );
        const minTime = new Date(
          targetTime.getTime() - window.margin * 60 * 1000
        );
        const maxTime = new Date(
          targetTime.getTime() + window.margin * 60 * 1000
        );

        console.log(`Buscando eventos para recordatorio de ${window.label}...`);
        console.log(
          `  Rango: ${minTime.toISOString()} - ${maxTime.toISOString()}`
        );

        // Buscar eventos en esta ventana de tiempo
        const eventsSnapshot = await admin
          .firestore()
          .collection("events")
          .where("estado", "==", "activo")
          .where("aprobado", "==", true)
          .where("fecha", ">=", admin.firestore.Timestamp.fromDate(minTime))
          .where("fecha", "<=", admin.firestore.Timestamp.fromDate(maxTime))
          .get();

        console.log(`  Encontrados ${eventsSnapshot.size} eventos`);

        // Procesar cada evento
        for (const eventDoc of eventsSnapshot.docs) {
          const eventId = eventDoc.id;
          const eventData = eventDoc.data();

          console.log(`  Procesando evento: ${eventData.titulo} (${eventId})`);

          // Obtener registros activos del evento
          const registrosSnapshot = await admin
            .firestore()
            .collection("registrations")
            .where("eventoId", "==", eventId)
            .where("estado", "==", "registrado")
            .get();

          console.log(`    Asistentes registrados: ${registrosSnapshot.size}`);

          // Enviar recordatorio a cada usuario
          for (const registroDoc of registrosSnapshot.docs) {
            const registroData = registroDoc.data();
            const userId = registroData.usuarioId;

            // Verificar preferencias del usuario
            const hasRemindersEnabled = await checkNotificationPreference(
              userId,
              "recordatorios"
            );

            if (!hasRemindersEnabled) {
              console.log(`    Usuario ${userId}: recordatorios desactivados`);
              continue;
            }

            // Obtener tiempo de recordatorio preferido
            const userReminderTime = await getUserReminderTime(userId);

            // Verificar si este recordatorio aplica para el usuario
            if (userReminderTime !== window.hours) {
              console.log(
                `    Usuario ${userId}: prefiere recordatorio de ${userReminderTime}h, omitiendo`
              );
              continue;
            }

            // Crear timestampSlot para deduplicación (truncar a la hora más cercana)
            const timestampSlot = new Date(targetTime);
            timestampSlot.setMinutes(0, 0, 0);

            // Verificar si ya se envió este recordatorio
            const alreadySent = await hasBeenSent(
              userId,
              eventId,
              "recordatorio",
              timestampSlot
            );

            if (alreadySent) {
              console.log(`    Usuario ${userId}: recordatorio ya enviado`);
              continue;
            }

            // Preparar el mensaje
            const fecha = eventData.fecha.toDate();
            const fechaStr = fecha.toLocaleDateString("es-MX", {
              weekday: "long",
              year: "numeric",
              month: "long",
              day: "numeric",
            });

            const title = `Recordatorio: ${eventData.titulo}`;
            const body = `Tu evento es ${
              window.label === "30 minutos"
                ? "en " + window.label
                : "en " + window.label
            }: ${fechaStr} a las ${eventData.hora} en ${eventData.ubicacion}`;

            // Enviar notificación
            const invalidTokens = await sendNotificationToUser(
              userId,
              title,
              body,
              {
                type: "recordatorio",
                eventId: eventId,
                registrationId: registroDoc.id,
                reminderTime: window.hours.toString(),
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
              tipo: "recordatorio",
              timestampSlot: timestampSlot,
              success: true,
              tokenUsed: invalidTokens.length === 0 ? "sent" : "partial",
            });

            console.log(
              `    Recordatorio enviado a ${userId} (${window.label})`
            );
          }
        }
      }

      console.log("Proceso de recordatorios completado");
      return null;
    } catch (error) {
      console.error("Error en scheduledReminders:", error);
      return null;
    }
  });
