import { Kysely, PostgresDialect } from 'kysely';
import { Pool } from 'pg';
import { Database } from './types';

const dialect = new PostgresDialect({
  pool: new Pool({
    connectionString: process.env.DATABASE_URL,
    max: 20,
    idleTimeoutMillis: 30000,
    connectionTimeoutMillis: 2000,
  }),
});

export const db = new Kysely<Database>({
  dialect,
  log: process.env.NODE_ENV === 'development' ? ['query', 'error'] : ['error'],
});
