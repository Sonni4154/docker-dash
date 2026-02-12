#!/usr/bin/env bash
set -euo pipefail

# ====================================================================
# Sister Service Dashboard – Backend File Generator
# ====================================================================
# This script creates the entire backend codebase from scratch.
# Run it from the project root (where docker-compose.yml lives).
# ====================================================================

BACKEND_DIR="./apps/api"

echo "📁 Creating backend directory structure..."
mkdir -p "$BACKEND_DIR"/{migrations,src/{common/{decorators,guards,filters,interceptors},config,database/{repositories,types},modules,queue/{processors,jobs},worker}}
mkdir -p "$BACKEND_DIR"/src/modules/{auth,quickbooks,customers,employees,jobs,schedule,timeclock,google,reports,llm-changes}

# --------------------------------------------------------------------
# 1. Root configuration files
# --------------------------------------------------------------------
echo "📝 Writing root configuration files..."

# package.json
cat > "$BACKEND_DIR/package.json" << 'EOF'
{
  "name": "sister-service-api",
  "version": "0.1.0",
  "description": "Sister Service Dashboard API",
  "scripts": {
    "build": "nest build",
    "start": "nest start",
    "start:dev": "nest start --watch",
    "start:debug": "nest start --debug --watch",
    "start:prod": "node dist/main",
    "start:worker": "node dist/worker/main.worker.js",
    "start:worker:dev": "ts-node -r tsconfig-paths/register src/worker/main.worker.ts",
    "start:scheduler": "node dist/worker/scheduler.js",
    "start:scheduler:dev": "ts-node -r tsconfig-paths/register src/worker/scheduler.ts",
    "migrate:up": "DATABASE_URL=${DATABASE_URL:-postgresql://qb_api:qb_api_password@postgres_api:5432/qb_quickbooks_mirror} node-pg-migrate up",
    "migrate:down": "DATABASE_URL=${DATABASE_URL:-postgresql://qb_api:qb_api_password@postgres_api:5432/qb_quickbooks_mirror} node-pg-migrate down",
    "migrate:create": "node-pg-migrate create",
    "lint": "eslint \"{src,apps,libs,test}/**/*.ts\" --fix",
    "test": "jest"
  },
  "dependencies": {
    "@nestjs/common": "^10.4.0",
    "@nestjs/core": "^10.4.0",
    "@nestjs/platform-express": "^10.4.0",
    "@nestjs/config": "^3.2.0",
    "@nestjs/axios": "^3.0.2",
    "@nestjs/bullmq": "^10.2.0",
    "@nestjs/jwt": "^10.2.0",
    "@nestjs/passport": "^10.0.3",
    "@nestjs/terminus": "^10.2.3",
    "@nestjs/throttler": "^5.1.2",
    "@willsoto/nestjs-prometheus": "^6.0.0",
    "bullmq": "^5.8.0",
    "ioredis": "^5.4.1",
    "pg": "^8.12.0",
    "kysely": "^0.27.3",
    "node-pg-migrate": "^7.3.2",
    "class-validator": "^0.14.1",
    "class-transformer": "^0.5.1",
    "zod": "^3.23.8",
    "passport": "^0.7.0",
    "passport-jwt": "^4.0.1",
    "passport-local": "^1.0.0",
    "bcrypt": "^5.1.1",
    "helmet": "^7.1.0",
    "cors": "^2.8.5",
    "axios": "^1.7.2",
    "open": "^10.1.0",
    "pino": "^9.3.0",
    "pino-pretty": "^11.2.0",
    "prom-client": "^15.1.0",
    "dotenv": "^16.4.5",
    "rxjs": "^7.8.1",
    "reflect-metadata": "^0.2.2"
  },
  "devDependencies": {
    "@nestjs/cli": "^10.4.0",
    "@nestjs/schematics": "^10.1.0",
    "@nestjs/testing": "^10.4.0",
    "@types/node": "^20.14.0",
    "@types/express": "^4.17.21",
    "@types/passport-jwt": "^4.0.1",
    "@types/passport-local": "^1.0.38",
    "@types/bcrypt": "^5.0.2",
    "@types/supertest": "^6.0.2",
    "@types/jest": "^29.5.12",
    "@typescript-eslint/eslint-plugin": "^7.13.0",
    "@typescript-eslint/parser": "^7.13.0",
    "eslint": "^8.57.0",
    "eslint-config-prettier": "^9.1.0",
    "eslint-plugin-prettier": "^5.1.3",
    "prettier": "^3.3.2",
    "jest": "^29.7.0",
    "ts-jest": "^29.1.5",
    "supertest": "^7.0.0",
    "ts-loader": "^9.5.1",
    "ts-node": "^10.9.2",
    "tsconfig-paths": "^4.2.0",
    "typescript": "^5.4.5"
  }
}
EOF

# tsconfig.json
cat > "$BACKEND_DIR/tsconfig.json" << 'EOF'
{
  "compilerOptions": {
    "module": "commonjs",
    "declaration": true,
    "removeComments": true,
    "emitDecoratorMetadata": true,
    "experimentalDecorators": true,
    "allowSyntheticDefaultImports": true,
    "target": "ES2021",
    "sourceMap": true,
    "outDir": "./dist",
    "baseUrl": "./",
    "incremental": true,
    "skipLibCheck": true,
    "strictNullChecks": false,
    "noImplicitAny": false,
    "strictBindCallApply": false,
    "forceConsistentCasingInFileNames": false,
    "noFallthroughCasesInSwitch": false
  }
}
EOF

# nest-cli.json
cat > "$BACKEND_DIR/nest-cli.json" << 'EOF'
{
  "$schema": "https://json.schemastore.org/nest-cli",
  "collection": "@nestjs/schematics",
  "sourceRoot": "src",
  "compilerOptions": {
    "deleteOutDir": true,
    "webpack": false
  }
}
EOF

# database.json (node-pg-migrate config) – now uses DATABASE_URL from env
cat > "$BACKEND_DIR/database.json" << 'EOF'
{
  "databaseUrl": {
    "value": "DATABASE_URL",
    "fromEnv": true
  },
  "migrationsTable": "pgmigrations",
  "dir": "migrations",
  "schema": "public"
}
EOF

# Dockerfile (already in your project, but we ensure it's present)
cat > "$BACKEND_DIR/Dockerfile" << 'EOF'
FROM node:22-alpine AS base
WORKDIR /app
RUN apk add --no-cache curl
COPY package*.json ./
RUN npm ci

FROM base AS development
WORKDIR /app
COPY . .
RUN npm install
EXPOSE 3000
CMD ["npm", "run", "start:dev"]

FROM base AS builder
WORKDIR /app
COPY . .
RUN npm run build

FROM node:22-alpine AS production
WORKDIR /app
RUN apk add --no-cache curl
COPY package*.json ./
RUN npm ci --omit=dev
COPY --from=builder /app/dist ./dist
COPY --from=builder /app/migrations ./migrations
RUN addgroup -g 1001 -S nodejs && \
    adduser -S nodejs -u 1001 && \
    chown -R nodejs:nodejs /app
