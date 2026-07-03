-- ========================================
-- نظام إدارة المخزون والفروع
-- Database: inventory_management_system
-- MySQL 8.0+
-- ========================================

SET NAMES utf8mb4;
SET CHARACTER SET utf8mb4;
SET COLLATE utf8mb4_unicode_ci;

-- ========================================
-- 1. جداول النظام الأساسية
-- ========================================

-- جدول المستخدمين
CREATE TABLE IF NOT EXISTS users (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    email_verified_at TIMESTAMP NULL,
    password VARCHAR(255) NOT NULL,
    phone VARCHAR(20),
    role ENUM('admin', 'manager', 'supervisor', 'employee', 'customer') NOT NULL DEFAULT 'employee',
    branch_id BIGINT UNSIGNED,
    is_active BOOLEAN DEFAULT TRUE,
    last_login_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL,
    
    INDEX idx_email (email),
    INDEX idx_role (role),
    INDEX idx_branch_id (branch_id),
    INDEX idx_is_active (is_active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- جدول الفروع
CREATE TABLE IF NOT EXISTS branches (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    code VARCHAR(50) NOT NULL UNIQUE,
    address TEXT,
    phone VARCHAR(20),
    email VARCHAR(255),
    manager_id BIGINT UNSIGNED,
    city VARCHAR(100),
    country VARCHAR(100),
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),
    is_main BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL,
    
    UNIQUE KEY uk_code (code),
    INDEX idx_manager_id (manager_id),
    INDEX idx_is_active (is_active),
    INDEX idx_city (city),
    FOREIGN KEY (manager_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- إضافة العلاقة بين المستخدمين والفروع
ALTER TABLE users ADD CONSTRAINT fk_users_branch_id 
FOREIGN KEY (branch_id) REFERENCES branches(id) ON DELETE SET NULL;

-- جدول الفئات
CREATE TABLE IF NOT EXISTS categories (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    slug VARCHAR(255) NOT NULL UNIQUE,
    description TEXT,
    parent_category_id BIGINT UNSIGNED,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL,
    
    UNIQUE KEY uk_slug (slug),
    INDEX idx_parent_category_id (parent_category_id),
    INDEX idx_is_active (is_active),
    FOREIGN KEY (parent_category_id) REFERENCES categories(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- جدول الوحدات
CREATE TABLE IF NOT EXISTS units (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL UNIQUE,
    abbreviation VARCHAR(20) NOT NULL UNIQUE,
    description TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL,
    
    UNIQUE KEY uk_name (name),
    UNIQUE KEY uk_abbreviation (abbreviation),
    INDEX idx_is_active (is_active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ========================================
-- 2. جداول المنتجات
-- ========================================

-- جدول المنتجات
CREATE TABLE IF NOT EXISTS products (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    code VARCHAR(100) NOT NULL UNIQUE,
    barcode VARCHAR(100),
    qr_code VARCHAR(255),
    sku VARCHAR(100),
    description TEXT,
    category_id BIGINT UNSIGNED NOT NULL,
    unit_id BIGINT UNSIGNED NOT NULL,
    purchase_price DECIMAL(12, 2) NOT NULL DEFAULT 0,
    selling_price DECIMAL(12, 2) NOT NULL DEFAULT 0,
    discount_percentage DECIMAL(5, 2) DEFAULT 0,
    tax_percentage DECIMAL(5, 2) DEFAULT 0,
    image_path VARCHAR(500),
    reorder_level INT DEFAULT 10,
    reorder_quantity INT DEFAULT 50,
    is_active BOOLEAN DEFAULT TRUE,
    created_by BIGINT UNSIGNED,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL,
    
    UNIQUE KEY uk_code (code),
    UNIQUE KEY uk_barcode (barcode),
    UNIQUE KEY uk_sku (sku),
    INDEX idx_category_id (category_id),
    INDEX idx_unit_id (unit_id),
    INDEX idx_is_active (is_active),
    INDEX idx_created_by (created_by),
    FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT,
    FOREIGN KEY (unit_id) REFERENCES units(id) ON DELETE RESTRICT,
    FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- جدول المخزون (Inventory)
CREATE TABLE IF NOT EXISTS inventory (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    product_id BIGINT UNSIGNED NOT NULL,
    branch_id BIGINT UNSIGNED NOT NULL,
    quantity_on_hand INT DEFAULT 0,
    quantity_reserved INT DEFAULT 0,
    quantity_available INT GENERATED ALWAYS AS (quantity_on_hand - quantity_reserved) STORED,
    last_stock_check TIMESTAMP NULL,
    last_movement_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    UNIQUE KEY uk_product_branch (product_id, branch_id),
    INDEX idx_product_id (product_id),
    INDEX idx_branch_id (branch_id),
    INDEX idx_quantity_on_hand (quantity_on_hand),
    FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE,
    FOREIGN KEY (branch_id) REFERENCES branches(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ========================================
-- 3. جداول العمليات والمستندات
-- ========================================

-- جدول المشتريات
CREATE TABLE IF NOT EXISTS purchases (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    purchase_number VARCHAR(50) NOT NULL UNIQUE,
    supplier_id BIGINT UNSIGNED,
    branch_id BIGINT UNSIGNED NOT NULL,
    purchase_date DATE NOT NULL,
    due_date DATE,
    total_amount DECIMAL(15, 2) NOT NULL DEFAULT 0,
    tax_amount DECIMAL(15, 2) DEFAULT 0,
    discount_amount DECIMAL(15, 2) DEFAULT 0,
    net_amount DECIMAL(15, 2) NOT NULL DEFAULT 0,
    status ENUM('draft', 'pending', 'received', 'cancelled', 'returned') DEFAULT 'draft',
    notes TEXT,
    created_by BIGINT UNSIGNED,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL,
    
    UNIQUE KEY uk_purchase_number (purchase_number),
    INDEX idx_branch_id (branch_id),
    INDEX idx_purchase_date (purchase_date),
    INDEX idx_status (status),
    INDEX idx_created_by (created_by),
    FOREIGN KEY (branch_id) REFERENCES branches(id) ON DELETE RESTRICT,
    FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- جدول تفاصيل المشتريات
CREATE TABLE IF NOT EXISTS purchase_items (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    purchase_id BIGINT UNSIGNED NOT NULL,
    product_id BIGINT UNSIGNED NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(12, 2) NOT NULL,
    discount_percentage DECIMAL(5, 2) DEFAULT 0,
    tax_percentage DECIMAL(5, 2) DEFAULT 0,
    line_total DECIMAL(15, 2) GENERATED ALWAYS AS 
        (quantity * unit_price * (1 - discount_percentage/100)) STORED,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_purchase_id (purchase_id),
    INDEX idx_product_id (product_id),
    FOREIGN KEY (purchase_id) REFERENCES purchases(id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- جدول المبيعات
CREATE TABLE IF NOT EXISTS sales (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    sale_number VARCHAR(50) NOT NULL UNIQUE,
    customer_id BIGINT UNSIGNED,
    branch_id BIGINT UNSIGNED NOT NULL,
    sale_date DATE NOT NULL,
    total_amount DECIMAL(15, 2) NOT NULL DEFAULT 0,
    tax_amount DECIMAL(15, 2) DEFAULT 0,
    discount_amount DECIMAL(15, 2) DEFAULT 0,
    net_amount DECIMAL(15, 2) NOT NULL DEFAULT 0,
    payment_method ENUM('cash', 'card', 'cheque', 'bank_transfer', 'credit') DEFAULT 'cash',
    payment_status ENUM('pending', 'paid', 'partial', 'refunded') DEFAULT 'pending',
    status ENUM('draft', 'completed', 'cancelled', 'returned') DEFAULT 'draft',
    notes TEXT,
    created_by BIGINT UNSIGNED,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL,
    
    UNIQUE KEY uk_sale_number (sale_number),
    INDEX idx_branch_id (branch_id),
    INDEX idx_sale_date (sale_date),
    INDEX idx_status (status),
    INDEX idx_payment_status (payment_status),
    INDEX idx_created_by (created_by),
    FOREIGN KEY (branch_id) REFERENCES branches(id) ON DELETE RESTRICT,
    FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- جدول تفاصيل المبيعات
CREATE TABLE IF NOT EXISTS sale_items (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    sale_id BIGINT UNSIGNED NOT NULL,
    product_id BIGINT UNSIGNED NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(12, 2) NOT NULL,
    discount_percentage DECIMAL(5, 2) DEFAULT 0,
    tax_percentage DECIMAL(5, 2) DEFAULT 0,
    line_total DECIMAL(15, 2) GENERATED ALWAYS AS 
        (quantity * unit_price * (1 - discount_percentage/100)) STORED,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_sale_id (sale_id),
    INDEX idx_product_id (product_id),
    FOREIGN KEY (sale_id) REFERENCES sales(id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ========================================
-- 4. جداول طلبات التحويل بين الفروع
-- ========================================

-- جدول طلبات التحويل
CREATE TABLE IF NOT EXISTS transfer_requests (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    transfer_number VARCHAR(50) NOT NULL UNIQUE,
    from_branch_id BIGINT UNSIGNED NOT NULL,
    to_branch_id BIGINT UNSIGNED NOT NULL,
    request_date DATE NOT NULL,
    expected_delivery_date DATE,
    status ENUM('pending', 'approved', 'shipped', 'received', 'rejected', 'cancelled') DEFAULT 'pending',
    notes TEXT,
    requested_by BIGINT UNSIGNED,
    approved_by BIGINT UNSIGNED,
    received_by BIGINT UNSIGNED,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL,
    
    UNIQUE KEY uk_transfer_number (transfer_number),
    INDEX idx_from_branch_id (from_branch_id),
    INDEX idx_to_branch_id (to_branch_id),
    INDEX idx_status (status),
    INDEX idx_request_date (request_date),
    FOREIGN KEY (from_branch_id) REFERENCES branches(id) ON DELETE RESTRICT,
    FOREIGN KEY (to_branch_id) REFERENCES branches(id) ON DELETE RESTRICT,
    FOREIGN KEY (requested_by) REFERENCES users(id) ON DELETE SET NULL,
    FOREIGN KEY (approved_by) REFERENCES users(id) ON DELETE SET NULL,
    FOREIGN KEY (received_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- جدول تفاصيل طلبات التحويل
CREATE TABLE IF NOT EXISTS transfer_items (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    transfer_request_id BIGINT UNSIGNED NOT NULL,
    product_id BIGINT UNSIGNED NOT NULL,
    requested_quantity INT NOT NULL,
    shipped_quantity INT DEFAULT 0,
    received_quantity INT DEFAULT 0,
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_transfer_request_id (transfer_request_id),
    INDEX idx_product_id (product_id),
    FOREIGN KEY (transfer_request_id) REFERENCES transfer_requests(id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ========================================
-- 5. جداول طلبات إعادة التخزين (Restock Requests)
-- ========================================

CREATE TABLE IF NOT EXISTS restock_requests (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    restock_number VARCHAR(50) NOT NULL UNIQUE,
    branch_id BIGINT UNSIGNED NOT NULL,
    request_date DATE NOT NULL,
    total_items INT DEFAULT 0,
    status ENUM('draft', 'pending', 'approved', 'processing', 'completed', 'cancelled') DEFAULT 'draft',
    priority ENUM('low', 'medium', 'high', 'urgent') DEFAULT 'medium',
    notes TEXT,
    requested_by BIGINT UNSIGNED,
    approved_by BIGINT UNSIGNED,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL,
    
    UNIQUE KEY uk_restock_number (restock_number),
    INDEX idx_branch_id (branch_id),
    INDEX idx_status (status),
    INDEX idx_priority (priority),
    FOREIGN KEY (branch_id) REFERENCES branches(id) ON DELETE RESTRICT,
    FOREIGN KEY (requested_by) REFERENCES users(id) ON DELETE SET NULL,
    FOREIGN KEY (approved_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- جدول تفاصيل طلبات إعادة التخزين
CREATE TABLE IF NOT EXISTS restock_items (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    restock_request_id BIGINT UNSIGNED NOT NULL,
    product_id BIGINT UNSIGNED NOT NULL,
    current_quantity INT NOT NULL DEFAULT 0,
    requested_quantity INT NOT NULL,
    received_quantity INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_restock_request_id (restock_request_id),
    INDEX idx_product_id (product_id),
    FOREIGN KEY (restock_request_id) REFERENCES restock_requests(id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ========================================
-- 6. جداول حركة المخزون (Stock Movement)
-- ========================================

CREATE TABLE IF NOT EXISTS stock_movements (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    product_id BIGINT UNSIGNED NOT NULL,
    branch_id BIGINT UNSIGNED NOT NULL,
    movement_type ENUM('purchase', 'sale', 'transfer_in', 'transfer_out', 'adjustment', 'return', 'damage') NOT NULL,
    reference_type ENUM('purchase', 'sale', 'transfer', 'adjustment', 'return', 'damage') NOT NULL,
    reference_id BIGINT UNSIGNED,
    reference_number VARCHAR(100),
    quantity_change INT NOT NULL,
    quantity_before INT NOT NULL DEFAULT 0,
    quantity_after INT NOT NULL DEFAULT 0,
    unit_cost DECIMAL(12, 2) DEFAULT 0,
    notes TEXT,
    created_by BIGINT UNSIGNED,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    INDEX idx_product_id (product_id),
    INDEX idx_branch_id (branch_id),
    INDEX idx_movement_type (movement_type),
    INDEX idx_reference_type (reference_type),
    INDEX idx_created_at (created_at),
    INDEX idx_created_by (created_by),
    FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE RESTRICT,
    FOREIGN KEY (branch_id) REFERENCES branches(id) ON DELETE RESTRICT,
    FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ========================================
-- 7. جداول الجودة والعيوب
-- ========================================

CREATE TABLE IF NOT EXISTS quality_checks (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    check_number VARCHAR(50) NOT NULL UNIQUE,
    product_id BIGINT UNSIGNED NOT NULL,
    batch_number VARCHAR(100),
    branch_id BIGINT UNSIGNED NOT NULL,
    check_date DATE NOT NULL,
    total_checked INT NOT NULL,
    defected_count INT DEFAULT 0,
    defect_percentage DECIMAL(5, 2) GENERATED ALWAYS AS 
        (defected_count * 100 / total_checked) STORED,
    status ENUM('passed', 'failed', 'pending_review') DEFAULT 'pending_review',
    notes TEXT,
    checked_by BIGINT UNSIGNED,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    UNIQUE KEY uk_check_number (check_number),
    INDEX idx_product_id (product_id),
    INDEX idx_branch_id (branch_id),
    INDEX idx_check_date (check_date),
    FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE RESTRICT,
    FOREIGN KEY (branch_id) REFERENCES branches(id) ON DELETE RESTRICT,
    FOREIGN KEY (checked_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ========================================
-- 8. جداول التنبيهات والإخطارات
-- ========================================

CREATE TABLE IF NOT EXISTS alerts (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    product_id BIGINT UNSIGNED,
    branch_id BIGINT UNSIGNED,
    alert_type ENUM('low_stock', 'overstock', 'quality_issue', 'expiry_date', 'price_change', 'system') NOT NULL,
    title VARCHAR(255) NOT NULL,
    message TEXT,
    severity ENUM('info', 'warning', 'critical') DEFAULT 'info',
    is_resolved BOOLEAN DEFAULT FALSE,
    resolved_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_alert_type (alert_type),
    INDEX idx_severity (severity),
    INDEX idx_is_resolved (is_resolved),
    INDEX idx_created_at (created_at),
    FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE SET NULL,
    FOREIGN KEY (branch_id) REFERENCES branches(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ========================================
-- 9. جداول الأنشطة والسجلات (Audit Log)
-- ========================================

CREATE TABLE IF NOT EXISTS activity_logs (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    user_id BIGINT UNSIGNED NOT NULL,
    action VARCHAR(255) NOT NULL,
    model_type VARCHAR(255),
    model_id BIGINT UNSIGNED,
    old_values JSON,
    new_values JSON,
    ip_address VARCHAR(45),
    user_agent TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    INDEX idx_user_id (user_id),
    INDEX idx_model_type (model_type),
    INDEX idx_created_at (created_at),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ========================================
-- 10. جداول الإعدادات
-- ========================================

CREATE TABLE IF NOT EXISTS settings (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    key VARCHAR(255) NOT NULL UNIQUE,
    value LONGTEXT,
    description TEXT,
    type ENUM('string', 'number', 'boolean', 'json') DEFAULT 'string',
    is_editable BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    UNIQUE KEY uk_key (key),
    INDEX idx_type (type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ========================================
-- 11. جداول التقارير
-- ========================================

CREATE TABLE IF NOT EXISTS reports (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    report_number VARCHAR(50) NOT NULL UNIQUE,
    report_type ENUM('daily', 'weekly', 'monthly', 'yearly', 'custom') NOT NULL,
    branch_id BIGINT UNSIGNED,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    data JSON,
    file_path VARCHAR(500),
    generated_by BIGINT UNSIGNED,
    generated_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    UNIQUE KEY uk_report_number (report_number),
    INDEX idx_branch_id (branch_id),
    INDEX idx_report_type (report_type),
    INDEX idx_generated_at (generated_at),
    FOREIGN KEY (branch_id) REFERENCES branches(id) ON DELETE SET NULL,
    FOREIGN KEY (generated_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ========================================
-- 12. جداول المرفقات (Attachments)
-- ========================================

CREATE TABLE IF NOT EXISTS attachments (
    id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
    attachable_type VARCHAR(255) NOT NULL,
    attachable_id BIGINT UNSIGNED NOT NULL,
    file_name VARCHAR(255) NOT NULL,
    file_path VARCHAR(500) NOT NULL,
    file_size INT,
    mime_type VARCHAR(100),
    uploaded_by BIGINT UNSIGNED,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    INDEX idx_attachable (attachable_type, attachable_id),
    INDEX idx_uploaded_by (uploaded_by),
    FOREIGN KEY (uploaded_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ========================================
-- VIEWS (المشاهد)
-- ========================================

-- 1. عرض المخزون المنخفض (Low Stock View)
CREATE OR REPLACE VIEW v_low_stock AS
SELECT 
    p.id,
    p.name,
    p.code,
    c.name as category_name,
    b.name as branch_name,
    i.quantity_on_hand,
    p.reorder_level,
    (p.reorder_level - i.quantity_on_hand) as shortage_quantity,
    p.selling_price,
    (p.reorder_level - i.quantity_on_hand) * p.purchase_price as estimated_cost
FROM products p
INNER JOIN categories c ON p.category_id = c.id
INNER JOIN inventory i ON p.id = i.product_id
INNER JOIN branches b ON i.branch_id = b.id
WHERE i.quantity_on_hand < p.reorder_level
AND p.is_active = TRUE
AND b.is_active = TRUE;

-- 2. عرض حركة المخزون اليومية
CREATE OR REPLACE VIEW v_daily_stock_movement AS
SELECT 
    DATE(sm.created_at) as movement_date,
    p.name as product_name,
    b.name as branch_name,
    sm.movement_type,
    COUNT(*) as movement_count,
    SUM(sm.quantity_change) as total_quantity,
    SUM(sm.quantity_change * sm.unit_cost) as total_value
FROM stock_movements sm
INNER JOIN products p ON sm.product_id = p.id
INNER JOIN branches b ON sm.branch_id = b.id
GROUP BY DATE(sm.created_at), p.name, b.name, sm.movement_type;

-- 3. عرض ملخص المخزون (Inventory Summary)
CREATE OR REPLACE VIEW v_inventory_summary AS
SELECT 
    b.id as branch_id,
    b.name as branch_name,
    COUNT(DISTINCT i.product_id) as total_products,
    SUM(i.quantity_on_hand) as total_quantity_on_hand,
    SUM(i.quantity_reserved) as total_quantity_reserved,
    SUM(i.quantity_available) as total_quantity_available,
    SUM(i.quantity_on_hand * p.purchase_price) as total_inventory_value,
    SUM(CASE WHEN i.quantity_on_hand < p.reorder_level THEN 1 ELSE 0 END) as low_stock_items
FROM inventory i
INNER JOIN products p ON i.product_id = p.id
INNER JOIN branches b ON i.branch_id = b.id
WHERE p.is_active = TRUE AND b.is_active = TRUE
GROUP BY b.id, b.name;

-- 4. عرض أداء المبيعات
CREATE OR REPLACE VIEW v_sales_performance AS
SELECT 
    DATE(s.sale_date) as sale_date,
    b.name as branch_name,
    COUNT(DISTINCT s.id) as total_sales,
    COUNT(DISTINCT si.product_id) as total_products_sold,
    SUM(si.quantity) as total_quantity_sold,
    SUM(s.net_amount) as total_sales_amount,
    AVG(s.net_amount) as average_sale_amount
FROM sales s
INNER JOIN sale_items si ON s.id = si.sale_id
INNER JOIN branches b ON s.branch_id = b.id
WHERE s.status = 'completed'
GROUP BY DATE(s.sale_date), b.name;

-- 5. عرض أداء المشتريات
CREATE OR REPLACE VIEW v_purchase_performance AS
SELECT 
    DATE(p.purchase_date) as purchase_date,
    b.name as branch_name,
    COUNT(DISTINCT p.id) as total_purchases,
    COUNT(DISTINCT pi.product_id) as total_products,
    SUM(pi.quantity) as total_quantity,
    SUM(p.net_amount) as total_purchase_amount,
    AVG(p.net_amount) as average_purchase_amount
FROM purchases p
INNER JOIN purchase_items pi ON p.id = pi.purchase_id
INNER JOIN branches b ON p.branch_id = b.id
WHERE p.status = 'received'
GROUP BY DATE(p.purchase_date), b.name;

-- 6. عرض أفضل المنتجات مبيعاً
CREATE OR REPLACE VIEW v_top_selling_products AS
SELECT 
    p.id,
    p.name,
    p.code,
    c.name as category_name,
    SUM(si.quantity) as total_quantity_sold,
    SUM(si.quantity * si.unit_price) as total_sales_amount,
    COUNT(DISTINCT s.id) as sale_count,
    AVG(si.quantity) as avg_quantity_per_sale
FROM products p
INNER JOIN categories c ON p.category_id = c.id
INNER JOIN sale_items si ON p.id = si.product_id
INNER JOIN sales s ON si.sale_id = s.id
WHERE s.status = 'completed'
GROUP BY p.id, p.name, p.code, c.name
ORDER BY total_quantity_sold DESC;

-- 7. عرض تفاصيل طلبات التحويل المعلقة
CREATE OR REPLACE VIEW v_pending_transfers AS
SELECT 
    tr.id,
    tr.transfer_number,
    fb.name as from_branch,
    tb.name as to_branch,
    tr.request_date,
    tr.expected_delivery_date,
    COUNT(ti.id) as item_count,
    SUM(ti.requested_quantity) as total_quantity_requested,
    u.name as requested_by_name
FROM transfer_requests tr
INNER JOIN branches fb ON tr.from_branch_id = fb.id
INNER JOIN branches tb ON tr.to_branch_id = tb.id
INNER JOIN transfer_items ti ON tr.id = ti.transfer_request_id
LEFT JOIN users u ON tr.requested_by = u.id
WHERE tr.status IN ('pending', 'approved', 'shipped')
GROUP BY tr.id, tr.transfer_number, fb.name, tb.name, tr.request_date, 
         tr.expected_delivery_date, u.name;

-- ========================================
-- STORED PROCEDURES (الإجراءات المخزنة)
-- ========================================

-- 1. إجراء لتحديث المخزون بعد عملية شراء
DELIMITER $$

CREATE PROCEDURE sp_update_inventory_after_purchase(
    IN p_product_id BIGINT UNSIGNED,
    IN p_branch_id BIGINT UNSIGNED,
    IN p_quantity INT,
    IN p_reference_id BIGINT UNSIGNED,
    IN p_reference_number VARCHAR(100),
    IN p_unit_cost DECIMAL(12, 2),
    IN p_created_by BIGINT UNSIGNED
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    
    START TRANSACTION;
    
    -- تحديث أو إدراج سجل المخزون
    INSERT INTO inventory (product_id, branch_id, quantity_on_hand, quantity_reserved, last_movement_at)
    VALUES (p_product_id, p_branch_id, p_quantity, 0, NOW())
    ON DUPLICATE KEY UPDATE
        quantity_on_hand = quantity_on_hand + p_quantity,
        last_movement_at = NOW();
    
    -- تسجيل حركة المخزون
    INSERT INTO stock_movements (
        product_id, branch_id, movement_type, reference_type, reference_id,
        reference_number, quantity_change, quantity_before, quantity_after,
        unit_cost, created_by, created_at
    ) VALUES (
        p_product_id, p_branch_id, 'purchase', 'purchase', p_reference_id,
        p_reference_number, p_quantity, 0, p_quantity, p_unit_cost, p_created_by, NOW()
    );
    
    COMMIT;
END$$

DELIMITER ;

-- 2. إجراء لتحديث المخزون بعد عملية بيع
DELIMITER $$

CREATE PROCEDURE sp_update_inventory_after_sale(
    IN p_product_id BIGINT UNSIGNED,
    IN p_branch_id BIGINT UNSIGNED,
    IN p_quantity INT,
    IN p_reference_id BIGINT UNSIGNED,
    IN p_reference_number VARCHAR(100),
    IN p_unit_cost DECIMAL(12, 2),
    IN p_created_by BIGINT UNSIGNED
)
BEGIN
    DECLARE v_current_quantity INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    
    START TRANSACTION;
    
    -- التحقق من توفر الكمية
    SELECT quantity_available INTO v_current_quantity
    FROM inventory
    WHERE product_id = p_product_id AND branch_id = p_branch_id;
    
    IF v_current_quantity IS NULL OR v_current_quantity < p_quantity THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Insufficient inventory quantity';
    END IF;
    
    -- تحديث المخزون
    UPDATE inventory
    SET quantity_on_hand = quantity_on_hand - p_quantity,
        last_movement_at = NOW()
    WHERE product_id = p_product_id AND branch_id = p_branch_id;
    
    -- تسجيل حركة المخزون
    INSERT INTO stock_movements (
        product_id, branch_id, movement_type, reference_type, reference_id,
        reference_number, quantity_change, quantity_before, quantity_after,
        unit_cost, created_by, created_at
    ) VALUES (
        p_product_id, p_branch_id, 'sale', 'sale', p_reference_id,
        p_reference_number, -p_quantity, v_current_quantity, v_current_quantity - p_quantity, 
        p_unit_cost, p_created_by, NOW()
    );
    
    COMMIT;
END$$

DELIMITER ;

-- 3. إجراء لحساب ملخص المبيعات اليومية
DELIMITER $$

CREATE PROCEDURE sp_get_daily_sales_summary(
    IN p_branch_id BIGINT UNSIGNED,
    IN p_date DATE
)
BEGIN
    SELECT 
        DATE(s.sale_date) as sale_date,
        COUNT(DISTINCT s.id) as total_sales,
        COUNT(DISTINCT si.product_id) as total_products,
        SUM(si.quantity) as total_quantity,
        SUM(s.net_amount) as total_amount,
        SUM(CASE WHEN s.payment_status = 'paid' THEN s.net_amount ELSE 0 END) as paid_amount,
        SUM(CASE WHEN s.payment_status = 'pending' THEN s.net_amount ELSE 0 END) as pending_amount
    FROM sales s
    INNER JOIN sale_items si ON s.id = si.sale_id
    WHERE s.branch_id = p_branch_id
    AND DATE(s.sale_date) = p_date
    AND s.status = 'completed';
END$$

DELIMITER ;

-- 4. إجراء لحساب ملخص المشتريات اليومية
DELIMITER $$

CREATE PROCEDURE sp_get_daily_purchase_summary(
    IN p_branch_id BIGINT UNSIGNED,
    IN p_date DATE
)
BEGIN
    SELECT 
        DATE(p.purchase_date) as purchase_date,
        COUNT(DISTINCT p.id) as total_purchases,
        COUNT(DISTINCT pi.product_id) as total_products,
        SUM(pi.quantity) as total_quantity,
        SUM(p.net_amount) as total_amount
    FROM purchases p
    INNER JOIN purchase_items pi ON p.id = pi.purchase_id
    WHERE p.branch_id = p_branch_id
    AND DATE(p.purchase_date) = p_date
    AND p.status = 'received';
END$$

DELIMITER ;

-- 5. إجراء لإنشاء تنبيه مخزون منخفض
DELIMITER $$

CREATE PROCEDURE sp_create_low_stock_alerts()
BEGIN
    INSERT INTO alerts (product_id, branch_id, alert_type, title, message, severity)
    SELECT 
        p.id,
        i.branch_id,
        'low_stock',
        CONCAT(p.name, ' - Low Stock'),
        CONCAT('Product ', p.name, ' in branch ', b.name, ' has quantity ', i.quantity_on_hand, 
               ' which is below reorder level of ', p.reorder_level),
        'warning'
    FROM inventory i
    INNER JOIN products p ON i.product_id = p.id
    INNER JOIN branches b ON i.branch_id = b.id
    WHERE i.quantity_on_hand <= p.reorder_level
    AND p.is_active = TRUE
    AND b.is_active = TRUE
    AND NOT EXISTS (
        SELECT 1 FROM alerts a
        WHERE a.product_id = p.id
        AND a.branch_id = i.branch_id
        AND a.alert_type = 'low_stock'
        AND a.is_resolved = FALSE
    )
    ON DUPLICATE KEY UPDATE id = id;
END$$

DELIMITER ;

-- 6. إجراء لحساب إجمالي قيمة المخزون
DELIMITER $$

CREATE PROCEDURE sp_calculate_inventory_value(
    IN p_branch_id BIGINT UNSIGNED
)
BEGIN
    SELECT 
        b.name as branch_name,
        COUNT(DISTINCT i.product_id) as total_products,
        SUM(i.quantity_on_hand) as total_quantity,
        SUM(i.quantity_on_hand * p.purchase_price) as total_value,
        SUM(i.quantity_on_hand * p.selling_price) as retail_value,
        SUM(i.quantity_on_hand * p.selling_price) - SUM(i.quantity_on_hand * p.purchase_price) as potential_profit
    FROM inventory i
    INNER JOIN products p ON i.product_id = p.id
    INNER JOIN branches b ON i.branch_id = b.id
    WHERE (p_branch_id IS NULL OR i.branch_id = p_branch_id)
    AND p.is_active = TRUE;
END$$

DELIMITER ;

-- ========================================
-- INDEXES الإضافية للأداء
-- ========================================

-- Indexes للبحث والفرز الشامل
CREATE INDEX idx_products_code_name ON products(code, name);
CREATE INDEX idx_products_barcode ON products(barcode);
CREATE INDEX idx_sales_created_at ON sales(created_at);
CREATE INDEX idx_purchases_created_at ON purchases(created_at);
CREATE INDEX idx_stock_movements_created_at ON stock_movements(created_at);
CREATE INDEX idx_inventory_quantity ON inventory(quantity_on_hand);

-- Composite Indexes
CREATE INDEX idx_sales_branch_date ON sales(branch_id, sale_date);
CREATE INDEX idx_purchases_branch_date ON purchases(branch_id, purchase_date);
CREATE INDEX idx_stock_movements_product_branch_date ON stock_movements(product_id, branch_id, created_at);

-- Full-text indexes
ALTER TABLE products ADD FULLTEXT ft_product_search (name, description, code);
ALTER TABLE categories ADD FULLTEXT ft_category_search (name, description);

-- ========================================
-- البيانات الأولية (Initial Data)
-- ========================================

-- إدراج الوحدات الافتراضية
INSERT IGNORE INTO units (name, abbreviation, description, is_active) VALUES
('قطعة', 'PCS', 'وحدة واحدة', TRUE),
('كيلوجرام', 'KG', 'وزن بالكيلوجرام', TRUE),
('لتر', 'L', 'وحدة السعة بالتر', TRUE),
('متر', 'M', 'وحدة الطول بالمتر', TRUE),
('صندوق', 'BOX', 'صندوق من المنتجات', TRUE),
('عبوة', 'PACK', 'عبوة من المنتجات', TRUE);

-- إدراج الفئات الافتراضية
INSERT IGNORE INTO categories (name, slug, description, is_active) VALUES
('الإلكترونيات', 'electronics', 'المنتجات الإلكترونية', TRUE),
('الملابس', 'clothing', 'الملابس والأحذية', TRUE),
('الغذائيات', 'groceries', 'المنتجات الغذائية', TRUE),
('الأثاث', 'furniture', 'الأثاث والمفروشات', TRUE),
('الأدوات والمعدات', 'tools', 'الأدوات والمعدات', TRUE);

-- إدراج الإعدادات الافتراضية
INSERT IGNORE INTO settings (key, value, description, type, is_editable) VALUES
('app_name', 'نظام إدارة المخزون والفروع', 'اسم التطبيق', 'string', TRUE),
('app_currency', 'SAR', 'عملة النظام', 'string', TRUE),
('default_tax_rate', '15', 'نسبة الضريبة الافتراضية', 'number', TRUE),
('low_stock_threshold', '10', 'حد التنبيه للمخزون المنخفض', 'number', TRUE),
('business_name', 'الشركة الأم', 'اسم المؤسسة', 'string', TRUE),
('business_tax_id', '', 'رقم الضريبة', 'string', TRUE);

-- ========================================
-- END OF DATABASE SETUP
-- ========================================