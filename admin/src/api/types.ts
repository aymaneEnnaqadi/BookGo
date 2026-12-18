// The DTOs of docs/API-CONTRACTS.md that the admin reads. Amounts are strings ("15.00"), never numbers.

export type Page<T> = {
  content: T[];
  page: number;
  size: number;
  totalElements: number;
};

export type Role = 'MEMBER' | 'DRIVER' | 'ADMIN';
export type UserStatus = 'ACTIVE' | 'SUSPENDED';

export type User = {
  id: string;
  fullName: string;
  email: string;
  phone: string;
  roles: Role[];
  status: UserStatus;
};

export type Auth = {
  accessToken: string;
  tokenType: string;
  expiresInSeconds: number;
  user: User;
};

export type ApplicationStatus = 'PENDING' | 'APPROVED' | 'REJECTED';
export type VehicleType = 'MOTORCYCLE' | 'CAR';

export type AdminDriver = {
  id: string;
  userId: string;
  vehicleType: VehicleType;
  applicationStatus: ApplicationStatus;
  available: boolean;
  rejectionReason: string | null;
  fullName: string;
  email: string;
  phone: string;
};

export type BorrowingStatus = 'PENDING' | 'ACCEPTED' | 'REJECTED' | 'BORROWED' | 'RETURNING' | 'COMPLETED' | 'CANCELLED';

export type AdminBorrowing = {
  id: string;
  bookId: string;
  bookTitle: string;
  bookAuthor: string;
  ownerId: string;
  ownerName: string;
  borrowerId: string;
  borrowerName: string;
  status: BorrowingStatus;
  createdAt: string;
};

export type DeliveryType = 'OUTBOUND' | 'RETURN';
export type DeliveryStatus =
  | 'PENDING'
  | 'ASSIGNED'
  | 'PICKED_UP'
  | 'IN_TRANSIT'
  | 'DELIVERED'
  | 'COMPLETED'
  | 'CANCELLED'
  | 'FAILED';
export type PaymentStatus = 'PENDING' | 'PAID';

export type Delivery = {
  id: string;
  borrowingId: string;
  type: DeliveryType;
  bookTitle: string;
  senderName: string;
  recipientName: string;
  driverName: string | null;
  pickupAddress: string;
  destinationAddress: string;
  proposedPrice: string;
  currency: string;
  status: DeliveryStatus;
  paymentStatus: PaymentStatus;
  createdAt: string;
};

export type Pricing = {
  minimumPrice: string;
  currency: string;
  updatedAt: string;
};

export type IncidentCategory = 'BOOK_DAMAGED' | 'BOOK_LOST' | 'PERSON_ABSENT' | 'DELAY' | 'PAYMENT' | 'OTHER';
export type IncidentStatus = 'OPEN' | 'RESOLVED';
export type ReporterRole = 'OWNER' | 'BORROWER' | 'DRIVER';

export type AdminIncident = {
  id: string;
  borrowingId: string;
  deliveryId: string | null;
  category: IncidentCategory;
  description: string;
  status: IncidentStatus;
  resolution: string | null;
  createdAt: string;
  resolvedAt: string | null;
  reporterId: string;
  reporterName: string | null;
  reporterRole: ReporterRole | null;
  bookTitle: string | null;
};