USER nodejs
HEALTHCHECK --interval=30s --timeout=3s --start-period=40s --retries=3 \
  CMD node -e "require('http').get('http://localhost:${PORT:-3000}/health', (r) => {if(r.statusCode===200)process.exit(0);process.exit(1)}).on('error',()=>process.exit(1))"
EXPOSE 3000
CMD ["node", "dist/main.js"]
EOF

# --------------------------------------------------------------------
# 2. Migration files (001-004) – with fixed immutable index in 001
# --------------------------------------------------------------------
echo "📝 Writing database migrations..."

# 001_initial_schema.sql (FIXED: DATE() index -> AT TIME ZONE 'UTC'::date)
cat > "$BACKEND_DIR/migrations/001_initial_schema.sql" << 'EOF'
-- =====================================================
-- PART 1: EXTENSIONS AND ENUMS
-- =====================================================
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "pg_stat_statements";

CREATE TYPE user_role AS ENUM ('admin','manager','dispatcher','field_supervisor','technician','accountant','viewer');
CREATE TYPE employment_status AS ENUM ('active','inactive','on_leave','terminated','onboarding');
CREATE TYPE time_entry_type AS ENUM ('clock_in','clock_out','break_start','break_end','lunch_start','lunch_end','travel_start','travel_end');
CREATE TYPE job_status AS ENUM ('scheduled','dispatched','en_route','on_site','in_progress','completed','cancelled','rescheduled','pending_review');

-- =====================================================
-- PART 2: CORE AUTHENTICATION TABLES
-- =====================================================
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR(255) UNIQUE NOT NULL,
    phone VARCHAR(50),
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    password_hash VARCHAR(255),
    auth_provider VARCHAR(50) DEFAULT 'local',
    auth_provider_id VARCHAR(255),
    avatar_url TEXT,
    timezone VARCHAR(100) DEFAULT 'America/New_York',
    locale VARCHAR(10) DEFAULT 'en-US',
    role user_role NOT NULL DEFAULT 'technician',
    is_active BOOLEAN DEFAULT true,
    email_verified BOOLEAN DEFAULT false,
    phone_verified BOOLEAN DEFAULT false,
    mfa_enabled BOOLEAN DEFAULT false,
    mfa_secret VARCHAR(255),
    last_login_at TIMESTAMPTZ,
    last_login_ip INET,
    login_count INTEGER DEFAULT 0,
    password_changed_at TIMESTAMPTZ,
    preferences JSONB DEFAULT '{}'::jsonb,
    metadata JSONB DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,
    CONSTRAINT valid_email CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')
);
CREATE INDEX idx_users_email ON users(email) WHERE deleted_at IS NULL;
CREATE INDEX idx_users_role ON users(role) WHERE is_active = true;
CREATE INDEX idx_users_created_at ON users(created_at);
CREATE INDEX idx_users_deleted_at ON users(deleted_at) WHERE deleted_at IS NOT NULL;
CREATE INDEX idx_users_name ON users(last_name, first_name);
CREATE INDEX idx_users_metadata_gin ON users USING GIN (metadata);
COMMENT ON TABLE users IS 'System users with authentication and profile information';

CREATE TABLE IF NOT EXISTS user_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token VARCHAR(500) UNIQUE NOT NULL,
    refresh_token VARCHAR(500) UNIQUE,
    user_agent TEXT,
    ip_address INET,
    device_id VARCHAR(255),
    device_name VARCHAR(255),
    expires_at TIMESTAMPTZ NOT NULL,
    refresh_expires_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    last_activity_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    is_active BOOLEAN DEFAULT true,
    revoked_at TIMESTAMPTZ,
    revoked_reason VARCHAR(255)
);
CREATE INDEX idx_user_sessions_user_id ON user_sessions(user_id);
CREATE INDEX idx_user_sessions_token ON user_sessions(token);
CREATE INDEX idx_user_sessions_expires ON user_sessions(expires_at) WHERE is_active = true;
CREATE INDEX idx_user_sessions_last_activity ON user_sessions(last_activity_at) WHERE is_active = true;

CREATE TABLE IF NOT EXISTS password_reset_tokens (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token VARCHAR(255) UNIQUE NOT NULL,
    expires_at TIMESTAMPTZ NOT NULL,
    used_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by_ip INET
);
CREATE INDEX idx_password_reset_tokens_token ON password_reset_tokens(token);
CREATE INDEX idx_password_reset_tokens_user ON password_reset_tokens(user_id);
CREATE INDEX idx_password_reset_tokens_expires ON password_reset_tokens(expires_at) WHERE used_at IS NULL;

-- =====================================================
-- PART 3: EMPLOYEE MANAGEMENT
-- =====================================================
CREATE TABLE IF NOT EXISTS employees (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID UNIQUE NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    employee_number VARCHAR(50) UNIQUE,
    employment_status employment_status NOT NULL DEFAULT 'active',
    hire_date DATE NOT NULL DEFAULT CURRENT_DATE,
    termination_date DATE,
    job_title VARCHAR(100),
    department VARCHAR(100),
    reports_to UUID REFERENCES employees(id) ON DELETE SET NULL,
    pay_type VARCHAR(50) NOT NULL DEFAULT 'hourly',
    pay_rate DECIMAL(10,2),
    pay_frequency VARCHAR(50) DEFAULT 'biweekly',
    default_location_id UUID,
    work_phone VARCHAR(50),
    work_email VARCHAR(255),
    skills TEXT[],
    certifications JSONB DEFAULT '[]'::jsonb,
    preferences JSONB DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    metadata JSONB DEFAULT '{}'::jsonb
);
CREATE INDEX idx_employees_user_id ON employees(user_id);
CREATE INDEX idx_employees_status ON employees(employment_status);
CREATE INDEX idx_employees_reports_to ON employees(reports_to);
CREATE INDEX idx_employees_employee_number ON employees(employee_number);
CREATE INDEX idx_employees_skills_gin ON employees USING GIN (skills);
CREATE INDEX idx_employees_certifications_gin ON employees USING GIN (certifications);
COMMENT ON TABLE employees IS 'Employee-specific information extending users table';

