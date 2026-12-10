-- ====================================================================
-- R-II BUILDERS, INC. • INVENTORY & WAREHOUSE MANAGEMENT SYSTEM
-- COMPLETE STANDALONE & MASTER REGISTRY SCHEMA FOR SUPABASE / POSTGRESQL
-- Idempotent script: safe to run on fresh or existing Supabase projects
-- ====================================================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ====================================================================
-- PART 1: DIRECTORY & MASTER DATA REGISTRIES (5 TABLES)
-- ====================================================================

-- 1. PROJECTS REGISTRY (No | Project Name | Location)
CREATE TABLE IF NOT EXISTS projects_registry (
    id TEXT PRIMARY KEY,
    project_name TEXT NOT NULL,
    location TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 2. DEPARTMENT REGISTRY (No. | Department)
CREATE TABLE IF NOT EXISTS departments_registry (
    id TEXT PRIMARY KEY,
    department_name TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 3. SUPPLIER REGISTRY (No. | Supplier Name | Address | TIN)
CREATE TABLE IF NOT EXISTS suppliers_registry (
    id TEXT PRIMARY KEY,
    supplier_name TEXT NOT NULL,
    address TEXT,
    tin TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 4. ITEMS REGISTRY (No. | Item Code | Description | Item Type | UOM | Unit Cost)
CREATE TABLE IF NOT EXISTS items_registry (
    id TEXT PRIMARY KEY,
    item_code TEXT UNIQUE NOT NULL,
    description TEXT NOT NULL,
    item_type TEXT DEFAULT 'Consumables & Office Supplies',
    uom TEXT DEFAULT 'PCS',
    unit_cost NUMERIC(12,2) DEFAULT 0.00,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Idempotent column addition for existing databases
ALTER TABLE items_registry ADD COLUMN IF NOT EXISTS item_type TEXT DEFAULT 'Consumables & Office Supplies';

-- 5. CHART OF ACCOUNTS REGISTRY (No. | Account Code | Account Title | Category)
CREATE TABLE IF NOT EXISTS chart_of_accounts_registry (
    id TEXT PRIMARY KEY,
    account_code TEXT NOT NULL,
    account_title TEXT NOT NULL,
    category TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 6. ITEM TYPES REGISTRY (No. | Item Type Name | Target Destination | Description / Scope)
CREATE TABLE IF NOT EXISTS item_types_registry (
    id TEXT PRIMARY KEY,
    type_name TEXT NOT NULL,
    target_destination TEXT NOT NULL,
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ====================================================================
-- PART 2: OPERATIONAL & INVENTORY TABLES (6 TABLES)
-- ====================================================================

-- 6. SUPPLIES REQUESTS & WAREHOUSE ISSUANCES
CREATE TABLE IF NOT EXISTS supplies_requests (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    reference_number VARCHAR(50),
    reference VARCHAR(50),
    department VARCHAR(100) NOT NULL,
    requestor_name VARCHAR(150),
    requester VARCHAR(150),
    date_needed DATE,
    purpose TEXT,
    requested_items TEXT,
    status VARCHAR(50) DEFAULT 'Pending',
    submitted_date TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    issued_date TIMESTAMP WITH TIME ZONE,
    remarks TEXT,
    user_id UUID,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE supplies_requests ADD COLUMN IF NOT EXISTS reference VARCHAR(50);
ALTER TABLE supplies_requests ADD COLUMN IF NOT EXISTS reference_number VARCHAR(50);
ALTER TABLE supplies_requests ADD COLUMN IF NOT EXISTS requestor_name VARCHAR(150);
ALTER TABLE supplies_requests ADD COLUMN IF NOT EXISTS requester VARCHAR(150);
ALTER TABLE supplies_requests ADD COLUMN IF NOT EXISTS date_needed DATE;
ALTER TABLE supplies_requests ADD COLUMN IF NOT EXISTS purpose TEXT;
ALTER TABLE supplies_requests ADD COLUMN IF NOT EXISTS requested_items TEXT;
ALTER TABLE supplies_requests ADD COLUMN IF NOT EXISTS submitted_date TIMESTAMP WITH TIME ZONE DEFAULT NOW();
ALTER TABLE supplies_requests ADD COLUMN IF NOT EXISTS issued_date TIMESTAMP WITH TIME ZONE;
ALTER TABLE supplies_requests ADD COLUMN IF NOT EXISTS remarks TEXT;
ALTER TABLE supplies_requests ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW();

-- 7. SUPPLIES ITEMS (LINE ITEMS LINKED TO SUPPLIES REQUESTS)
CREATE TABLE IF NOT EXISTS supplies_items (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    request_id UUID REFERENCES supplies_requests(id) ON DELETE CASCADE,
    description TEXT NOT NULL,
    quantity NUMERIC(12,2) DEFAULT 1,
    purpose TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 8. PURCHASE ORDERS (PO)
CREATE TABLE IF NOT EXISTS purchase_orders (
    id TEXT PRIMARY KEY,
    po_no VARCHAR(50) UNIQUE NOT NULL,
    prf_no VARCHAR(50),
    date DATE DEFAULT CURRENT_DATE,
    project VARCHAR(150) NOT NULL,
    department VARCHAR(100),
    supplier_name VARCHAR(150) NOT NULL,
    items JSONB DEFAULT '[]'::jsonb,
    items_desc TEXT,
    grand_total NUMERIC(15,2) DEFAULT 0.00,
    status VARCHAR(50) DEFAULT 'Approved',
    remarks TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE purchase_orders ADD COLUMN IF NOT EXISTS items_desc TEXT;
ALTER TABLE purchase_orders ADD COLUMN IF NOT EXISTS remarks TEXT;

-- 9. RECEIVING REPORTS (MRR)
CREATE TABLE IF NOT EXISTS receiving_reports (
    id TEXT PRIMARY KEY,
    rr_no VARCHAR(50) NOT NULL,
    report_date DATE DEFAULT CURRENT_DATE,
    po_no VARCHAR(50),
    prf_no VARCHAR(50),
    supplier_name VARCHAR(150) NOT NULL,
    project VARCHAR(150),
    department VARCHAR(100),
    item_type VARCHAR(150),
    expense_account VARCHAR(150),
    sub_account VARCHAR(150),
    dr_no VARCHAR(50),
    invoice_no VARCHAR(100),
    items JSONB DEFAULT '[]'::jsonb,
    items_desc TEXT,
    total_amount NUMERIC(15,2) DEFAULT 0.00,
    condition VARCHAR(100) DEFAULT 'Accepted in Good Condition',
    received_by VARCHAR(150),
    inspector VARCHAR(150),
    budget_from VARCHAR(100),
    is_2025_stock BOOLEAN DEFAULT FALSE,
    remarks TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE receiving_reports ADD COLUMN IF NOT EXISTS project VARCHAR(150);
ALTER TABLE receiving_reports ADD COLUMN IF NOT EXISTS item_type VARCHAR(150);
ALTER TABLE receiving_reports ADD COLUMN IF NOT EXISTS items_desc TEXT;
ALTER TABLE receiving_reports ADD COLUMN IF NOT EXISTS condition VARCHAR(100) DEFAULT 'Accepted in Good Condition';
ALTER TABLE receiving_reports ADD COLUMN IF NOT EXISTS inspector VARCHAR(150);
ALTER TABLE receiving_reports ADD COLUMN IF NOT EXISTS dr_no VARCHAR(50);
ALTER TABLE receiving_reports ADD COLUMN IF NOT EXISTS invoice_no VARCHAR(100);
ALTER TABLE receiving_reports ALTER COLUMN prf_no DROP NOT NULL;

-- 10. MATERIAL ISSUANCE SLIPS (MIS)
CREATE TABLE IF NOT EXISTS material_issuances (
    id TEXT PRIMARY KEY,
    mis_no VARCHAR(50) NOT NULL,
    issue_date DATE DEFAULT CURRENT_DATE,
    department VARCHAR(150) NOT NULL,
    issued_to VARCHAR(150) NOT NULL,
    purpose TEXT,
    expense_account VARCHAR(150),
    tagged_equipment_plate VARCHAR(50),
    items JSONB DEFAULT '[]'::jsonb,
    items_desc TEXT,
    total_qty NUMERIC(12,2) DEFAULT 1,
    total_amount NUMERIC(15,2) DEFAULT 0.00,
    linked_supplies_id TEXT,
    status VARCHAR(50) DEFAULT 'ISSUED',
    remarks TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE material_issuances ADD COLUMN IF NOT EXISTS tagged_equipment_plate VARCHAR(50);
ALTER TABLE material_issuances ADD COLUMN IF NOT EXISTS items_desc TEXT;
ALTER TABLE material_issuances ADD COLUMN IF NOT EXISTS linked_supplies_id TEXT;

-- 11. ON-HAND INVENTORY & STOCK MASTER
CREATE TABLE IF NOT EXISTS on_hand_inventory (
    item_code VARCHAR(80) PRIMARY KEY,
    item_id VARCHAR(100),
    description TEXT NOT NULL,
    expense_account VARCHAR(150),
    category VARCHAR(150) DEFAULT 'General Supplies',
    uom VARCHAR(30) DEFAULT 'PCS',
    warehouse_location VARCHAR(150) DEFAULT 'Central Warehouse - North Harbor',
    stock_2025_qty NUMERIC(12,2) DEFAULT 0.00,
    deliveries_2026_qty NUMERIC(12,2) DEFAULT 0.00,
    total_received_qty NUMERIC(12,2) DEFAULT 0.00,
    total_issued_qty NUMERIC(12,2) DEFAULT 0.00,
    on_hand_qty NUMERIC(12,2) DEFAULT 0.00,
    unit_cost NUMERIC(12,2) DEFAULT 0.00,
    on_hand_value NUMERIC(15,2) DEFAULT 0.00,
    status VARCHAR(50) DEFAULT 'In Stock',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Ensure unique index exists on both item_code and item_id if already created
CREATE UNIQUE INDEX IF NOT EXISTS idx_on_hand_inventory_item_code ON on_hand_inventory (item_code);

-- 12. FIXED ASSET REGISTRY (FROM RECEIVING REPORTS WITH ITEM TYPE = FIXED ASSETS)
CREATE TABLE IF NOT EXISTS fixed_assets_registry (
    id TEXT PRIMARY KEY,
    item_code TEXT NOT NULL,
    description TEXT NOT NULL,
    item_type TEXT DEFAULT 'Fixed Assets',
    qty NUMERIC(12,2) DEFAULT 1,
    uom TEXT DEFAULT 'PCS',
    unit_cost NUMERIC(12,2) DEFAULT 0.00,
    total_amount NUMERIC(15,2) DEFAULT 0.00,
    asset_classification TEXT,
    rr_id TEXT,
    rr_no VARCHAR(50),
    po_no VARCHAR(50),
    date_received DATE DEFAULT CURRENT_DATE,
    supplier_name VARCHAR(150),
    project VARCHAR(150),
    department VARCHAR(100),
    condition VARCHAR(100) DEFAULT 'Accepted in Good Condition',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE fixed_assets_registry
    ADD COLUMN IF NOT EXISTS asset_classification TEXT;

-- 13. SERVICES REGISTRY (FROM RECEIVING REPORTS WITH ITEM TYPE = SERVICES)
CREATE TABLE IF NOT EXISTS services_registry (
    id TEXT PRIMARY KEY,
    item_code TEXT,
    description TEXT NOT NULL,
    item_type TEXT DEFAULT 'Services',
    qty NUMERIC(12,2) DEFAULT 1,
    uom TEXT DEFAULT 'LOT',
    unit_cost NUMERIC(12,2) DEFAULT 0.00,
    total_amount NUMERIC(15,2) DEFAULT 0.00,
    rr_id TEXT,
    rr_no VARCHAR(50),
    po_no VARCHAR(50),
    date_received DATE DEFAULT CURRENT_DATE,
    supplier_name VARCHAR(150),
    project VARCHAR(150),
    department VARCHAR(100),
    condition VARCHAR(100) DEFAULT 'Accepted in Good Condition',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE services_registry ALTER COLUMN item_code DROP NOT NULL;

-- 13B. VEHICLE REPAIR & PMS REGISTRY
CREATE TABLE IF NOT EXISTS vehicle_pms_registry (
    id TEXT PRIMARY KEY,
    item_code TEXT,
    description TEXT NOT NULL,
    item_type TEXT DEFAULT 'Vehicle Repair & Maintenance',
    qty NUMERIC(12,2) DEFAULT 1,
    uom TEXT DEFAULT 'LOT',
    unit_cost NUMERIC(12,2) DEFAULT 0.00,
    total_amount NUMERIC(15,2) DEFAULT 0.00,
    rr_id TEXT,
    rr_no VARCHAR(50),
    po_no VARCHAR(50),
    plate_no VARCHAR(30),
    invoice_no VARCHAR(100),
    vmr_no VARCHAR(30),
    vmr_date DATE,
    vmr_type VARCHAR(30) DEFAULT 'PARTS',
    date_received DATE DEFAULT CURRENT_DATE,
    supplier_name VARCHAR(150),
    project VARCHAR(150),
    department VARCHAR(100),
    condition VARCHAR(100) DEFAULT 'Accepted in Good Condition',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE vehicle_pms_registry ALTER COLUMN item_code DROP NOT NULL;

ALTER TABLE vehicle_pms_registry ADD COLUMN IF NOT EXISTS plate_no VARCHAR(30);
ALTER TABLE vehicle_pms_registry ADD COLUMN IF NOT EXISTS invoice_no VARCHAR(100);
ALTER TABLE vehicle_pms_registry ADD COLUMN IF NOT EXISTS vmr_no VARCHAR(30);
ALTER TABLE vehicle_pms_registry ADD COLUMN IF NOT EXISTS vmr_date DATE;
ALTER TABLE vehicle_pms_registry ADD COLUMN IF NOT EXISTS vmr_type VARCHAR(30) DEFAULT 'PARTS';

CREATE INDEX IF NOT EXISTS idx_vehicle_pms_plate_vmr
    ON vehicle_pms_registry (plate_no, vmr_no);

CREATE OR REPLACE VIEW public.fleet_vehicle_pms_api
WITH (security_invoker = true)
AS
SELECT
    id,
    plate_no,
    vmr_no,
    vmr_date,
    item_code,
    description,
    vmr_type,
    item_type,
    qty,
    uom,
    unit_cost,
    total_amount,
    rr_id,
    rr_no,
    po_no,
    date_received,
    supplier_name,
    invoice_no,
    project,
    department,
    condition,
    created_at
FROM vehicle_pms_registry
WHERE NULLIF(BTRIM(plate_no), '') IS NOT NULL;

GRANT SELECT ON public.fleet_vehicle_pms_api TO anon, authenticated;

-- 14. CAPEX REGISTRY (FROM RECEIVING REPORTS WITH ITEM TYPE = CAPITAL EXPENDITURE)
CREATE TABLE IF NOT EXISTS capex_registry (
    id TEXT PRIMARY KEY,
    item_code TEXT NOT NULL,
    description TEXT NOT NULL,
    item_type TEXT DEFAULT 'Capital Expenditure',
    qty NUMERIC(12,2) DEFAULT 1,
    uom TEXT DEFAULT 'UNIT',
    unit_cost NUMERIC(12,2) DEFAULT 0.00,
    total_amount NUMERIC(15,2) DEFAULT 0.00,
    rr_id TEXT,
    rr_no VARCHAR(50),
    po_no VARCHAR(50),
    date_received DATE DEFAULT CURRENT_DATE,
    supplier_name VARCHAR(150),
    project VARCHAR(150),
    department VARCHAR(100),
    condition VARCHAR(100) DEFAULT 'Accepted in Good Condition',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 15. RECEIVING REPORT MASTERFILE REGISTER (PERMANENT BACKUP ARCHIVE OF ALL RRs)
CREATE TABLE IF NOT EXISTS rr_masterfile_registry (
    id TEXT PRIMARY KEY,
    rr_no VARCHAR(50) NOT NULL,
    report_date DATE DEFAULT CURRENT_DATE,
    po_no VARCHAR(50),
    prf_no VARCHAR(50),
    supplier_name VARCHAR(150),
    project VARCHAR(150),
    department VARCHAR(100),
    item_type VARCHAR(150),
    routed_target VARCHAR(100),
    dr_no VARCHAR(50),
    items JSONB DEFAULT '[]'::jsonb,
    items_desc TEXT,
    item_codes TEXT,
    total_amount NUMERIC(15,2) DEFAULT 0.00,
    condition VARCHAR(100) DEFAULT 'Accepted in Good Condition',
    inspector VARCHAR(150),
    backup_status VARCHAR(50) DEFAULT 'Active',
    backed_up_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 16. STOCKS FROM 2025 CARRY-OVER REGISTER
CREATE TABLE IF NOT EXISTS stocks_2025 (
    id TEXT PRIMARY KEY,
    row_no INTEGER,
    item_code VARCHAR(80),
    description TEXT NOT NULL,
    uom VARCHAR(30) DEFAULT 'PCS',
    qty_2025 NUMERIC(12,2) DEFAULT 0.00,
    date_delivered DATE DEFAULT '2026-01-01',
    supplier VARCHAR(150) DEFAULT 'RECORDS FROM 2025 INVENTORY',
    remarks TEXT DEFAULT 'STOCKS FROM 2025',
    posted_to_inventory BOOLEAN DEFAULT FALSE,
    posted_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 17. PETTY CASH VOUCHERS (PCV DISBURSEMENT SYSTEM)
CREATE TABLE IF NOT EXISTS petty_cash_vouchers (
    id TEXT PRIMARY KEY,
    pcv_no VARCHAR(50) NOT NULL,
    ref_no VARCHAR(100),
    date DATE DEFAULT CURRENT_DATE,
    project VARCHAR(150),
    company VARCHAR(50),
    company_name VARCHAR(150),
    department VARCHAR(100),
    payee VARCHAR(150) NOT NULL,
    expense_account VARCHAR(100),
    items JSONB DEFAULT '[]'::jsonb,
    items_desc TEXT,
    total_amount NUMERIC(15,2) DEFAULT 0.00,
    condition VARCHAR(100) DEFAULT 'Disbursed',
    custodian VARCHAR(150) DEFAULT 'System Admin',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ====================================================================

-- 18. RECYCLE BIN & DATA RECOVERY ARCHIVE
CREATE TABLE IF NOT EXISTS recycle_bin (
    id TEXT PRIMARY KEY,
    source_module TEXT NOT NULL,
    source_table TEXT NOT NULL,
    record_id TEXT NOT NULL,
    record_identifier TEXT NOT NULL,
    summary TEXT,
    record_data JSONB NOT NULL,
    deleted_by TEXT DEFAULT 'Warehouseman',
    deleted_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    status TEXT DEFAULT 'Deleted',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ====================================================================
-- PART 3: ROW LEVEL SECURITY (RLS) POLICIES (IDEMPOTENT)
-- ====================================================================
ALTER TABLE projects_registry ENABLE ROW LEVEL SECURITY;
ALTER TABLE departments_registry ENABLE ROW LEVEL SECURITY;
ALTER TABLE suppliers_registry ENABLE ROW LEVEL SECURITY;
ALTER TABLE items_registry ENABLE ROW LEVEL SECURITY;
ALTER TABLE chart_of_accounts_registry ENABLE ROW LEVEL SECURITY;
ALTER TABLE item_types_registry ENABLE ROW LEVEL SECURITY;
ALTER TABLE supplies_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE supplies_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE purchase_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE receiving_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE material_issuances ENABLE ROW LEVEL SECURITY;
ALTER TABLE on_hand_inventory ENABLE ROW LEVEL SECURITY;
ALTER TABLE fixed_assets_registry ENABLE ROW LEVEL SECURITY;
ALTER TABLE services_registry ENABLE ROW LEVEL SECURITY;
ALTER TABLE vehicle_pms_registry ENABLE ROW LEVEL SECURITY;
ALTER TABLE capex_registry ENABLE ROW LEVEL SECURITY;
ALTER TABLE rr_masterfile_registry ENABLE ROW LEVEL SECURITY;
ALTER TABLE stocks_2025 ENABLE ROW LEVEL SECURITY;
ALTER TABLE petty_cash_vouchers ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow public read/write for projects_registry" ON projects_registry;
CREATE POLICY "Allow public read/write for projects_registry" ON projects_registry FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read/write for departments_registry" ON departments_registry;
CREATE POLICY "Allow public read/write for departments_registry" ON departments_registry FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read/write for suppliers_registry" ON suppliers_registry;
CREATE POLICY "Allow public read/write for suppliers_registry" ON suppliers_registry FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read/write for items_registry" ON items_registry;
CREATE POLICY "Allow public read/write for items_registry" ON items_registry FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read/write for chart_of_accounts_registry" ON chart_of_accounts_registry;
CREATE POLICY "Allow public read/write for chart_of_accounts_registry" ON chart_of_accounts_registry FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read/write for item_types_registry" ON item_types_registry;
CREATE POLICY "Allow public read/write for item_types_registry" ON item_types_registry FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read/write for supplies_requests" ON supplies_requests;
CREATE POLICY "Allow public read/write for supplies_requests" ON supplies_requests FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read/write for supplies_items" ON supplies_items;
CREATE POLICY "Allow public read/write for supplies_items" ON supplies_items FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read/write for purchase_orders" ON purchase_orders;
CREATE POLICY "Allow public read/write for purchase_orders" ON purchase_orders FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read/write for receiving_reports" ON receiving_reports;
CREATE POLICY "Allow public read/write for receiving_reports" ON receiving_reports FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read/write for material_issuances" ON material_issuances;
CREATE POLICY "Allow public read/write for material_issuances" ON material_issuances FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read/write for on_hand_inventory" ON on_hand_inventory;
CREATE POLICY "Allow public read/write for on_hand_inventory" ON on_hand_inventory FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read/write for fixed_assets_registry" ON fixed_assets_registry;
CREATE POLICY "Allow public read/write for fixed_assets_registry" ON fixed_assets_registry FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read/write for services_registry" ON services_registry;
CREATE POLICY "Allow public read/write for services_registry" ON services_registry FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read/write for vehicle_pms_registry" ON vehicle_pms_registry;
CREATE POLICY "Allow public read/write for vehicle_pms_registry" ON vehicle_pms_registry FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read/write for capex_registry" ON capex_registry;
CREATE POLICY "Allow public read/write for capex_registry" ON capex_registry FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read/write for rr_masterfile_registry" ON rr_masterfile_registry;
CREATE POLICY "Allow public read/write for rr_masterfile_registry" ON rr_masterfile_registry FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read/write for stocks_2025" ON stocks_2025;
CREATE POLICY "Allow public read/write for stocks_2025" ON stocks_2025 FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read/write for petty_cash_vouchers" ON petty_cash_vouchers;
CREATE POLICY "Allow public read/write for petty_cash_vouchers" ON petty_cash_vouchers FOR ALL USING (true) WITH CHECK (true);


ALTER TABLE recycle_bin ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow public read/write for recycle_bin" ON recycle_bin;
CREATE POLICY "Allow public read/write for recycle_bin" ON recycle_bin FOR ALL USING (true) WITH CHECK (true);
