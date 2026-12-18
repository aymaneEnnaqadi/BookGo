// The texts and colors of docs/DESIGN.md, sections 7 and 12. The interface never shows a technical value.
import type {
  ApplicationStatus,
  BorrowingStatus,
  DeliveryStatus,
  DeliveryType,
  IncidentCategory,
  IncidentStatus,
  PaymentStatus,
  ReporterRole,
  Role,
  UserStatus,
  VehicleType,
} from '../api/types';

export type Tone = 'pending' | 'progress' | 'success' | 'error' | 'neutral';
export type StatusText = { label: string; tone: Tone };

export const userStatus: Record<UserStatus, StatusText> = {
  ACTIVE: { label: 'Actif', tone: 'success' },
  SUSPENDED: { label: 'Suspendu', tone: 'error' },
};

export const applicationStatus: Record<ApplicationStatus, StatusText> = {
  PENDING: { label: 'En attente de validation', tone: 'pending' },
  APPROVED: { label: 'Livreur approuvé', tone: 'success' },
  REJECTED: { label: 'Candidature refusée', tone: 'error' },
};

export const borrowingStatus: Record<BorrowingStatus, StatusText> = {
  PENDING: { label: 'En attente de réponse', tone: 'pending' },
  ACCEPTED: { label: 'Demande acceptée', tone: 'progress' },
  REJECTED: { label: 'Demande refusée', tone: 'error' },
  BORROWED: { label: 'Livre emprunté', tone: 'progress' },
  RETURNING: { label: 'Retour en cours', tone: 'progress' },
  COMPLETED: { label: 'Livre restitué', tone: 'success' },
  CANCELLED: { label: 'Emprunt annulé', tone: 'neutral' },
};

export const deliveryStatus: Record<DeliveryStatus, StatusText> = {
  PENDING: { label: "En attente d'un livreur", tone: 'pending' },
  ASSIGNED: { label: 'Livreur affecté', tone: 'progress' },
  PICKED_UP: { label: 'Livre collecté', tone: 'progress' },
  IN_TRANSIT: { label: 'Transport en cours', tone: 'progress' },
  DELIVERED: { label: 'Livre livré', tone: 'progress' },
  COMPLETED: { label: 'Mission terminée', tone: 'success' },
  CANCELLED: { label: 'Mission annulée', tone: 'neutral' },
  FAILED: { label: 'Échec de livraison', tone: 'error' },
};

export const incidentStatus: Record<IncidentStatus, StatusText> = {
  OPEN: { label: 'Signalement ouvert', tone: 'pending' },
  RESOLVED: { label: 'Signalement traité', tone: 'success' },
};

export const incidentCategory: Record<IncidentCategory, string> = {
  BOOK_DAMAGED: 'Livre abîmé',
  BOOK_LOST: 'Livre perdu',
  PERSON_ABSENT: 'Personne absente',
  DELAY: 'Retard',
  PAYMENT: 'Problème de paiement',
  OTHER: 'Autre',
};

export const role: Record<Role, string> = {
  MEMBER: 'membre',
  DRIVER: 'livreur',
  ADMIN: 'administrateur',
};

export const reporterRole: Record<ReporterRole, string> = {
  OWNER: 'propriétaire',
  BORROWER: 'emprunteur',
  DRIVER: 'livreur',
};

export const vehicleType: Record<VehicleType, string> = {
  MOTORCYCLE: 'Moto',
  CAR: 'Voiture',
};

export const deliveryType: Record<DeliveryType, string> = {
  OUTBOUND: 'Livraison',
  RETURN: 'Retour',
};

export const paymentStatus: Record<PaymentStatus, string> = {
  PENDING: 'À payer',
  PAID: 'Payé',
};

const roleOrder: Role[] = ['ADMIN', 'MEMBER', 'DRIVER'];

/** « Membre, livreur »: the roles in a fixed order, the first letter in capitals. */
export function roles(values: readonly Role[]): string {
  const text = roleOrder
    .filter((value) => values.includes(value))
    .map((value) => role[value])
    .join(', ');
  return capitalize(text);
}

/** « de Karim » but « d'Amine »: French drops the e of « de » before a vowel. */
export function of(name: string): string {
  return /^[aeiouyàâäéèêëîïôöùûü]/i.test(name) ? `d'${name}` : `de ${name}`;
}

export function capitalize(text: string): string {
  return text.charAt(0).toUpperCase() + text.slice(1);
}
