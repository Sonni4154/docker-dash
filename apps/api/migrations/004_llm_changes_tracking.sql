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
