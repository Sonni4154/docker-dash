import { NestFactory } from '@nestjs/core';
import { WorkerModule } from './worker.module';
import { Logger } from '@nestjs/common';

async function bootstrap() {
  const logger = new Logger('Scheduler');
  const app = await NestFactory.createApplicationContext(WorkerModule);
  logger.log('Scheduler started successfully');
}
bootstrap().catch(err => {
  console.error('Scheduler failed to start:', err);
  process.exit(1);
});
