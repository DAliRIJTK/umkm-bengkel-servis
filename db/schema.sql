-- Cetak biru skema PostgreSQL 16 (Level 3 Fisik) untuk sinkronisasi multi-perangkat BengkelKu.
-- Catatan: pengujian unattended & mode offline menggunakan JsonFileWorkshopStore / InMemoryWorkshopStore.

CREATE TABLE IF NOT EXISTS workshop_settings (
    id UUID PRIMARY KEY,
    workshop_name VARCHAR(120) NOT NULL,
    workshop_phone VARCHAR(32) NOT NULL,
    pin_salt VARCHAR(64) NOT NULL,
    pin_hash VARCHAR(128) NOT NULL,
    default_next_service_km INTEGER NOT NULL DEFAULT 2000 CHECK (default_next_service_km > 0),
    default_next_service_days INTEGER NOT NULL DEFAULT 60 CHECK (default_next_service_days > 0),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS catalog_items (
    id UUID PRIMARY KEY,
    sku VARCHAR(32) NOT NULL UNIQUE,
    name VARCHAR(120) NOT NULL,
    kind VARCHAR(16) NOT NULL CHECK (kind IN ('JASA', 'SPAREPART')),
    unit VARCHAR(24) NOT NULL,
    price_idr INTEGER NOT NULL CHECK (price_idr > 0),
    stock_qty INTEGER NOT NULL DEFAULT 0 CHECK (stock_qty >= 0),
    min_stock INTEGER NOT NULL DEFAULT 0 CHECK (min_stock >= 0),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS service_orders (
    id UUID PRIMARY KEY,
    order_code VARCHAR(24) NOT NULL UNIQUE,
    plate_number VARCHAR(20) NOT NULL,
    vehicle_model VARCHAR(80) NOT NULL,
    customer_name VARCHAR(80) NOT NULL,
    customer_phone VARCHAR(24) NOT NULL,
    odometer_km INTEGER NOT NULL CHECK (odometer_km >= 0),
    complaint TEXT NOT NULL,
    mechanic_name VARCHAR(64) NOT NULL,
    status VARCHAR(20) NOT NULL CHECK (
        status IN ('ANTRI', 'DIKERJAKAN', 'MENUNGGU_PART', 'SELESAI', 'DIAMBIL', 'DIBATALKAN')
    ),
    next_service_km INTEGER CHECK (next_service_km IS NULL OR next_service_km >= 0),
    next_service_date TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS order_line_items (
    id UUID PRIMARY KEY,
    order_id UUID NOT NULL REFERENCES service_orders(id) ON DELETE CASCADE,
    catalog_item_id UUID NOT NULL REFERENCES catalog_items(id),
    sku_snapshot VARCHAR(32) NOT NULL,
    name_snapshot VARCHAR(120) NOT NULL,
    kind_snapshot VARCHAR(16) NOT NULL CHECK (kind_snapshot IN ('JASA', 'SPAREPART')),
    unit_snapshot VARCHAR(24) NOT NULL,
    qty INTEGER NOT NULL CHECK (qty > 0),
    unit_price_idr INTEGER NOT NULL CHECK (unit_price_idr > 0),
    subtotal_idr INTEGER NOT NULL CHECK (subtotal_idr > 0)
);

CREATE TABLE IF NOT EXISTS payment_entries (
    id UUID PRIMARY KEY,
    order_id UUID NOT NULL REFERENCES service_orders(id) ON DELETE CASCADE,
    amount_idr INTEGER NOT NULL CHECK (amount_idr > 0),
    method VARCHAR(16) NOT NULL CHECK (method IN ('TUNAI', 'QRIS', 'TRANSFER')),
    kind VARCHAR(16) NOT NULL CHECK (kind IN ('DP', 'PELUNASAN')),
    paid_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    note VARCHAR(160) NOT NULL DEFAULT ''
);

CREATE INDEX IF NOT EXISTS idx_service_orders_status_updated
    ON service_orders(status, updated_at DESC);

CREATE INDEX IF NOT EXISTS idx_service_orders_plate
    ON service_orders(plate_number);

CREATE INDEX IF NOT EXISTS idx_order_line_items_order
    ON order_line_items(order_id);

CREATE INDEX IF NOT EXISTS idx_payment_entries_order_paid
    ON payment_entries(order_id, paid_at DESC);

CREATE INDEX IF NOT EXISTS idx_catalog_items_active_kind
    ON catalog_items(is_active, kind);
