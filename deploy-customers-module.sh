#!/usr/bin/env bash
set -euo pipefail

# ====================================================
# Deploy Customers Module (DTOs, Repository, Service, Controller)
# ====================================================

BASE_DIR="apps/api/src/modules/customers"

echo "📁 Creating directory structure..."
mkdir -p "$BASE_DIR"/{dto,repositories}

# ------------------------------------------------------------------
# 1. DTOs
# ------------------------------------------------------------------
echo "📝 Writing DTOs..."

cat > "$BASE_DIR/dto/create-customer.dto.ts" << 'EOF'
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
EOF

cat > "$BASE_DIR/dto/update-customer.dto.ts" << 'EOF'
import { PartialType } from '@nestjs/mapped-types';
import { CreateCustomerDto } from './create-customer.dto';

export class UpdateCustomerDto extends PartialType(CreateCustomerDto) {}
EOF

cat > "$BASE_DIR/dto/customer-response.dto.ts" << 'EOF'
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
EOF

# ------------------------------------------------------------------
# 2. Repository
# ------------------------------------------------------------------
echo "📝 Writing repository..."

cat > "$BASE_DIR/repositories/customer.repository.ts" << 'EOF'
import { Injectable } from '@nestjs/common';
import { db } from '../../../database/kysely';
import { sql } from 'kysely';
import { CreateCustomerDto, CreateCustomerContactDto, CreateCustomerLocationDto } from '../dto/create-customer.dto';
import { UpdateCustomerDto } from '../dto/update-customer.dto';

@Injectable()
export class CustomerRepository {
  // -----------------------------------------------------------------
  // Customer
  // -----------------------------------------------------------------
  async createCustomer(data: CreateCustomerDto, userId?: string) {
    const [customer] = await db
      .insertInto('customers')
      .values({
        ...data,
        created_by: userId,
        updated_by: userId,
        created_at: sql`NOW()`,
        updated_at: sql`NOW()`,
      })
      .returningAll()
      .execute();
    return customer;
  }

  async findCustomerById(id: string) {
    return db
      .selectFrom('customers')
      .selectAll()
      .where('id', '=', id)
      .where('is_deleted', '=', false)
      .executeTakeFirst();
  }

  async findCustomers(query: any) {
    const { page = 1, limit = 20, search, isActive = true, hasQB } = query;
    let baseQuery = db
      .selectFrom('customers')
      .selectAll()
      .where('is_deleted', '=', false);

    if (search) {
      baseQuery = baseQuery.where((eb) =>
        eb.or([
          eb('display_name', 'ilike', `%${search}%`),
          eb('company_name', 'ilike', `%${search}%`),
          eb('email', 'ilike', `%${search}%`),
        ]),
      );
    }

    if (isActive !== undefined) {
      baseQuery = baseQuery.where('is_active', '=', isActive === 'true');
    }

    if (hasQB === 'true') {
      baseQuery = baseQuery.where('qb_id', 'is not', null);
    } else if (hasQB === 'false') {
      baseQuery = baseQuery.where('qb_id', 'is', null);
    }

    const items = await baseQuery
      .orderBy('display_name', 'asc')
      .limit(limit)
      .offset((page - 1) * limit)
      .execute();

    const countResult = await db
      .selectFrom('customers')
      .where('is_deleted', '=', false)
      .select(db.fn.count('id').as('count'))
      .executeTakeFirst();

    return {
      items,
      total: Number(countResult?.count || 0),
      page,
      limit,
    };
  }

  async updateCustomer(id: string, data: UpdateCustomerDto, userId?: string) {
    const [customer] = await db
      .updateTable('customers')
      .set({
        ...data,
        updated_by: userId,
        updated_at: sql`NOW()`,
      })
      .where('id', '=', id)
      .where('is_deleted', '=', false)
      .returningAll()
      .execute();
    return customer;
  }

  async deleteCustomer(id: string, userId?: string) {
    await db
      .updateTable('customers')
      .set({
        is_active: false,
        is_deleted: true,
        deleted_at: sql`NOW()`,
        updated_by: userId,
        updated_at: sql`NOW()`,
      })
      .where('id', '=', id)
      .execute();
  }

