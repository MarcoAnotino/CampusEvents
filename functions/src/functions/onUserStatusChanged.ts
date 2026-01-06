import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import {
  sendNotificationToUser,
  cleanInvalidTokens,
  checkNotificationPreference,
  logNotification,
} from "../utils/fcm";

/**
 * Cloud Function: Se activa cuando se crea o actualiza un usuario
 *
 * Notifica:
 * 1. onCreate: Al admin cuando un organizador crea su cuenta
 * 2. onUpdate: Al organizador cuando su cuenta es aprobada o rechazada
 */

// Función que se activa cuando se CREA un usuario
export const onUserCreated = functions.firestore
  .document("users/{userId}")
  .onCreate(async (snap, context) => {
    const userId = context.params.userId;
    const userData = snap.data();

    console.log(`Nuevo usuario creado: ${userId}`);

    try {
      const rol = userData.rol;
      const approvalStatus = userData.approvalStatus;

      // Solo procesar si es un organizador pendiente de aprobación Y con email verificado
      // Nota: La notificación al admin ahora se envía después de verificar email
      // Ver onUserStatusChanged para la lógica principal
      if (
        rol !== "organizador" ||
        approvalStatus !== "pending" ||
        !userData.emailVerified
      ) {
        console.log(
          "Usuario no cumple requisitos para notificación (no es organizador pendiente con email verificado)"
        );
        return null;
      }

      console.log(
        `Organizador pendiente detectado: ${userData.nombre} (${userId})`
      );

      // Notificar a todos los administradores de la misma institución/escuela
      const institucion = userData.institucion;
      const escuela = userData.escuela;

      let adminQuery = admin
        .firestore()
        .collection("users")
        .where("rol", "==", "admin");

      // Filtrar por institución si está definida
      if (institucion) {
        adminQuery = adminQuery.where("institucion", "==", institucion);
      }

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

        // Verificar preferencias del admin (usando "nuevoRegistro" como preferencia)
        const sendToAdmin = await checkNotificationPreference(
          adminId,
          "nuevoRegistro"
        );

        if (!sendToAdmin) {
          console.log(
            `Admin ${adminId} tiene desactivadas las notificaciones de nuevos registros`
          );
          return;
        }

        const invalidTokensAdmin = await sendNotificationToUser(
          adminId,
          "Nueva solicitud de organizador",
          `${userData.nombre} ha solicitado ser organizador de eventos y requiere tu aprobación.`,
          {
            type: "nuevoOrganizador",
            userId: userId,
          }
        );

        if (invalidTokensAdmin.length > 0) {
          await cleanInvalidTokens(adminId, invalidTokensAdmin);
        }

        await logNotification({
          userId: adminId,
          eventId: undefined,
          tipo: "nuevoOrganizador",
          success: true,
          tokenUsed: invalidTokensAdmin.length === 0 ? "sent" : "partial",
        });

        console.log(`Notificación enviada al admin ${adminId}`);
      });

      await Promise.all(adminPromises);

      console.log(
        `Notificaciones de nuevo organizador enviadas para usuario ${userId}`
      );
      return null;
    } catch (error) {
      console.error("Error en onUserCreated:", error);
      return null;
    }
  });

