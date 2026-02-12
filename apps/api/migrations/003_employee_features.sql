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
