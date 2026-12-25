-- Enforce append-only immutability on admin_audit_logs at the database layer
CREATE OR REPLACE FUNCTION prevent_admin_audit_mutation()
RETURNS TRIGGER AS $$
BEGIN
    RAISE EXCEPTION 'admin_audit_logs is append-only; UPDATE and DELETE are forbidden.';
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_admin_audit_no_update_delete ON admin_audit_logs;
CREATE TRIGGER trg_admin_audit_no_update_delete
    BEFORE UPDATE OR DELETE ON admin_audit_logs
    FOR EACH ROW
    EXECUTE FUNCTION prevent_admin_audit_mutation();
