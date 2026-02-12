import { IsEmail, IsOptional, IsString, IsBoolean, ValidateNested, IsObject } from 'class-validator';
import { Type } from 'class-transformer';

export class CreateCustomerContactDto {
  @IsString()
  first_name: string;

  @IsString()
  last_name: string;

  @IsEmail()
  @IsOptional()
  email?: string;

  @IsString()
  @IsOptional()
  phone?: string;

  @IsString()
  @IsOptional()
  mobile?: string;

  @IsString()
  @IsOptional()
  title?: string;

  @IsBoolean()
  @IsOptional()
  is_primary?: boolean;

  @IsBoolean()
  @IsOptional()
  is_billing_contact?: boolean;

  @IsBoolean()
  @IsOptional()
  is_service_contact?: boolean;
}

export class CreateCustomerLocationDto {
  @IsString()
  location_name: string;

  @IsString()
  address_line1: string;

  @IsString()
  @IsOptional()
  address_line2?: string;

  @IsString()
  city: string;

  @IsString()
  state: string;

  @IsString()
  postal_code: string;

  @IsString()
  @IsOptional()
  country?: string = 'USA';

  @IsBoolean()
  @IsOptional()
  is_default?: boolean;
}

export class CreateCustomerDto {
  @IsString()
  display_name: string;

  @IsString()
  @IsOptional()
  company_name?: string;

  @IsEmail()
  @IsOptional()
  email?: string;

  @IsString()
  @IsOptional()
  phone?: string;

  @IsString()
  @IsOptional()
  mobile?: string;

  @IsString()
  @IsOptional()
  fax?: string;

  @IsString()
  @IsOptional()
  website?: string;

  // Address
  @IsString()
  @IsOptional()
  address_line1?: string;

  @IsString()
  @IsOptional()
  address_line2?: string;

  @IsString()
  @IsOptional()
  city?: string;

  @IsString()
  @IsOptional()
  state?: string;

  @IsString()
  @IsOptional()
  postal_code?: string;

  @IsString()
  @IsOptional()
  country?: string;

  // Billing address
  @IsBoolean()
  @IsOptional()
  billing_address_same?: boolean = true;

  @IsString()
  @IsOptional()
  billing_address_line1?: string;

  @IsString()
  @IsOptional()
  billing_address_line2?: string;

  @IsString()
  @IsOptional()
  billing_city?: string;

  @IsString()
  @IsOptional()
  billing_state?: string;

  @IsString()
  @IsOptional()
  billing_postal_code?: string;

  @IsString()
  @IsOptional()
  billing_country?: string;

  @IsString()
  @IsOptional()
  tax_id?: string;

  @IsString()
  @IsOptional()
  business_type?: string;

  @IsString()
  @IsOptional()
  customer_type?: string;

  @IsString()
  @IsOptional()
  source?: string;

  @IsBoolean()
  @IsOptional()
  is_active?: boolean = true;

  @ValidateNested({ each: true })
  @Type(() => CreateCustomerContactDto)
  @IsOptional()
  contacts?: CreateCustomerContactDto[];

  @ValidateNested({ each: true })
  @Type(() => CreateCustomerLocationDto)
  @IsOptional()
  locations?: CreateCustomerLocationDto[];

  @IsBoolean()
  @IsOptional()
  sync_to_quickbooks?: boolean = false;
}
