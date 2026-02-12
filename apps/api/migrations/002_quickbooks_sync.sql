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