-- =====================================================
-- PART 4: CUSTOMER MANAGEMENT
-- =====================================================
CREATE TABLE IF NOT EXISTS customers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_name VARCHAR(255),
    display_name VARCHAR(500) NOT NULL,
    email VARCHAR(255),
    phone VARCHAR(50),
    mobile VARCHAR(50),
    fax VARCHAR(50),
    website VARCHAR(255),
    address_line1 VARCHAR(255),
    address_line2 VARCHAR(255),
    city VARCHAR(100),
    state VARCHAR(50),
    postal_code VARCHAR(20),
    country VARCHAR(100) DEFAULT 'USA',
    billing_address_same BOOLEAN DEFAULT true,
    billing_address_line1 VARCHAR(255),
    billing_address_line2 VARCHAR(255),
    billing_city VARCHAR(100),
    billing_state VARCHAR(50),
    billing_postal_code VARCHAR(20),
    billing_country VARCHAR(100) DEFAULT 'USA',
    tax_id VARCHAR(100),
    business_type VARCHAR(100),
    customer_type VARCHAR(50),
    source VARCHAR(50),
    is_active BOOLEAN DEFAULT true,
    is_deleted BOOLEAN DEFAULT false,
    qb_id VARCHAR(255),
    qb_sync_token VARCHAR(255),
    qb_synced_at TIMESTAMPTZ,
    qb_raw_data JSONB,
    notes TEXT,
    metadata JSONB DEFAULT '{}'::jsonb,
    created_by UUID REFERENCES users(id) ON DELETE SET NULL,
    updated_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,
    CONSTRAINT customers_qb_id_unique UNIQUE (qb_id)
);
CREATE INDEX idx_customers_company_name ON customers(company_name);
CREATE INDEX idx_customers_display_name ON customers(display_name);
CREATE INDEX idx_customers_email ON customers(email);
CREATE INDEX idx_customers_phone ON customers(phone);
CREATE INDEX idx_customers_city_state ON customers(city, state);
CREATE INDEX idx_customers_qb_id ON customers(qb_id) WHERE qb_id IS NOT NULL;
CREATE INDEX idx_customers_active ON customers(is_active) WHERE is_deleted = false;
CREATE INDEX idx_customers_deleted ON customers(deleted_at) WHERE deleted_at IS NOT NULL;
CREATE INDEX idx_customers_created_at ON customers(created_at);
CREATE INDEX idx_customers_metadata_gin ON customers USING GIN (metadata);
CREATE INDEX idx_customers_qb_raw_gin ON customers USING GIN (qb_raw_data) WHERE qb_raw_data IS NOT NULL;

CREATE TABLE IF NOT EXISTS customer_contacts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id UUID NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255),
    phone VARCHAR(50),
    mobile VARCHAR(50),
    title VARCHAR(100),
    department VARCHAR(100),
    is_primary BOOLEAN DEFAULT false,
    is_billing_contact BOOLEAN DEFAULT false,
    is_service_contact BOOLEAN DEFAULT false,
    preferred_contact_method VARCHAR(50),
    preferred_language VARCHAR(10) DEFAULT 'en',
    is_active BOOLEAN DEFAULT true,
    notes TEXT,
    metadata JSONB DEFAULT '{}'::jsonb,
    created_by UUID REFERENCES users(id) ON DELETE SET NULL,
    updated_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_customer_contacts_customer ON customer_contacts(customer_id);
CREATE INDEX idx_customer_contacts_email ON customer_contacts(email);
CREATE INDEX idx_customer_contacts_name ON customer_contacts(last_name, first_name);
CREATE INDEX idx_customer_contacts_primary ON customer_contacts(customer_id) WHERE is_primary = true;

CREATE TABLE IF NOT EXISTS customer_locations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id UUID NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
    location_name VARCHAR(255) NOT NULL,
    address_line1 VARCHAR(255) NOT NULL,
    address_line2 VARCHAR(255),
    city VARCHAR(100) NOT NULL,
    state VARCHAR(50) NOT NULL,
    postal_code VARCHAR(20) NOT NULL,
    country VARCHAR(100) DEFAULT 'USA',
    latitude DECIMAL(10,8),
    longitude DECIMAL(11,8),
    access_code VARCHAR(100),
    access_instructions TEXT,
    parking_info TEXT,
    square_footage INTEGER,
    number_of_rooms INTEGER,
    number_of_bathrooms INTEGER,
    floor_type VARCHAR(100),
    special_requirements TEXT,
    is_active BOOLEAN DEFAULT true,
    is_default BOOLEAN DEFAULT false,
    notes TEXT,
    metadata JSONB DEFAULT '{}'::jsonb,
    created_by UUID REFERENCES users(id) ON DELETE SET NULL,
    updated_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_customer_locations_customer ON customer_locations(customer_id);
CREATE INDEX idx_customer_locations_city_state ON customer_locations(city, state);
CREATE INDEX idx_customer_locations_coords ON customer_locations(latitude, longitude);
CREATE INDEX idx_customer_locations_default ON customer_locations(customer_id) WHERE is_default = true;

-- =====================================================
-- PART 5: TIME CLOCK SYSTEM
-- =====================================================
CREATE TABLE IF NOT EXISTS time_clock_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    entry_type time_entry_type NOT NULL,
    entry_time TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    latitude DECIMAL(10,8),
    longitude DECIMAL(11,8),
    location_name VARCHAR(255),
    device_type VARCHAR(50),
    device_id VARCHAR(255),
    ip_address INET,
    user_agent TEXT,
    job_id UUID,
    customer_location_id UUID REFERENCES customer_locations(id) ON DELETE SET NULL,
    approved_by UUID REFERENCES users(id) ON DELETE SET NULL,
    approved_at TIMESTAMPTZ,
    approval_status VARCHAR(50) DEFAULT 'pending',
    adjusted_by UUID REFERENCES users(id) ON DELETE SET NULL,
    adjusted_at TIMESTAMPTZ,
    adjustment_reason TEXT,
    original_entry_time TIMESTAMPTZ,
    notes TEXT,
    metadata JSONB DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_time_clock_employee ON time_clock_entries(employee_id);
CREATE INDEX idx_time_clock_entry_time ON time_clock_entries(entry_time);
CREATE INDEX idx_time_clock_entry_type ON time_clock_entries(entry_type);
CREATE INDEX idx_time_clock_job ON time_clock_entries(job_id);
CREATE INDEX idx_time_clock_approval_status ON time_clock_entries(approval_status);
CREATE INDEX idx_time_clock_location ON time_clock_entries(latitude, longitude);
-- FIXED: Use UTC conversion to make the expression IMMUTABLE
CREATE INDEX idx_time_clock_employee_date ON time_clock_entries(employee_id, (entry_time AT TIME ZONE 'UTC')::date);

CREATE TABLE IF NOT EXISTS time_off_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    request_type VARCHAR(50) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    hours_requested DECIMAL(5,2),
    reason TEXT,
    attachment_url TEXT,
    status VARCHAR(50) NOT NULL DEFAULT 'pending',
    requested_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    reviewed_by UUID REFERENCES users(id) ON DELETE SET NULL,
    reviewed_at TIMESTAMPTZ,
    review_notes TEXT,
    metadata JSONB DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_dates CHECK (end_date >= start_date)
);
CREATE INDEX idx_time_off_requests_employee ON time_off_requests(employee_id);
CREATE INDEX idx_time_off_requests_dates ON time_off_requests(start_date, end_date);
CREATE INDEX idx_time_off_requests_status ON time_off_requests(status);
CREATE INDEX idx_time_off_requests_employee_status ON time_off_requests(employee_id, status);

-- =====================================================
-- PART 6: INTERNAL NOTES SYSTEM
-- =====================================================
CREATE TABLE IF NOT EXISTS internal_notes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    entity_type VARCHAR(50) NOT NULL,
    entity_id UUID NOT NULL,
    content TEXT NOT NULL,
    is_private BOOLEAN DEFAULT false,
    is_pinned BOOLEAN DEFAULT false,
    pinned_by UUID REFERENCES users(id) ON DELETE SET NULL,
    pinned_at TIMESTAMPTZ,
    mentions JSONB DEFAULT '[]'::jsonb,
    created_by UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    updated_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);
