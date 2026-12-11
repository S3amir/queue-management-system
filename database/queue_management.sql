

CREATE DATABASE IF NOT EXISTS queue_management
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE queue_management;

-- 1. utilisateur
CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    role ENUM('admin', 'agent') NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. les service
CREATE TABLE services (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    prefix VARCHAR(5) NOT NULL UNIQUE,
    active BOOLEAN DEFAULT TRUE
);

-- 3. compteur
CREATE TABLE counters (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(50) NOT NULL,
    user_id INT NULL,
    service_id INT NULL,
    status ENUM('open', 'closed') DEFAULT 'closed',

    FOREIGN KEY (user_id) REFERENCES users(id)
        ON DELETE SET NULL,

    FOREIGN KEY (service_id) REFERENCES services(id)
        ON DELETE SET NULL
);

-- 4. billet
CREATE TABLE tickets (
    id INT AUTO_INCREMENT PRIMARY KEY,
    ticket_number VARCHAR(20) NOT NULL,
    service_id INT NOT NULL,
    counter_id INT NULL,

    status ENUM(
        'waiting',
        'called',
        'served',
        'absent',
        'cancelled'
    ) DEFAULT 'waiting',

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    called_at DATETIME NULL,
    finished_at DATETIME NULL,

    FOREIGN KEY (service_id) REFERENCES services(id),
    FOREIGN KEY (counter_id) REFERENCES counters(id),

    INDEX idx_queue (service_id, status, created_at),
    INDEX idx_ticket_number (ticket_number, created_at)
);

-- 5. historique du billet
CREATE TABLE ticket_history (
    id INT AUTO_INCREMENT PRIMARY KEY,
    ticket_id INT NOT NULL,
    old_status VARCHAR(20) NULL,
    new_status VARCHAR(20) NOT NULL,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    changed_by INT NULL,

    FOREIGN KEY (ticket_id) REFERENCES tickets(id),
    FOREIGN KEY (changed_by) REFERENCES users(id)
        ON DELETE SET NULL
);

-- example des service
INSERT INTO services (name, prefix) VALUES
('Information', 'A'),
('Payment', 'B'),
('Registration', 'C');

-- example des compteur
INSERT INTO counters (name, service_id, status) VALUES
('Counter 1', 1, 'open'),
('Counter 2', 2, 'open'),
('Counter 3', 3, 'open');