// Función que se activa cuando se ACTUALIZA un usuario
export const onUserStatusChanged = functions.firestore
  .document("users/{userId}")
  .onUpdate(async (change, context) => {
    const userId = context.params.userId;
    const beforeData = change.before.data();
    const afterData = change.after.data();

    try {
      const rol = afterData.rol;

      // ========================================
      // CASO 1: VERIFICACIÓN DE EMAIL PARA ORGANIZADOR PENDIENTE
      // ========================================
      const emailBefore = beforeData.emailVerified;
      const emailAfter = afterData.emailVerified;

      if (
        !emailBefore &&
        emailAfter &&
        rol === "organizador" &&
        afterData.approvalStatus === "pending"
      ) {
        console.log(
          `✅ Email verificado para organizador pendiente: ${userId}`
        );

        // Notificar a todos los administradores de la misma institución/escuela
        const institucion = afterData.institucion;
        const escuela = afterData.escuela;

        let adminQuery = admin
          .firestore()
          .collection("users")
          .where("rol", "==", "admin");

        // Filtrar por institución si está definida
        if (institucion) {
          adminQuery = adminQuery.where("institucion", "==", institucion);
        }

        // Filtrar por escuela si está definida
        if (escuela) {
          adminQuery = adminQuery.where("escuela", "==", escuela);
        }

        const adminsSnapshot = await adminQuery.get();

        if (adminsSnapshot.empty) {
          console.log("No se encontraron administradores para notificar");
        } else {
          console.log(
            `Encontrados ${adminsSnapshot.size} administradores para notificar`
          );

          // Enviar notificación a cada admin
          const adminPromises = adminsSnapshot.docs.map(async (adminDoc) => {
            const adminId = adminDoc.id;

            // Verificar preferencias del admin
            const sendToAdmin = await checkNotificationPreference(
              adminId,
              "nuevoRegistro"
            );

            if (!sendToAdmin) {
              console.log(
                `Admin ${adminId} tiene desactivadas las notificaciones de nuevos registros`
              );
              return;
            }

            const invalidTokensAdmin = await sendNotificationToUser(
              adminId,
              "Nueva solicitud de organizador",
              `${afterData.nombre} ha verificado su email y solicita ser organizador de eventos.`,
              {
                type: "nuevoOrganizador",
                userId: userId,
              }
            );

            if (invalidTokensAdmin.length > 0) {
              await cleanInvalidTokens(adminId, invalidTokensAdmin);
            }

            await logNotification({
              userId: adminId,
              eventId: undefined,
              tipo: "nuevoOrganizador",
              success: true,
              tokenUsed: invalidTokensAdmin.length === 0 ? "sent" : "partial",
            });

            console.log(`📧 Notificación enviada al admin ${adminId}`);
          });

          await Promise.all(adminPromises);
          console.log(
            `✅ Notificaciones de nuevo organizador enviadas para usuario ${userId}`
          );
        }
      }

      // ========================================
      // CASO 2: CAMBIO EN APPROVAL STATUS
      // ========================================
      const statusBefore = beforeData.approvalStatus;
      const statusAfter = afterData.approvalStatus;

      // CASO 1: ORGANIZADOR APROBADO
      if (statusAfter === "approved" && statusBefore === "pending") {
        console.log(`Organizador ${userId} fue aprobado`);

        // Enviar correo electrónico al organizador
        const organizerEmail = afterData.email;
        const organizerName = afterData.nombre || "Organizador";

        if (organizerEmail) {
          // Importar la utilidad de email
          const { sendEmail } = await import("../utils/email");

          const emailSent = await sendEmail({
            to: organizerEmail,
            subject: "¡Cuenta aprobada! - Campus Events",
            html: `
              <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
                <h2 style="color: #4CAF50;">¡Felicidades ${organizerName}!</h2>
                <p>Tu solicitud para ser organizador de eventos ha sido <strong>aprobada</strong>.</p>
                <p>Ya puedes iniciar sesión en Campus Events y comenzar a crear eventos para tu comunidad.</p>
                <div style="background-color: #f5f5f5; padding: 15px; border-radius: 5px; margin: 20px 0;">
                  <p style="margin: 0;"><strong>¿Qué puedes hacer ahora?</strong></p>
                  <ul style="margin: 10px 0;">
                    <li>Crear eventos para tu institución/escuela</li>
                    <li>Gestionar asistentes de tus eventos</li>
                    <li>Editar y cancelar eventos cuando sea necesario</li>
                  </ul>
                </div>
                <p>¡Gracias por formar parte de Campus Events!</p>
                <hr style="border: none; border-top: 1px solid #ddd; margin: 20px 0;">
                <p style="font-size: 12px; color: #666;">
                  Este es un correo automático, por favor no responder.
                </p>
              </div>
            `,
          });

          if (emailSent) {
            console.log(`✅ Correo de aprobación enviado a ${organizerEmail}`);

            // Registrar en logs
            await logNotification({
              userId: userId,
              eventId: undefined,
              tipo: "cuentaAprobadaEmail",
              success: true,
              tokenUsed: "email",
            });
          } else {
            console.error(
              `❌ No se pudo enviar correo de aprobación a ${organizerEmail}`
            );
          }
        } else {
          console.log(`⚠️ Usuario ${userId} no tiene email registrado`);
        }
      }

      // CASO 2: ORGANIZADOR RECHAZADO
      if (statusAfter === "rejected") {
        console.log(`Organizador ${userId} fue rechazado`);

        const organizerEmail = afterData.email;
        const organizerName = afterData.nombre || "Organizador";
        const motivoRechazo =
          afterData.rejectionReason || "No se especificó un motivo";

        if (organizerEmail) {
          const { sendEmail } = await import("../utils/email");

          const emailSent = await sendEmail({
            to: organizerEmail,
            subject: "Solicitud rechazada - Campus Events",
            html: `
              <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
                <h2 style="color: #f44336;">Solicitud Rechazada</h2>
                <p>Hola ${organizerName},</p>
                <p>Lamentamos informarte que tu solicitud para ser organizador de eventos ha sido <strong>rechazada</strong>.</p>
                <div style="background-color: #ffebee; padding: 15px; border-radius: 5px; border-left: 4px solid #f44336; margin: 20px 0;">
                  <p style="margin: 0;"><strong>Motivo:</strong></p>
                  <p style="margin: 10px 0;">${motivoRechazo}</p>
                </div>
                <p>Si crees que esto es un error o necesitas más información, por favor contacta con el administrador de tu institución.</p>
                <hr style="border: none; border-top: 1px solid #ddd; margin: 20px 0;">
                <p style="font-size: 12px; color: #666;">
                  Este es un correo automático, por favor no responder.
                </p>
              </div>
            `,
          });

          if (emailSent) {
            console.log(`✅ Correo de rechazo enviado a ${organizerEmail}`);

            await logNotification({
              userId: userId,
              eventId: undefined,
              tipo: "cuentaRechazadaEmail",
              success: true,
              tokenUsed: "email",
            });
          } else {
            console.error(
              `❌ No se pudo enviar correo de rechazo a ${organizerEmail}`
            );
          }
        } else {
          console.log(`⚠️ Usuario ${userId} no tiene email registrado`);
        }
      }

      return null;
    } catch (error) {
      console.error("Error en onUserStatusChanged:", error);
      return null;
    }
  });
