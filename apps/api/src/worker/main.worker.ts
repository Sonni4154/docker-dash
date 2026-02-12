import { NestFactory } from '@nestjs/core';
import { WorkerModule } from './worker.module';
import { Logger } from '@nestjs/common';

async function bootstrap() {
  const logger = new Logger('Worker');
  const app = await NestFactory.createApplicationContext(WorkerModule);
  logger.log('Worker started successfully');
}
bootstrap().catch(err => {
  console.error('Worker failed to start:', err);
  process.exit(1);
});
