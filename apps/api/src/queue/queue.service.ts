import { Injectable } from '@nestjs/common';
import { InjectQueue } from '@nestjs/bullmq';
import { Queue } from 'bullmq';

@Injectable()
export class QueueService {
  constructor(
    @InjectQueue('quickbooks') private quickBooksQueue: Queue,
    @InjectQueue('google') private googleQueue: Queue,
    @InjectQueue('email') private emailQueue: Queue,
    @InjectQueue('geocoding') private geocodingQueue: Queue,
    @InjectQueue('reports') private reportsQueue: Queue,
  ) {}

  async addQuickBooksJob(name: string, data: any, options?: any) {
    const job = await this.quickBooksQueue.add(name, data, options);
    return job.id;
  }
}
