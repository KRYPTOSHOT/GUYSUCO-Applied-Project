CREATE DATABASE IF NOT EXISTS pims
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE pims;

CREATE TABLE projects (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    status ENUM('planned', 'active', 'on_hold', 'completed', 'cancelled')
        NOT NULL DEFAULT 'planned',
    start_date DATE,
    end_date DATE,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT chk_projects_timeline
        CHECK (start_date IS NULL OR end_date IS NULL OR end_date >= start_date)
) ENGINE=InnoDB;

CREATE TABLE tasks (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    project_id INT UNSIGNED NOT NULL,
    title VARCHAR(200) NOT NULL,
    description TEXT,
    status ENUM('not_started', 'in_progress', 'blocked', 'completed', 'cancelled')
        NOT NULL DEFAULT 'not_started',
    priority ENUM('low', 'medium', 'high', 'urgent') NOT NULL DEFAULT 'medium',
    start_date DATE,
    due_date DATE,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_tasks_project_id_id (project_id, id),
    CONSTRAINT fk_tasks_project
        FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
    CONSTRAINT chk_tasks_timeline
        CHECK (start_date IS NULL OR due_date IS NULL OR due_date >= start_date)
) ENGINE=InnoDB;

CREATE TABLE comments (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    project_id INT UNSIGNED NOT NULL,
    task_id INT UNSIGNED,
    author_name VARCHAR(150) NOT NULL,
    body TEXT NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_comments_project_id (project_id),
    KEY idx_comments_task_id (task_id),
    CONSTRAINT fk_comments_project
        FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
    CONSTRAINT fk_comments_task_project
        FOREIGN KEY (project_id, task_id)
        REFERENCES tasks(project_id, id) ON DELETE CASCADE,
    CONSTRAINT chk_comments_body CHECK (CHAR_LENGTH(TRIM(body)) > 0)
) ENGINE=InnoDB;

CREATE TABLE spare_parts (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    part_number VARCHAR(100) NOT NULL,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    quantity INT UNSIGNED NOT NULL DEFAULT 0,
    unit VARCHAR(50) NOT NULL DEFAULT 'each',
    location VARCHAR(200),
    minimum_quantity INT UNSIGNED NOT NULL DEFAULT 0,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_spare_parts_part_number (part_number)
) ENGINE=InnoDB;

CREATE TABLE inventory_transactions (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    spare_part_id INT UNSIGNED NOT NULL,
    quantity_change INT NOT NULL,
    reason VARCHAR(500) NOT NULL,
    recorded_by VARCHAR(150),
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_inventory_transactions_spare_part_id (spare_part_id),
    CONSTRAINT fk_inventory_transactions_spare_part
        FOREIGN KEY (spare_part_id) REFERENCES spare_parts(id) ON DELETE RESTRICT,
    CONSTRAINT chk_inventory_transaction_quantity CHECK (quantity_change <> 0)
) ENGINE=InnoDB;

DELIMITER $$

CREATE TRIGGER inventory_transaction_apply
AFTER INSERT ON inventory_transactions
FOR EACH ROW
BEGIN
    UPDATE spare_parts
    SET quantity = quantity + NEW.quantity_change
    WHERE id = NEW.spare_part_id
      AND CAST(quantity AS DECIMAL(20, 0)) + NEW.quantity_change >= 0;

    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Inventory quantity cannot be negative';
    END IF;
END$$

CREATE TABLE machinery (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    asset_number VARCHAR(100) NOT NULL,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    location VARCHAR(200),
    status ENUM('operational', 'maintenance', 'out_of_service', 'retired')
        NOT NULL DEFAULT 'operational',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_machinery_asset_number (asset_number)
) ENGINE=InnoDB$$

CREATE TABLE machinery_status_reports (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    machinery_id INT UNSIGNED NOT NULL,
    status ENUM('operational', 'maintenance', 'out_of_service', 'retired') NOT NULL,
    report TEXT NOT NULL,
    reported_by VARCHAR(150),
    reported_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_machinery_status_reports_machinery_id (machinery_id),
    CONSTRAINT fk_machinery_status_reports_machinery
        FOREIGN KEY (machinery_id) REFERENCES machinery(id) ON DELETE CASCADE,
    CONSTRAINT chk_machinery_status_report CHECK (CHAR_LENGTH(TRIM(report)) > 0)
) ENGINE=InnoDB$$

CREATE TRIGGER machinery_report_update_status
AFTER INSERT ON machinery_status_reports
FOR EACH ROW
BEGIN
    UPDATE machinery
    SET status = NEW.status
    WHERE id = NEW.machinery_id;
END$$

DELIMITER ;

CREATE VIEW low_stock_spare_parts AS
SELECT id, part_number, name, quantity, minimum_quantity, unit, location
FROM spare_parts
WHERE quantity <= minimum_quantity;
