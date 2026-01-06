import * as nodemailer from "nodemailer";
import { EmailConfig } from "../config/email_config";

/**
 * Configuración de email usando credenciales locales
 * Las credenciales están en src/config/email_config.ts
 * (mismo email y password que lib/config/email_config.dart)
 */

interface EmailOptions {
  to: string;
  subject: string;
  html: string;
}

/**
 * Envía un email usando SMTP de Gmail
 */
export async function sendEmail(options: EmailOptions): Promise<boolean> {
  try {
    // Configurar transporter de nodemailer con credenciales locales
    const transporter = nodemailer.createTransport({
      host: EmailConfig.smtpHost,
      port: EmailConfig.smtpPort,
      secure: false, // true for 465, false for other ports
      auth: {
        user: EmailConfig.username,
        pass: EmailConfig.password,
      },
    });

    // Configurar opciones del email
    const mailOptions = {
      from: `${EmailConfig.fromName} <${EmailConfig.username}>`,
      to: options.to,
      subject: options.subject,
      html: options.html,
    };

    // Enviar email
    const info = await transporter.sendMail(mailOptions);
    console.log(
      `📧 Email enviado exitosamente a ${options.to}: ${info.messageId}`
    );
    return true;
  } catch (error) {
    console.error(`❌ Error al enviar email a ${options.to}:`, error);
    return false;
  }
}