CREATE INDEX idx_internal_notes_entity ON internal_notes(entity_type, entity_id);
CREATE INDEX idx_internal_notes_created_by ON internal_notes(created_by);
CREATE INDEX idx_internal_notes_created_at ON internal_notes(created_at);
CREATE INDEX idx_internal_notes_pinned ON internal_notes(is_pinned) WHERE is_pinned = true;
CREATE INDEX idx_internal_notes_mentions_gin ON internal_notes USING GIN (mentions);
CREATE INDEX idx_internal_notes_deleted ON internal_notes(deleted_at) WHERE deleted_at IS NOT NULL;

-- =====================================================
-- PART 7: AUDIT LOGGING
-- =====================================================
CREATE TABLE IF NOT EXISTS audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    user_email VARCHAR(255),
    impersonated_by UUID REFERENCES users(id) ON DELETE SET NULL,
    action VARCHAR(100) NOT NULL,
    entity_type VARCHAR(50) NOT NULL,
    entity_id UUID,
    entity_display_name VARCHAR(500),
    ip_address INET,
    user_agent TEXT,
    request_path VARCHAR(500),
    request_method VARCHAR(10),
    old_values JSONB,
    new_values JSONB,
    diff JSONB,
    session_id UUID REFERENCES user_sessions(id) ON DELETE SET NULL,
    api_key_id VARCHAR(255),
    metadata JSONB DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_audit_logs_user_id ON audit_logs(user_id);
CREATE INDEX idx_audit_logs_entity ON audit_logs(entity_type, entity_id);
CREATE INDEX idx_audit_logs_action ON audit_logs(action);
CREATE INDEX idx_audit_logs_created_at ON audit_logs(created_at);
CREATE INDEX idx_audit_logs_created_at_date ON audit_logs(DATE(created_at));
CREATE INDEX idx_audit_logs_metadata_gin ON audit_logs USING GIN (metadata);
CREATE INDEX idx_audit_logs_old_new_gin ON audit_logs USING GIN (old_values) WHERE old_values IS NOT NULL;
CREATE INDEX idx_audit_logs_new_gin ON audit_logs USING GIN (new_values) WHERE new_values IS NOT NULL;

-- =====================================================
-- PART 8: SYSTEM CONFIGURATION
-- =====================================================
CREATE TABLE IF NOT EXISTS system_settings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    key VARCHAR(255) UNIQUE NOT NULL,
    value JSONB NOT NULL,
    description TEXT,
    category VARCHAR(100) DEFAULT 'general',
    is_encrypted BOOLEAN DEFAULT false,
    updated_by UUID REFERENCES users(id) ON DELETE SET NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_system_settings_key ON system_settings(key);
CREATE INDEX idx_system_settings_category ON system_settings(category);

INSERT INTO system_settings (key, value, description, category) VALUES
('app.name', '"Sister Service Dashboard"', 'Application name', 'general'),
('app.timezone', '"America/New_York"', 'Default timezone', 'general'),
('app.date_format', '"MM/DD/YYYY"', 'Default date format', 'general'),
('app.currency', '"USD"', 'Default currency', 'general'),
('time_clock.grace_period_minutes', '5', 'Grace period for clock in/out', 'time_clock'),
('time_clock.auto_approve_threshold_hours', '40', 'Hours threshold for auto-approval', 'time_clock'),
('notifications.email_enabled', 'true', 'Enable email notifications', 'notifications'),
('notifications.sms_enabled', 'false', 'Enable SMS notifications', 'notifications'),
('quickbooks.sync_frequency_minutes', '60', 'QuickBooks sync frequency', 'integrations');

-- =====================================================
-- PART 9: FUNCTIONS AND TRIGGERS
-- =====================================================
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_employees_updated_at BEFORE UPDATE ON employees FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_customers_updated_at BEFORE UPDATE ON customers FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_customer_contacts_updated_at BEFORE UPDATE ON customer_contacts FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_customer_locations_updated_at BEFORE UPDATE ON customer_locations FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_time_clock_entries_updated_at BEFORE UPDATE ON time_clock_entries FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_time_off_requests_updated_at BEFORE UPDATE ON time_off_requests FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_internal_notes_updated_at BEFORE UPDATE ON internal_notes FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE OR REPLACE FUNCTION audit_trigger_function()
RETURNS TRIGGER AS $$
DECLARE
    v_old_values JSONB;
    v_new_values JSONB;
    v_diff JSONB;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_old_values = to_jsonb(OLD);
        INSERT INTO audit_logs (user_id, action, entity_type, entity_id, entity_display_name, old_values, created_at)
        VALUES (NULL, 'DELETE', TG_TABLE_NAME, OLD.id,
                CASE WHEN TG_TABLE_NAME = 'users' THEN OLD.email
                     WHEN TG_TABLE_NAME = 'customers' THEN OLD.display_name
                     ELSE OLD.id::text END,
                v_old_values, NOW());
        RETURN OLD;
    ELSIF TG_OP = 'INSERT' THEN
        v_new_values = to_jsonb(NEW);
        INSERT INTO audit_logs (user_id, action, entity_type, entity_id, entity_display_name, new_values, created_at)
        VALUES (NULL, 'INSERT', TG_TABLE_NAME, NEW.id,
                CASE WHEN TG_TABLE_NAME = 'users' THEN NEW.email
                     WHEN TG_TABLE_NAME = 'customers' THEN NEW.display_name
                     ELSE NEW.id::text END,
                v_new_values, NOW());
        RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
        v_old_values = to_jsonb(OLD);
        v_new_values = to_jsonb(NEW);
        IF v_old_values != v_new_values THEN
            INSERT INTO audit_logs (user_id, action, entity_type, entity_id, entity_display_name, old_values, new_values, diff, created_at)
            VALUES (NULL, 'UPDATE', TG_TABLE_NAME, NEW.id,
                    CASE WHEN TG_TABLE_NAME = 'users' THEN NEW.email
                         WHEN TG_TABLE_NAME = 'customers' THEN NEW.display_name
                         ELSE NEW.id::text END,
                    v_old_values, v_new_values,
                    jsonb_build_object('changed_fields', (
                        SELECT jsonb_object_agg(key, jsonb_build_object('old', v_old_values->key, 'new', v_new_values->key))
                        FROM jsonb_each(v_new_values)
                        WHERE v_old_values->key IS DISTINCT FROM v_new_values->key
                    )), NOW());
        END IF;
        RETURN NEW;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER audit_users AFTER INSERT OR UPDATE OR DELETE ON users FOR EACH ROW EXECUTE FUNCTION audit_trigger_function();
CREATE TRIGGER audit_customers AFTER INSERT OR UPDATE OR DELETE ON customers FOR EACH ROW EXECUTE FUNCTION audit_trigger_function();
CREATE TRIGGER audit_employees AFTER INSERT OR UPDATE OR DELETE ON employees FOR EACH ROW EXECUTE FUNCTION audit_trigger_function();

