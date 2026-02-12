import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { HealthController } from './health.controller';
import { DatabaseModule } from './database/database.module';
import { AuthModule } from './modules/auth/auth.module';
import { CustomersModule } from './modules/customers/customers.module';
import { QuickBooksModule } from './modules/quickbooks/quickbooks.module';
import { EmployeesModule } from './modules/employees/employees.module';
import { JobsModule } from './modules/jobs/jobs.module';
import { ScheduleModule } from './modules/schedule/schedule.module';
import { TimeclockModule } from './modules/timeclock/timeclock.module';
import { ReportsModule } from './modules/reports/reports.module';
import { LlmChangesModule } from './modules/llm-changes/llm-changes.module';
import { QueueModule } from './queue/queue.module';
import appConfig from './config/app.config';

@Module({
  imports: [
    ConfigModule.forRoot({
      isGlobal: true,
      load: [appConfig],
      envFilePath: '.env',
    }),
    DatabaseModule,
    QueueModule,
    AuthModule,
    CustomersModule,
    QuickBooksModule,
    EmployeesModule,
    JobsModule,
    ScheduleModule,
    TimeclockModule,
    ReportsModule,
    LlmChangesModule,
  ],
  controllers: [HealthController],
  providers: [],
})
export class AppModule {}