  // -----------------------------------------------------------------
  // Contacts
  // -----------------------------------------------------------------
  async createContact(customerId: string, data: CreateCustomerContactDto, userId?: string) {
    if (data.is_primary) {
      await db
        .updateTable('customer_contacts')
        .set({ is_primary: false })
        .where('customer_id', '=', customerId)
        .execute();
    }

    const [contact] = await db
      .insertInto('customer_contacts')
      .values({
        customer_id: customerId,
        ...data,
        created_by: userId,
        updated_by: userId,
        created_at: sql`NOW()`,
        updated_at: sql`NOW()`,
      })
      .returningAll()
      .execute();
    return contact;
  }

  async findContactsByCustomerId(customerId: string) {
    return db
      .selectFrom('customer_contacts')
      .selectAll()
      .where('customer_id', '=', customerId)
      .where('is_active', '=', true)
      .execute();
  }

  async updateContact(contactId: string, data: Partial<CreateCustomerContactDto>, userId?: string) {
    if (data.is_primary) {
      const contact = await db
        .selectFrom('customer_contacts')
        .select('customer_id')
        .where('id', '=', contactId)
        .executeTakeFirst();
      if (contact) {
        await db
          .updateTable('customer_contacts')
          .set({ is_primary: false })
          .where('customer_id', '=', contact.customer_id)
          .execute();
      }
    }

    const [updated] = await db
      .updateTable('customer_contacts')
      .set({
        ...data,
        updated_by: userId,
        updated_at: sql`NOW()`,
      })
      .where('id', '=', contactId)
      .returningAll()
      .execute();
    return updated;
  }

  async deleteContact(contactId: string, userId?: string) {
    await db
      .updateTable('customer_contacts')
      .set({
        is_active: false,
        updated_by: userId,
        updated_at: sql`NOW()`,
      })
      .where('id', '=', contactId)
      .execute();
  }

  // -----------------------------------------------------------------
  // Locations
  // -----------------------------------------------------------------
  async createLocation(customerId: string, data: CreateCustomerLocationDto, userId?: string) {
    if (data.is_default) {
      await db
        .updateTable('customer_locations')
        .set({ is_default: false })
        .where('customer_id', '=', customerId)
        .execute();
    }

    const [location] = await db
      .insertInto('customer_locations')
      .values({
        customer_id: customerId,
        ...data,
        created_by: userId,
        updated_by: userId,
        created_at: sql`NOW()`,
        updated_at: sql`NOW()`,
      })
      .returningAll()
      .execute();
    return location;
  }

  async findLocationsByCustomerId(customerId: string) {
    return db
      .selectFrom('customer_locations')
      .selectAll()
      .where('customer_id', '=', customerId)
      .where('is_active', '=', true)
      .execute();
  }

  async updateLocation(locationId: string, data: Partial<CreateCustomerLocationDto>, userId?: string) {
    if (data.is_default) {
      const location = await db
        .selectFrom('customer_locations')
        .select('customer_id')
        .where('id', '=', locationId)
        .executeTakeFirst();
      if (location) {
        await db
          .updateTable('customer_locations')
          .set({ is_default: false })
          .where('customer_id', '=', location.customer_id)
          .execute();
      }
    }

    const [updated] = await db
      .updateTable('customer_locations')
      .set({
        ...data,
        updated_by: userId,
        updated_at: sql`NOW()`,
      })
      .where('id', '=', locationId)
      .returningAll()
      .execute();
    return updated;
  }

  async deleteLocation(locationId: string, userId?: string) {
    await db
      .updateTable('customer_locations')
      .set({
        is_active: false,
        updated_by: userId,
        updated_at: sql`NOW()`,
      })
      .where('id', '=', locationId)
      .execute();
  }

  // -----------------------------------------------------------------
  // QuickBooks sync status
  // -----------------------------------------------------------------
  async updateQuickBooksSyncStatus(customerId: string, qbId: string, syncToken?: string) {
    await db
      .updateTable('customers')
      .set({
        qb_id: qbId,
        qb_sync_token: syncToken,
        qb_synced_at: sql`NOW()`,
      })
      .where('id', '=', customerId)
      .execute();
  }
}
EOF