-- =====================================================
-- PART 10: INITIAL DATA
-- =====================================================
INSERT INTO users (id, email, first_name, last_name, password_hash, role, email_verified, is_active)
VALUES (gen_random_uuid(), 'admin@sisterservice.com', 'System', 'Administrator', crypt('Admin123!', gen_salt('bf')), 'admin', true, true);

INSERT INTO employees (user_id, employee_number, job_title, department, employment_status, hire_date)
VALUES ((SELECT id FROM users WHERE email = 'admin@sisterservice.com'), 'ADMIN-001', 'System Administrator', 'IT', 'active', CURRENT_DATE);
EOF

# 002_quickbooks_sync.sql – shortened version (raw JSONB tables)
cat > "$BACKEND_DIR/migrations/002_quickbooks_sync.sql" << 'EOF'
-- QuickBooks Mirroring Schema with Raw JSONB Preservation
CREATE TABLE IF NOT EXISTS quickbooks_tokens (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    realm_id VARCHAR(255) NOT NULL UNIQUE,
    access_token TEXT NOT NULL,
    refresh_token TEXT NOT NULL,
    token_type VARCHAR(50) NOT NULL DEFAULT 'bearer',
    expires_at TIMESTAMPTZ NOT NULL,
    refresh_token_expires_at TIMESTAMPTZ,
    scope TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    last_refresh_attempt TIMESTAMPTZ,
    refresh_error TEXT,
    refresh_count INTEGER DEFAULT 0,
    company_name VARCHAR(255),
    company_email VARCHAR(255),
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_by UUID REFERENCES users(id) ON DELETE SET NULL
);
CREATE INDEX idx_quickbooks_tokens_realm_id ON quickbooks_tokens(realm_id);
CREATE INDEX idx_quickbooks_tokens_expires_at ON quickbooks_tokens(expires_at) WHERE is_active = true;

CREATE TABLE IF NOT EXISTS quickbooks_sync_state (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    realm_id VARCHAR(255) NOT NULL REFERENCES quickbooks_tokens(realm_id) ON DELETE CASCADE,
    entity_type VARCHAR(50) NOT NULL,
    full_sync_completed_at TIMESTAMPTZ,
    last_sync_token VARCHAR(255),
    last_sync_timestamp TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    next_sync_cursor VARCHAR(255),
    sync_duration_ms INTEGER,
    records_processed INTEGER DEFAULT 0,
    error_details JSONB,
    sync_frequency_minutes INTEGER DEFAULT 60,
    is_locked BOOLEAN DEFAULT false,
    locked_until TIMESTAMPTZ,
    locked_by VARCHAR(255),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(realm_id, entity_type)
);

CREATE TABLE IF NOT EXISTS quickbooks_customers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    qb_id VARCHAR(255) NOT NULL,
    realm_id VARCHAR(255) NOT NULL REFERENCES quickbooks_tokens(realm_id) ON DELETE CASCADE,
    sync_token VARCHAR(255),
    display_name VARCHAR(500),
    company_name VARCHAR(500),
    email VARCHAR(255),
    phone VARCHAR(50),
    is_active BOOLEAN DEFAULT true,
    is_deleted BOOLEAN DEFAULT false,
    raw_body JSONB NOT NULL,
    raw_meta JSONB,
    version INTEGER NOT NULL DEFAULT 1,
    previous_version_id UUID,
    qb_created_at TIMESTAMPTZ,
    qb_updated_at TIMESTAMPTZ,
    synced_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(realm_id, qb_id),
    FOREIGN KEY (previous_version_id) REFERENCES quickbooks_customers(id) ON DELETE SET NULL
);
CREATE INDEX idx_qb_customers_raw_gin ON quickbooks_customers USING GIN (raw_body);
CREATE INDEX idx_qb_customers_qb_id ON quickbooks_customers(qb_id);
CREATE INDEX idx_qb_customers_realm_id ON quickbooks_customers(realm_id);
CREATE INDEX idx_qb_customers_display_name ON quickbooks_customers(display_name);
CREATE INDEX idx_qb_customers_email ON quickbooks_customers(email);
CREATE INDEX idx_qb_customers_updated_at ON quickbooks_customers(qb_updated_at);

CREATE TABLE IF NOT EXISTS quickbooks_invoices (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    qb_id VARCHAR(255) NOT NULL,
    realm_id VARCHAR(255) NOT NULL REFERENCES quickbooks_tokens(realm_id) ON DELETE CASCADE,
    sync_token VARCHAR(255),
    doc_number VARCHAR(255),
    customer_qb_id VARCHAR(255) NOT NULL,
    customer_display_name VARCHAR(500),
    total_amount DECIMAL(15,2),
    balance DECIMAL(15,2),
    status VARCHAR(50),
    due_date DATE,
    invoice_date DATE,
    raw_body JSONB NOT NULL,
    raw_meta JSONB,
    line_items JSONB,
    is_active BOOLEAN DEFAULT true,
    is_deleted BOOLEAN DEFAULT false,
    version INTEGER NOT NULL DEFAULT 1,
    previous_version_id UUID,
    qb_created_at TIMESTAMPTZ,
    qb_updated_at TIMESTAMPTZ,
    synced_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(realm_id, qb_id),
    FOREIGN KEY (previous_version_id) REFERENCES quickbooks_invoices(id) ON DELETE SET NULL
);
CREATE INDEX idx_qb_invoices_raw_gin ON quickbooks_invoices USING GIN (raw_body);
CREATE INDEX idx_qb_invoices_qb_id ON quickbooks_invoices(qb_id);
CREATE INDEX idx_qb_invoices_customer ON quickbooks_invoices(customer_qb_id);
CREATE INDEX idx_qb_invoices_status ON quickbooks_invoices(status);
CREATE INDEX idx_qb_invoices_due_date ON quickbooks_invoices(due_date) WHERE balance > 0;

CREATE TABLE IF NOT EXISTS quickbooks_webhooks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    realm_id VARCHAR(255) NOT NULL,
    webhook_id VARCHAR(255),
    event_operation VARCHAR(50),
    entity_type VARCHAR(50),
    entity_id VARCHAR(255),
    raw_payload JSONB NOT NULL,
    processed_payload JSONB,
    status VARCHAR(50) DEFAULT 'pending',
    processing_attempts INTEGER DEFAULT 0,
    processing_error TEXT,
    processing_started_at TIMESTAMPTZ,
    processing_completed_at TIMESTAMPTZ,
    delivered_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    signature_verified BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_qb_webhooks_realm_entity ON quickbooks_webhooks(realm_id, entity_type, entity_id);
CREATE INDEX idx_qb_webhooks_status ON quickbooks_webhooks(status) WHERE status = 'pending';

CREATE TABLE IF NOT EXISTS quickbooks_sync_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    realm_id VARCHAR(255) NOT NULL,
    sync_type VARCHAR(50) NOT NULL,
    entity_type VARCHAR(50) NOT NULL,
    started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    duration_ms INTEGER,
    records_fetched INTEGER DEFAULT 0,
    records_created INTEGER DEFAULT 0,
    records_updated INTEGER DEFAULT 0,
    records_deleted INTEGER DEFAULT 0,
    records_ignored INTEGER DEFAULT 0,
    status VARCHAR(50) NOT NULL DEFAULT 'running',
    error_details JSONB,
    triggered_by VARCHAR(255),
    cursor_start VARCHAR(255),
    cursor_end VARCHAR(255),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_qb_sync_logs_realm_time ON quickbooks_sync_logs(realm_id, started_at);

