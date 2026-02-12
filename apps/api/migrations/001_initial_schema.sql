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


-- =====================================================
-- PART 10: INITIAL DATA
-- =====================================================
INSERT INTO users (id, email, first_name, last_name, password_hash, role, email_verified, is_active)
VALUES (gen_random_uuid(), 'admin@sisterservice.com', 'System', 'Administrator', crypt('Admin123!', gen_salt('bf')), 'admin', true, true);

INSERT INTO employees (user_id, employee_number, job_title, department, employment_status, hire_date)
VALUES ((SELECT id FROM users WHERE email = 'admin@sisterservice.com'), 'ADMIN-001', 'System Administrator', 'IT', 'active', CURRENT_DATE);
