import * as admin from "firebase-admin";

// Inicializar Firebase Admin SDK
admin.initializeApp();

// Exportar todas las Cloud Functions
export { onEventCreated } from "./functions/onEventCreated";
export { onEventStatusChanged } from "./functions/onEventStatusChanged";
export { onRegistrationCreated } from "./functions/onRegistrationCreated";
export { onEventUpdated } from "./functions/onEventUpdated";
export { scheduledReminders } from "./functions/scheduledReminders";
export {
  onUserCreated,
  onUserStatusChanged,
} from "./functions/onUserStatusChanged";
export { onVerificationCreated } from "./functions/onVerificationCreated";