CREATE TABLE IF NOT EXISTS quickbooks_conflicts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    realm_id VARCHAR(255) NOT NULL,
    entity_type VARCHAR(50) NOT NULL,
    entity_qb_id VARCHAR(255) NOT NULL,
    local_version_id UUID NOT NULL,
    qb_version_id UUID NOT NULL,
    local_snapshot JSONB NOT NULL,
    qb_snapshot JSONB NOT NULL,
    conflict_type VARCHAR(50) NOT NULL,
    conflicting_fields JSONB,
    resolution_strategy VARCHAR(50),
    resolution_applied JSONB,
    status VARCHAR(50) DEFAULT 'pending',
    resolved_at TIMESTAMPTZ,
    resolved_by UUID REFERENCES users(id) ON DELETE SET NULL,
    resolution_notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_qb_conflicts_status ON quickbooks_conflicts(status) WHERE status = 'pending';
EOF

# 003_employee_features.sql – simplified version
cat > "$BACKEND_DIR/migrations/003_employee_features.sql" << 'EOF'
-- Employee scheduling, routes, mobile
CREATE TABLE IF NOT EXISTS employee_availability (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    day_of_week INTEGER NOT NULL CHECK (day_of_week BETWEEN 0 AND 6),
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    is_recurring BOOLEAN DEFAULT true,
    effective_start_date DATE NOT NULL DEFAULT CURRENT_DATE,
    effective_end_date DATE,
    is_exception BOOLEAN DEFAULT false,
    exception_date DATE,
    is_active BOOLEAN DEFAULT true,
    notes TEXT,
    metadata JSONB DEFAULT '{}'::jsonb,
    created_by UUID REFERENCES users(id) ON DELETE SET NULL,
    updated_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_time_range CHECK (end_time > start_time)
);
CREATE INDEX idx_employee_availability_employee ON employee_availability(employee_id);
CREATE INDEX idx_employee_availability_dow ON employee_availability(day_of_week);

CREATE TABLE IF NOT EXISTS jobs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    job_number VARCHAR(100) UNIQUE NOT NULL,
    title VARCHAR(500) NOT NULL,
    description TEXT,
    job_type VARCHAR(100) NOT NULL,
    priority VARCHAR(50) NOT NULL DEFAULT 'normal',
    customer_id UUID NOT NULL REFERENCES customers(id) ON DELETE RESTRICT,
    customer_location_id UUID REFERENCES customer_locations(id) ON DELETE SET NULL,
    scheduled_start TIMESTAMPTZ,
    scheduled_end TIMESTAMPTZ,
    estimated_duration_minutes INTEGER,
    actual_start TIMESTAMPTZ,
    actual_end TIMESTAMPTZ,
    status job_status NOT NULL DEFAULT 'scheduled',
    cancellation_reason TEXT,
    reschedule_count INTEGER DEFAULT 0,
    estimated_cost DECIMAL(10,2),
    actual_cost DECIMAL(10,2),
    estimated_revenue DECIMAL(10,2),
    actual_revenue DECIMAL(10,2),
    qb_invoice_id VARCHAR(255),
    qb_estimate_id VARCHAR(255),
    qb_sync_status VARCHAR(50),
    qb_sync_error TEXT,
    qb_raw_data JSONB,
    customer_signature_url TEXT,
    customer_signature_name VARCHAR(255),
    customer_signature_date TIMESTAMPTZ,
    before_photos JSONB DEFAULT '[]'::jsonb,
    after_photos JSONB DEFAULT '[]'::jsonb,
    completion_notes TEXT,
    completion_checklist JSONB DEFAULT '[]'::jsonb,
    metadata JSONB DEFAULT '{}'::jsonb,
    tags TEXT[],
    created_by UUID REFERENCES users(id) ON DELETE SET NULL,
    updated_by UUID REFERENCES users(id) ON DELETE SET NULL,
    assigned_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    cancelled_at TIMESTAMPTZ,
    deleted_at TIMESTAMPTZ
);
CREATE INDEX idx_jobs_job_number ON jobs(job_number);
CREATE INDEX idx_jobs_customer_id ON jobs(customer_id);
CREATE INDEX idx_jobs_status ON jobs(status);
CREATE INDEX idx_jobs_scheduled_start ON jobs(scheduled_start);
CREATE INDEX idx_jobs_created_at ON jobs(created_at);

CREATE TABLE IF NOT EXISTS job_assignments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    job_id UUID NOT NULL REFERENCES jobs(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    role VARCHAR(100) NOT NULL DEFAULT 'technician',
    hours_allocated DECIMAL(5,2),
    status VARCHAR(50) NOT NULL DEFAULT 'assigned',
    status_updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    status_notes TEXT,
    acknowledged_at TIMESTAMPTZ,
    checked_in_at TIMESTAMPTZ,
    checked_out_at TIMESTAMPTZ,
    actual_hours_worked DECIMAL(5,2),
    employee_feedback TEXT,
    supervisor_rating INTEGER CHECK (supervisor_rating BETWEEN 1 AND 5),
    metadata JSONB DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(job_id, employee_id)
);
CREATE INDEX idx_job_assignments_job ON job_assignments(job_id);
CREATE INDEX idx_job_assignments_employee ON job_assignments(employee_id);
CREATE INDEX idx_job_assignments_status ON job_assignments(status);

CREATE TABLE IF NOT EXISTS routes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    route_number VARCHAR(100) UNIQUE NOT NULL,
    name VARCHAR(500) NOT NULL,
    route_date DATE NOT NULL,
    territory VARCHAR(255),
    primary_employee_id UUID REFERENCES employees(id) ON DELETE SET NULL,
    secondary_employee_id UUID REFERENCES employees(id) ON DELETE SET NULL,
    vehicle_id VARCHAR(100),
    optimized_sequence JSONB,
    total_distance_meters INTEGER,
    total_duration_minutes INTEGER,
    status VARCHAR(50) NOT NULL DEFAULT 'draft',
    start_time TIMESTAMPTZ,
    end_time TIMESTAMPTZ,
    actual_start_time TIMESTAMPTZ,
    actual_end_time TIMESTAMPTZ,
    notes TEXT,
    metadata JSONB DEFAULT '{}'::jsonb,
    created_by UUID REFERENCES users(id) ON DELETE SET NULL,
    updated_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    published_at TIMESTAMPTZ
);
CREATE INDEX idx_routes_date ON routes(route_date);
CREATE INDEX idx_routes_employee ON routes(primary_employee_id);
CREATE INDEX idx_routes_status ON routes(status);

