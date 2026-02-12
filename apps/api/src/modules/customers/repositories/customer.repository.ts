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
