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