CREATE TABLE IF NOT EXISTS route_jobs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    route_id UUID NOT NULL REFERENCES routes(id) ON DELETE CASCADE,
    job_id UUID NOT NULL REFERENCES jobs(id) ON DELETE CASCADE,
    sequence_order INTEGER NOT NULL,
    estimated_travel_minutes_from_previous INTEGER,
    actual_travel_minutes_from_previous INTEGER,
    estimated_arrival TIMESTAMPTZ,
    actual_arrival TIMESTAMPTZ,
    estimated_departure TIMESTAMPTZ,
    actual_departure TIMESTAMPTZ,
    metadata JSONB DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(route_id, sequence_order),
    UNIQUE(route_id, job_id)
);
CREATE INDEX idx_route_jobs_route ON route_jobs(route_id);
CREATE INDEX idx_route_jobs_job ON route_jobs(job_id);
EOF

# 004_llm_changes_tracking.sql – simplified version
cat > "$BACKEND_DIR/migrations/004_llm_changes_tracking.sql" << 'EOF'
-- LLM Changes Tracking and Rollback System
CREATE TABLE IF NOT EXISTS llm_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id VARCHAR(255) NOT NULL UNIQUE,
    session_name VARCHAR(500),
    llm_provider VARCHAR(100) NOT NULL,
    llm_model VARCHAR(100),
    initial_prompt TEXT,
    project_phase VARCHAR(50),
    project_goal TEXT,
    tags TEXT[],
    feature_area VARCHAR(255),
    status VARCHAR(50) DEFAULT 'active',
    token_count INTEGER,
    started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    last_activity_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    ended_at TIMESTAMPTZ,
    created_by VARCHAR(255),
    metadata JSONB DEFAULT '{}'::jsonb
);
CREATE INDEX idx_llm_sessions_session_id ON llm_sessions(session_id);
CREATE INDEX idx_llm_sessions_feature_area ON llm_sessions(feature_area);

CREATE TABLE IF NOT EXISTS llm_file_snapshots (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    file_path VARCHAR(1000) NOT NULL,
    file_hash VARCHAR(64) NOT NULL,
    content TEXT NOT NULL,
    content_compressed BYTEA,
    content_diff TEXT,
    snapshot_type VARCHAR(50) NOT NULL DEFAULT 'baseline',
    snapshot_reason VARCHAR(255),
    is_restore_point BOOLEAN DEFAULT false,
    version INTEGER NOT NULL DEFAULT 1,
    previous_snapshot_id UUID REFERENCES llm_file_snapshots(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by VARCHAR(255),
    UNIQUE(file_path, created_at),
    UNIQUE(file_path, file_hash)
);
CREATE INDEX idx_llm_snapshots_file_path ON llm_file_snapshots(file_path);
CREATE INDEX idx_llm_snapshots_created_at ON llm_file_snapshots(created_at);
CREATE INDEX idx_llm_snapshots_restore_points ON llm_file_snapshots(file_path, created_at) WHERE is_restore_point = true;

CREATE TABLE IF NOT EXISTS llm_changes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    change_id VARCHAR(255) UNIQUE NOT NULL,
    session_id UUID NOT NULL REFERENCES llm_sessions(id) ON DELETE CASCADE,
    file_path VARCHAR(1000) NOT NULL,
    file_action VARCHAR(50) NOT NULL,
    previous_file_path VARCHAR(1000),
    snapshot_before_id UUID REFERENCES llm_file_snapshots(id) ON DELETE SET NULL,
    snapshot_after_id UUID REFERENCES llm_file_snapshots(id) ON DELETE SET NULL,
    proposed_content TEXT,
    proposed_diff TEXT,
    proposed_content_hash VARCHAR(64),
    implemented_content TEXT,
    implemented_content_hash VARCHAR(64),
    implemented_diff TEXT,
    implemented BOOLEAN NOT NULL DEFAULT false,
    implemented_at TIMESTAMPTZ,
    implemented_by VARCHAR(255),
    requires_review BOOLEAN DEFAULT true,
    reviewed_at TIMESTAMPTZ,
    reviewed_by VARCHAR(255),
    review_decision VARCHAR(50),
    review_comments TEXT,
    llm_prompt TEXT,
    llm_response TEXT,
    llm_reasoning TEXT,
    llm_confidence_score DECIMAL(3,2),
    change_type VARCHAR(100),
    impact_analysis TEXT,
    dependencies TEXT[],
    tags TEXT[],
    is_rolled_back BOOLEAN DEFAULT false,
    rolled_back_at TIMESTAMPTZ,
    rolled_back_by VARCHAR(255),
    rolled_back_to_snapshot_id UUID REFERENCES llm_file_snapshots(id) ON DELETE SET NULL,
    rollback_reason TEXT,
    proposed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    metadata JSONB DEFAULT '{}'::jsonb,
    CONSTRAINT valid_file_action CHECK (file_action IN ('create', 'modify', 'delete', 'rename', 'move'))
);
CREATE INDEX idx_llm_changes_change_id ON llm_changes(change_id);
CREATE INDEX idx_llm_changes_session_id ON llm_changes(session_id);
CREATE INDEX idx_llm_changes_file_path ON llm_changes(file_path);
CREATE INDEX idx_llm_changes_implemented ON llm_changes(implemented) WHERE implemented = true;
CREATE INDEX idx_llm_changes_proposed_at ON llm_changes(proposed_at);
EOF

# --------------------------------------------------------------------
# 3. Core application files
# --------------------------------------------------------------------
echo "📝 Writing backend source files..."

# main.ts
cat > "$BACKEND_DIR/src/main.ts" << 'EOF'
import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';
import { Logger } from '@nestjs/common';

async function bootstrap() {
  const app = await NestFactory.create(AppModule);
  const logger = new Logger('Bootstrap');
  const port = process.env.PORT || 3000;

  app.enableCors();
  app.useLogger(logger);

  await app.listen(port);
  logger.log(`API running on http://localhost:${port}`);
}
bootstrap();
EOF

# app.module.ts
cat > "$BACKEND_DIR/src/app.module.ts" << 'EOF'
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
EOF

# health.controller.ts
cat > "$BACKEND_DIR/src/health.controller.ts" << 'EOF'
import { Controller, Get } from '@nestjs/common';
import { Public } from './common/decorators/public.decorator';

@Controller('health')
export class HealthController {
  @Public()
  @Get()
  health() {
    return {
      status: 'ok',
      timestamp: new Date().toISOString(),
      service: 'api',
    };
  }
}
EOF

# config/app.config.ts
cat > "$BACKEND_DIR/src/config/app.config.ts" << 'EOF'
import { registerAs } from '@nestjs/config';

export default registerAs('app', () => ({
  nodeEnv: process.env.NODE_ENV || 'development',
  port: parseInt(process.env.PORT, 10) || 3000,
  serviceRole: process.env.SERVICE_ROLE || 'api',
  database: {
    url: process.env.DATABASE_URL,
  },
  redis: {
    url: process.env.REDIS_URL,
    password: process.env.REDIS_PASSWORD,
  },
  quickbooks: {
    clientId: process.env.QUICKBOOKS_CLIENT_ID,
    clientSecret: process.env.QUICKBOOKS_CLIENT_SECRET,
    redirectUri: process.env.QUICKBOOKS_REDIRECT_URI,
    environment: process.env.QUICKBOOKS_ENVIRONMENT || 'sandbox',
    webhookVerifier: process.env.QUICKBOOKS_WEBHOOK_VERIFIER,
  },
  google: {
    clientId: process.env.GOOGLE_CLIENT_ID,
    clientSecret: process.env.GOOGLE_CLIENT_SECRET,
    redirectUri: process.env.GOOGLE_REDIRECT_URI,
  },
  encryption: {
    key: process.env.ENCRYPTION_KEY,
  },
  jwt: {
    secret: process.env.JWT_SECRET,
    expiresIn: process.env.JWT_EXPIRES_IN || '1d',
    refreshSecret: process.env.JWT_REFRESH_SECRET,
    refreshExpiresIn: process.env.JWT_REFRESH_EXPIRES_IN || '7d',
  },
}));
EOF