# ------------------------------------------------------------------
# 3. Service
# ------------------------------------------------------------------
echo "📝 Writing service..."

cat > "$BASE_DIR/customers.service.ts" << 'EOF'
import { Injectable, NotFoundException, BadRequestException, Logger } from '@nestjs/common';
import { CustomerRepository } from './repositories/customer.repository';
import { CreateCustomerDto } from './dto/create-customer.dto';
import { UpdateCustomerDto } from './dto/update-customer.dto';
import { QueueService } from '../../queue/queue.service';
import { db } from '../../database/kysely';

@Injectable()
export class CustomersService {
  private readonly logger = new Logger(CustomersService.name);

  constructor(
    private customerRepository: CustomerRepository,
    private queueService: QueueService,
  ) {}

  async create(createCustomerDto: CreateCustomerDto, userId: string) {
    const customer = await this.customerRepository.createCustomer(createCustomerDto, userId);

    if (createCustomerDto.contacts?.length) {
      for (const contact of createCustomerDto.contacts) {
        await this.customerRepository.createContact(customer.id, contact, userId);
      }
    }

    if (createCustomerDto.locations?.length) {
      for (const location of createCustomerDto.locations) {
        await this.customerRepository.createLocation(customer.id, location, userId);
      }
    }

    if (createCustomerDto.sync_to_quickbooks) {
      await this.queueService.addQuickBooksJob('sync-customer', {
        customerId: customer.id,
        operation: 'create',
        userId,
      });
      this.logger.debug(`Queued QuickBooks sync for customer ${customer.id}`);
    }

    return this.findOne(customer.id);
  }

  async findAll(query: any) {
    return this.customerRepository.findCustomers(query);
  }

  async findOne(id: string) {
    const customer = await this.customerRepository.findCustomerById(id);
    if (!customer) {
      throw new NotFoundException('Customer not found');
    }

    const [contacts, locations] = await Promise.all([
      this.customerRepository.findContactsByCustomerId(id),
      this.customerRepository.findLocationsByCustomerId(id),
    ]);

    return {
      ...customer,
      contacts,
      locations,
    };
  }

  async update(id: string, updateCustomerDto: UpdateCustomerDto, userId: string) {
    const customer = await this.customerRepository.findCustomerById(id);
    if (!customer) {
      throw new NotFoundException('Customer not found');
    }

    const updated = await this.customerRepository.updateCustomer(id, updateCustomerDto, userId);

    if (customer.qb_id) {
      await this.queueService.addQuickBooksJob('sync-customer', {
        customerId: id,
        qbId: customer.qb_id,
        operation: 'update',
        userId,
      });
    }

    return this.findOne(id);
  }

  async remove(id: string, userId: string) {
    const customer = await this.customerRepository.findCustomerById(id);
    if (!customer) {
      throw new NotFoundException('Customer not found');
    }

    const activeJobs = await db
      .selectFrom('jobs')
      .select('id')
      .where('customer_id', '=', id)
      .where('status', 'not in', ['completed', 'cancelled'])
      .execute();

    if (activeJobs.length > 0) {
      throw new BadRequestException('Cannot delete customer with active jobs');
    }

    await this.customerRepository.deleteCustomer(id, userId);
    return { success: true };
  }

  // ----- Contacts -----
  async addContact(customerId: string, createContactDto: any, userId: string) {
    await this.findOne(customerId);
    return this.customerRepository.createContact(customerId, createContactDto, userId);
  }

  async updateContact(contactId: string, updateContactDto: any, userId: string) {
    const contact = await this.customerRepository.updateContact(contactId, updateContactDto, userId);
    if (!contact) {
      throw new NotFoundException('Contact not found');
    }
    return contact;
  }

  async removeContact(contactId: string, userId: string) {
    await this.customerRepository.deleteContact(contactId, userId);
    return { success: true };
  }

