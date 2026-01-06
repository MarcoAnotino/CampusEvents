import * as functions from "firebase-functions";
import { sendEmail } from "../utils/email";

/**
 * Trigger: Cuando se crea un documento en 'verification_codes/{userId}'
 * Acción: Envía el correo con el código de verificación usando la utilidad del servidor.
 */
export const onVerificationCreated = functions.firestore
  .document("verification_codes/{userId}")
  .onCreate(async (snap, context) => {
    const userId = context.params.userId;
    const data = snap.data();

    const email = data.email;
    const code = data.code;
    // Algunos registros antiguos podrían no tener userName, manejamos fallback
    const userName = data.userName || "Usuario";

    console.log(
      `🔐 Generando envío de código para usuario: ${userId} (${email})`
    );

    if (!email || !code) {
      console.error(
        "❌ Faltan datos (email o code) en el documento de verificación."
      );
      return null;
    }

    // Cuerpo del correo HTML mejorado
    // Cuerpo del correo HTML (Diseño personalizado del usuario)
    const htmlContent = `
<!DOCTYPE html>
<html>
<head>
    <style>
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, 'Helvetica Neue', Arial, sans-serif;
            line-height: 1.6;
            color: #333;
            max-width: 600px;
            margin: 0 auto;
            padding: 20px;
        }
        .container {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            padding: 40px 20px;
            border-radius: 10px;
            text-align: center;
        }
        .content {
            background: white;
            padding: 30px;
            border-radius: 8px;
            margin-top: 20px;
        }
        .code {
            font-size: 32px;
            font-weight: bold;
            letter-spacing: 8px;
            color: #667eea;
            background: #f3f4f6;
            padding: 20px;
            border-radius: 8px;
            margin: 20px 0;
        }
        .logo {
            color: white;
            font-size: 28px;
            font-weight: bold;
            margin-bottom: 10px;
        }
        .subtitle {
            color: rgba(255, 255, 255, 0.9);
            font-size: 14px;
        }
        .footer {
            margin-top: 30px;
            font-size: 12px;
            color: #666;
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="logo">🎓 CampusEvents</div>
        <div class="subtitle">Tu plataforma de eventos universitarios</div>
        
        <div class="content">
            <h2>¡Hola ${userName}! 👋</h2>
            <p>Gracias por registrarte en CampusEvents. Para completar tu registro, usa el siguiente código de verificación:</p>
            
            <div class="code">${code}</div>
            
            <p><strong>Este código expira en 10 minutos.</strong></p>
            
            <p>Si no solicitaste este código, puedes ignorar este correo de forma segura.</p>
            
            <div class="footer">
                <p>Este es un correo automático, por favor no respondas a este mensaje.</p>
                <p>&copy; ${new Date().getFullYear()} CampusEvents - Todos los derechos reservados</p>
            </div>
        </div>
    </div>
</body>
</html>
    `;

    // Enviar el correo
    const success = await sendEmail({
      to: email,
      subject: "Código de Verificación - Campus Events",
      html: htmlContent,
    });

    if (success) {
      console.log(`✅ Código enviado exitosamente a ${email}`);
      // Opcional: Podríamos actualizar el documento para marcar que se envió,
      // pero por ahora basta con el log.
    } else {
      console.error(`❌ Falló el envío del código a ${email}`);
    }

    return null;
  });