# common/decorators/public.decorator.ts
cat > "$BACKEND_DIR/src/common/decorators/public.decorator.ts" << 'EOF'
import { SetMetadata } from '@nestjs/common';

export const IS_PUBLIC_KEY = 'isPublic';
export const Public = () => SetMetadata(IS_PUBLIC_KEY, true);
EOF

# database/kysely.ts
cat > "$BACKEND_DIR/src/database/kysely.ts" << 'EOF'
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
EOF

# database/types.ts (minimal)
cat > "$BACKEND_DIR/src/database/types.ts" << 'EOF'
export interface Database {
  users: any;
  employees: any;
  customers: any;
  // ... additional tables will be defined later
}
EOF

# database/database.module.ts
cat > "$BACKEND_DIR/src/database/database.module.ts" << 'EOF'
import { Global, Module } from '@nestjs/common';
import { db } from './kysely';

@Global()
@Module({
  providers: [
    {
      provide: 'DATABASE',
      useValue: db,
    },
  ],
  exports: ['DATABASE'],
})
export class DatabaseModule {}
EOF

# --------------------------------------------------------------------
# 4. Worker entry points
# --------------------------------------------------------------------
echo "📝 Writing worker files..."

# src/worker/main.worker.ts
cat > "$BACKEND_DIR/src/worker/main.worker.ts" << 'EOF'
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
EOF

# src/worker/scheduler.ts
cat > "$BACKEND_DIR/src/worker/scheduler.ts" << 'EOF'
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
EOF

# src/worker/worker.module.ts
cat > "$BACKEND_DIR/src/worker/worker.module.ts" << 'EOF'
import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { DatabaseModule } from '../database/database.module';
import { QueueModule } from '../queue/queue.module';
import { QuickBooksModule } from '../modules/quickbooks/quickbooks.module';
import appConfig from '../config/app.config';

@Module({
  imports: [
    ConfigModule.forRoot({
      isGlobal: true,
      load: [appConfig],
    }),
    DatabaseModule,
    QueueModule,
    QuickBooksModule,
  ],
})
export class WorkerModule {}
EOF

# --------------------------------------------------------------------
# 5. Queue module (minimal to avoid missing module errors)
# --------------------------------------------------------------------
echo "📝 Writing queue module..."

mkdir -p "$BACKEND_DIR/src/queue/processors"
mkdir -p "$BACKEND_DIR/src/queue/jobs"

cat > "$BACKEND_DIR/src/queue/queue.module.ts" << 'EOF'
import { Global, Module } from '@nestjs/common';
import { BullModule } from '@nestjs/bullmq';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { QueueService } from './queue.service';

@Global()
@Module({
  imports: [
    BullModule.forRootAsync({
      imports: [ConfigModule],
      inject: [ConfigService],
      useFactory: (config: ConfigService) => ({
        connection: {
          url: config.get('redis.url'),
          password: config.get('redis.password'),
        },
        defaultJobOptions: {
          attempts: 3,
          backoff: { type: 'exponential', delay: 1000 },
          removeOnComplete: { age: 24 * 3600, count: 1000 },
          removeOnFail: { age: 7 * 24 * 3600 },
        },
      }),
    }),
    BullModule.registerQueue({ name: 'quickbooks' }, { name: 'google' }, { name: 'email' }, { name: 'geocoding' }, { name: 'reports' }),
  ],
  providers: [QueueService],
  exports: [QueueService, BullModule],
})
export class QueueModule {}
EOF

cat > "$BACKEND_DIR/src/queue/queue.service.ts" << 'EOF'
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
EOF

# --------------------------------------------------------------------
# 6. Minimal module placeholders (to avoid import errors)
# --------------------------------------------------------------------
echo "📝 Creating placeholder modules..."

# Auth module placeholder
cat > "$BACKEND_DIR/src/modules/auth/auth.module.ts" << 'EOF'
import { Module } from '@nestjs/common';
@Module({})
export class AuthModule {}
EOF

# Customers module placeholder
cat > "$BACKEND_DIR/src/modules/customers/customers.module.ts" << 'EOF'
import { Module } from '@nestjs/common';
@Module({})
export class CustomersModule {}
EOF

# QuickBooks module placeholder
cat > "$BACKEND_DIR/src/modules/quickbooks/quickbooks.module.ts" << 'EOF'
import { Module } from '@nestjs/common';
@Module({})
export class QuickBooksModule {}
EOF

# Employees module placeholder
cat > "$BACKEND_DIR/src/modules/employees/employees.module.ts" << 'EOF'
import { Module } from '@nestjs/common';
@Module({})
export class EmployeesModule {}
EOF

# Jobs module placeholder
cat > "$BACKEND_DIR/src/modules/jobs/jobs.module.ts" << 'EOF'
import { Module } from '@nestjs/common';
@Module({})
export class JobsModule {}
EOF

# Schedule module placeholder
cat > "$BACKEND_DIR/src/modules/schedule/schedule.module.ts" << 'EOF'
import { Module } from '@nestjs/common';
@Module({})
export class ScheduleModule {}
EOF

# Timeclock module placeholder
cat > "$BACKEND_DIR/src/modules/timeclock/timeclock.module.ts" << 'EOF'
import { Module } from '@nestjs/common';
@Module({})
export class TimeclockModule {}
EOF

# Reports module placeholder
cat > "$BACKEND_DIR/src/modules/reports/reports.module.ts" << 'EOF'
import { Module } from '@nestjs/common';
@Module({})
export class ReportsModule {}
EOF

# LLM Changes module placeholder
cat > "$BACKEND_DIR/src/modules/llm-changes/llm-changes.module.ts" << 'EOF'
import { Module } from '@nestjs/common';
@Module({})
export class LlmChangesModule {}
EOF

# --------------------------------------------------------------------
# 7. Final touches
# --------------------------------------------------------------------
echo "✅ Backend code generated successfully!"

# Make the script executable if not already
chmod +x "$0"

echo ""
echo "=========================================================="
echo "🚀 Next steps:"
echo "=========================================================="
echo "1. cd $BACKEND_DIR"
echo "2. npm install               # install dependencies & create package-lock.json"
echo "3. cd ../.."
echo "4. docker-compose up -d     # start the stack"
echo "5. Check logs: docker-compose logs -f api worker scheduler"
echo ""
echo "Your backend is now ready for Module 2 – Database & Kysely!"
echo "=========================================================="
EOF
