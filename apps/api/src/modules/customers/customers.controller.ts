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
