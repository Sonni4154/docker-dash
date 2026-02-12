import { Expose, Type } from 'class-transformer';

export class CustomerContactResponseDto {
  @Expose()
  id: string;

  @Expose()
  first_name: string;

  @Expose()
  last_name: string;

  @Expose()
  email?: string;

  @Expose()
  phone?: string;

  @Expose()
  mobile?: string;

  @Expose()
  title?: string;

  @Expose()
  is_primary: boolean;

  @Expose()
  is_billing_contact: boolean;

  @Expose()
  is_service_contact: boolean;

  @Expose()
  created_at: Date;

  @Expose()
  updated_at: Date;
}

export class CustomerLocationResponseDto {
  @Expose()
  id: string;

  @Expose()
  location_name: string;

  @Expose()
  address_line1: string;

  @Expose()
  address_line2?: string;

  @Expose()
  city: string;

  @Expose()
  state: string;

  @Expose()
  postal_code: string;

  @Expose()
  country: string;

  @Expose()
  latitude?: number;

  @Expose()
  longitude?: number;

  @Expose()
  is_default: boolean;

  @Expose()
  created_at: Date;

  @Expose()
  updated_at: Date;
}

export class CustomerResponseDto {
  @Expose()
  id: string;

  @Expose()
  display_name: string;

  @Expose()
  company_name?: string;

  @Expose()
  email?: string;

  @Expose()
  phone?: string;

  @Expose()
  mobile?: string;

  @Expose()
  fax?: string;

  @Expose()
  website?: string;

  @Expose()
  address_line1?: string;

  @Expose()
  address_line2?: string;

  @Expose()
  city?: string;

  @Expose()
  state?: string;

  @Expose()
  postal_code?: string;

  @Expose()
  country?: string;

  @Expose()
  billing_address_same: boolean;

  @Expose()
  billing_address_line1?: string;

  @Expose()
  billing_address_line2?: string;

  @Expose()
  billing_city?: string;

  @Expose()
  billing_state?: string;

  @Expose()
  billing_postal_code?: string;

  @Expose()
  billing_country?: string;

  @Expose()
  tax_id?: string;

  @Expose()
  business_type?: string;

  @Expose()
  customer_type?: string;

  @Expose()
  source?: string;

  @Expose()
  is_active: boolean;

  @Expose()
  qb_id?: string;

  @Expose()
  qb_synced_at?: Date;

  @Expose()
  created_at: Date;

  @Expose()
  updated_at: Date;

  @Expose()
  @Type(() => CustomerContactResponseDto)
  contacts?: CustomerContactResponseDto[];

  @Expose()
  @Type(() => CustomerLocationResponseDto)
  locations?: CustomerLocationResponseDto[];
}