  // ----- Locations -----
  async addLocation(customerId: string, createLocationDto: any, userId: string) {
    await this.findOne(customerId);
    return this.customerRepository.createLocation(customerId, createLocationDto, userId);
  }

  async updateLocation(locationId: string, updateLocationDto: any, userId: string) {
    const location = await this.customerRepository.updateLocation(locationId, updateLocationDto, userId);
    if (!location) {
      throw new NotFoundException('Location not found');
    }
    return location;
  }

  async removeLocation(locationId: string, userId: string) {
    await this.customerRepository.deleteLocation(locationId, userId);
    return { success: true };
  }

  // ----- QuickBooks Sync -----
  async syncToQuickBooks(customerId: string, userId: string) {
    const customer = await this.findOne(customerId);
    if (!customer.qb_id) {
      throw new BadRequestException('Customer is not connected to QuickBooks');
    }

    const jobId = await this.queueService.addQuickBooksJob('sync-customer', {
      customerId,
      qbId: customer.qb_id,
      operation: 'sync',
      userId,
    });

    return { jobId };
  }
}
EOF

# ------------------------------------------------------------------
# 4. Controller
# ------------------------------------------------------------------
echo "📝 Writing controller..."

cat > "$BASE_DIR/customers.controller.ts" << 'EOF'
import {
  Controller,
  Get,
  Post,
  Put,
  Delete,
  Body,
  Param,
  Query,
  UseGuards,
  HttpCode,
  HttpStatus,
} from '@nestjs/common';
import { CustomersService } from './customers.service';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { CreateCustomerDto } from './dto/create-customer.dto';
import { UpdateCustomerDto } from './dto/update-customer.dto';
import { Serialize } from '../../common/decorators/serialize.decorator';
import { CustomerResponseDto } from './dto/customer-response.dto';

@Controller('customers')
@UseGuards(JwtAuthGuard)
@Serialize(CustomerResponseDto)
export class CustomersController {
  constructor(private readonly customersService: CustomersService) {}

  @Post()
  async create(@Body() createCustomerDto: CreateCustomerDto, @CurrentUser() user: any) {
    return this.customersService.create(createCustomerDto, user.id);
  }

  @Get()
  async findAll(@Query() query: any) {
    return this.customersService.findAll(query);
  }

  @Get(':id')
  async findOne(@Param('id') id: string) {
    return this.customersService.findOne(id);
  }

  @Put(':id')
  async update(
    @Param('id') id: string,
    @Body() updateCustomerDto: UpdateCustomerDto,
    @CurrentUser() user: any,
  ) {
    return this.customersService.update(id, updateCustomerDto, user.id);
  }

  @Delete(':id')
  @HttpCode(HttpStatus.NO_CONTENT)
  async remove(@Param('id') id: string, @CurrentUser() user: any) {
    await this.customersService.remove(id, user.id);
  }

  // ----- Contacts -----
  @Post(':id/contacts')
  async addContact(
    @Param('id') id: string,
    @Body() createContactDto: any,
    @CurrentUser() user: any,
  ) {
    return this.customersService.addContact(id, createContactDto, user.id);
  }

  @Put('contacts/:contactId')
  async updateContact(
    @Param('contactId') contactId: string,
    @Body() updateContactDto: any,
    @CurrentUser() user: any,
  ) {
    return this.customersService.updateContact(contactId, updateContactDto, user.id);
  }

  @Delete('contacts/:contactId')
  @HttpCode(HttpStatus.NO_CONTENT)
  async removeContact(@Param('contactId') contactId: string, @CurrentUser() user: any) {
    await this.customersService.removeContact(contactId, user.id);
  }

  // ----- Locations -----
  @Post(':id/locations')
  async addLocation(
    @Param('id') id: string,
    @Body() createLocationDto: any,
    @CurrentUser() user: any,
  ) {
    return this.customersService.addLocation(id, createLocationDto, user.id);
  }

  @Put('locations/:locationId')
  async updateLocation(
    @Param('locationId') locationId: string,
    @Body() updateLocationDto: any,
    @CurrentUser() user: any,
  ) {
    return this.customersService.updateLocation(locationId, updateLocationDto, user.id);
  }

  @Delete('locations/:locationId')
  @HttpCode(HttpStatus.NO_CONTENT)
  async removeLocation(@Param('locationId') locationId: string, @CurrentUser() user: any) {
    await this.customersService.removeLocation(locationId, user.id);
  }

  // ----- QuickBooks -----
  @Post(':id/sync')
  async syncToQuickBooks(@Param('id') id: string, @CurrentUser() user: any) {
    return this.customersService.syncToQuickBooks(id, user.id);
  }
}
EOF

# ------------------------------------------------------------------
# 5. Module (replace placeholder)
# ------------------------------------------------------------------
echo "📝 Writing module..."

cat > "$BASE_DIR/customers.module.ts" << 'EOF'
import { Module } from '@nestjs/common';
import { CustomersController } from './customers.controller';
import { CustomersService } from './customers.service';
import { CustomerRepository } from './repositories/customer.repository';
import { QueueModule } from '../../queue/queue.module';

@Module({
  imports: [QueueModule],
  controllers: [CustomersController],
  providers: [CustomersService, CustomerRepository],
  exports: [CustomersService],
})
export class CustomersModule {}
EOF

# ------------------------------------------------------------------
# 6. Common decorators (if missing)
# ------------------------------------------------------------------
mkdir -p "apps/api/src/common/decorators"

if [ ! -f "apps/api/src/common/decorators/serialize.decorator.ts" ]; then
  echo "📝 Writing serialize.decorator.ts..."
  cat > "apps/api/src/common/decorators/serialize.decorator.ts" << 'EOF'
import { SetMetadata } from '@nestjs/common';
export const SERIALIZE_KEY = 'serialize';
export const Serialize = (dto: any) => SetMetadata(SERIALIZE_KEY, dto);
EOF
fi

if [ ! -f "apps/api/src/common/decorators/current-user.decorator.ts" ]; then
  echo "📝 Writing current-user.decorator.ts..."
  cat > "apps/api/src/common/decorators/current-user.decorator.ts" << 'EOF'
import { createParamDecorator, ExecutionContext } from '@nestjs/common';

export const CurrentUser = createParamDecorator(
  (data: unknown, ctx: ExecutionContext) => {
    const request = ctx.switchToHttp().getRequest();
    return request.user;
  },
);
EOF
fi

if [ ! -f "apps/api/src/common/decorators/public.decorator.ts" ]; then
  echo "📝 Writing public.decorator.ts..."
  cat > "apps/api/src/common/decorators/public.decorator.ts" << 'EOF'
import { SetMetadata } from '@nestjs/common';
export const IS_PUBLIC_KEY = 'isPublic';
export const Public = () => SetMetadata(IS_PUBLIC_KEY, true);
EOF
fi

# ------------------------------------------------------------------
# 7. Serialize interceptor (if missing)
# ------------------------------------------------------------------
mkdir -p "apps/api/src/common/interceptors"

if [ ! -f "apps/api/src/common/interceptors/serialize.interceptor.ts" ]; then
  echo "📝 Writing serialize.interceptor.ts..."
  cat > "apps/api/src/common/interceptors/serialize.interceptor.ts" << 'EOF'
import {
  CallHandler,
  ExecutionContext,
  Injectable,
  NestInterceptor,
} from '@nestjs/common';
import { map, Observable } from 'rxjs';
import { instanceToPlain } from 'class-transformer';

@Injectable()
export class SerializeInterceptor implements NestInterceptor {
  intercept(context: ExecutionContext, next: CallHandler): Observable<any> {
    return next.handle().pipe(
      map((data) => {
        return instanceToPlain(data);
      }),
    );
  }
}
EOF
fi

echo ""
echo "✅ Customers module deployed successfully!"
echo "👉 Next steps:"
echo "   1. Rebuild the API: docker-compose -f docker-compose.yml -f docker-compose.api.yml down api && docker-compose -f docker-compose.yml -f docker-compose.api.yml build --no-cache api && docker-compose -f docker-compose.yml -f docker-compose.api.yml up -d api"
echo "   2. Test with curl (use your JWT token from /auth/login)"
echo ""
