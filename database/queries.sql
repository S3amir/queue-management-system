-- Queue Management System - SQL Queries (Student 4)
-- Run queue_management.sql first, then run this file.
-- If you renamed the database, change the line below to match.

USE queue_management;

-- =========================================================
-- PART 1: STORED PROCEDURES (the main actions of the system)
-- =========================================================

DELIMITER $$

-- 1. TAKE A TICKET
-- A customer chooses a service and gets a number like A001.
-- Numbers restart at 001 every day for each service.
-- Example: CALL take_ticket(1);
DROP PROCEDURE IF EXISTS take_ticket$$
CREATE PROCEDURE take_ticket(IN p_service_id INT)
BEGIN
    DECLARE v_prefix VARCHAR(5);
    DECLARE v_next INT;
    DECLARE v_number VARCHAR(20);
    DECLARE v_ticket_id INT;

    START TRANSACTION;

    -- Lock this service so two customers can't get the same number
    SELECT prefix INTO v_prefix
    FROM services
    WHERE id = p_service_id AND active = TRUE
    FOR UPDATE;

    IF v_prefix IS NULL THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Service not found or not active';
    END IF;

    -- Count today's tickets for this service to get the next number
    SELECT COUNT(*) + 1 INTO v_next
    FROM tickets
    WHERE service_id = p_service_id
      AND created_at >= CURDATE()
      AND created_at < CURDATE() + INTERVAL 1 DAY;

    SET v_number = CONCAT(v_prefix, LPAD(v_next, 3, '0'));

    INSERT INTO tickets (ticket_number, service_id)
    VALUES (v_number, p_service_id);

    SET v_ticket_id = LAST_INSERT_ID();

    INSERT INTO ticket_history (ticket_id, old_status, new_status)
    VALUES (v_ticket_id, NULL, 'waiting');

    COMMIT;

    -- Return the new ticket to the app
    SELECT v_ticket_id AS ticket_id, v_number AS ticket_number;
END$$


-- 2. CALL THE NEXT CUSTOMER
-- An agent at a counter presses "Next".
-- Takes the oldest waiting ticket for that counter's service.
-- Example: CALL call_next(1, 2);  -- counter 1, agent with user id 2
DROP PROCEDURE IF EXISTS call_next$$
CREATE PROCEDURE call_next(IN p_counter_id INT, IN p_user_id INT)
BEGIN
    DECLARE v_service_id INT;
    DECLARE v_ticket_id INT DEFAULT NULL;

    START TRANSACTION;

    SELECT service_id INTO v_service_id
    FROM counters
    WHERE id = p_counter_id AND status = 'open';

    IF v_service_id IS NULL THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Counter is closed or has no service';
    END IF;

    -- Oldest waiting ticket; locked so two counters can't call the same one
    SELECT id INTO v_ticket_id
    FROM tickets
    WHERE service_id = v_service_id
      AND status = 'waiting'
    ORDER BY created_at, id
    LIMIT 1
    FOR UPDATE;

    IF v_ticket_id IS NULL THEN
        COMMIT;
        SELECT NULL AS ticket_id, 'No customers waiting' AS message;
    ELSE
        UPDATE tickets
        SET status = 'called',
            counter_id = p_counter_id,
            called_at = NOW()
        WHERE id = v_ticket_id;

        INSERT INTO ticket_history (ticket_id, old_status, new_status, changed_by)
        VALUES (v_ticket_id, 'waiting', 'called', p_user_id);

        COMMIT;

        SELECT t.id AS ticket_id, t.ticket_number, c.name AS counter_name
        FROM tickets t
        JOIN counters c ON c.id = t.counter_id
        WHERE t.id = v_ticket_id;
    END IF;
END$$


-- 3. FINISH A TICKET
-- After calling, the agent marks the ticket as served or absent.
-- A waiting ticket can also be cancelled.
-- Example: CALL finish_ticket(5, 'served', 2);
DROP PROCEDURE IF EXISTS finish_ticket$$
CREATE PROCEDURE finish_ticket(
    IN p_ticket_id INT,
    IN p_new_status VARCHAR(20),
    IN p_user_id INT
)
BEGIN
    DECLARE v_old_status VARCHAR(20);

    IF p_new_status NOT IN ('served', 'absent', 'cancelled') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Status must be served, absent or cancelled';
    END IF;

    START TRANSACTION;

    SELECT status INTO v_old_status
    FROM tickets
    WHERE id = p_ticket_id
    FOR UPDATE;

    -- Only called tickets can be served/absent; only waiting or called can be cancelled
    IF v_old_status IS NULL
       OR (p_new_status IN ('served', 'absent') AND v_old_status <> 'called')
       OR (p_new_status = 'cancelled' AND v_old_status NOT IN ('waiting', 'called')) THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'This ticket cannot change to that status';
    END IF;

    UPDATE tickets
    SET status = p_new_status,
        finished_at = NOW()
    WHERE id = p_ticket_id;

    INSERT INTO ticket_history (ticket_id, old_status, new_status, changed_by)
    VALUES (p_ticket_id, v_old_status, p_new_status, p_user_id);

    COMMIT;
END$$


-- 4. RECALL A TICKET
-- The customer didn't come; the agent calls the same number again.
-- Example: CALL recall_ticket(5, 2);
DROP PROCEDURE IF EXISTS recall_ticket$$
CREATE PROCEDURE recall_ticket(IN p_ticket_id INT, IN p_user_id INT)
BEGIN
    UPDATE tickets
    SET called_at = NOW()
    WHERE id = p_ticket_id AND status = 'called';

    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Only a called ticket can be recalled';
    END IF;

    INSERT INTO ticket_history (ticket_id, old_status, new_status, changed_by)
    VALUES (p_ticket_id, 'called', 'called', p_user_id);
END$$

DELIMITER ;


-- =========================================================
-- PART 2: VIEWS (ready-made queries for the screens)
-- =========================================================

-- Waiting room display: the last tickets called today
-- Usage: SELECT * FROM v_display_board LIMIT 5;
CREATE OR REPLACE VIEW v_display_board AS
SELECT t.ticket_number,
       c.name AS counter_name,
       s.name AS service_name,
       t.called_at
FROM tickets t
JOIN counters c ON c.id = t.counter_id
JOIN services s ON s.id = t.service_id
WHERE t.status = 'called'
  AND t.called_at >= CURDATE()
ORDER BY t.called_at DESC;

-- How many people are waiting for each service right now
-- Usage: SELECT * FROM v_waiting_count;
CREATE OR REPLACE VIEW v_waiting_count AS
SELECT s.id AS service_id,
       s.name AS service_name,
       COUNT(t.id) AS people_waiting
FROM services s
LEFT JOIN tickets t
       ON t.service_id = s.id
      AND t.status = 'waiting'
WHERE s.active = TRUE
GROUP BY s.id, s.name;

-- Counters with their agent and service (for the admin panel)
-- Usage: SELECT * FROM v_counter_overview;
CREATE OR REPLACE VIEW v_counter_overview AS
SELECT c.id AS counter_id,
       c.name AS counter_name,
       c.status,
       u.name AS agent_name,
       s.name AS service_name
FROM counters c
LEFT JOIN users u ON u.id = c.user_id
LEFT JOIN services s ON s.id = c.service_id;


-- =========================================================
-- PART 3: EVERYDAY QUERIES FOR THE APP
-- (Replace ? with real values in your app code)
-- =========================================================

-- Login: find a user by email (the app checks the password hash)
SELECT id, name, password, role
FROM users
WHERE email = ?;

-- List active services for the ticket machine
SELECT id, name, prefix
FROM services
WHERE active = TRUE
ORDER BY name;

-- Open or close a counter
UPDATE counters SET status = 'open'   WHERE id = ?;
UPDATE counters SET status = 'closed' WHERE id = ?;

-- Assign an agent and a service to a counter
UPDATE counters SET user_id = ?, service_id = ? WHERE id = ?;

-- Current ticket at a counter (agent screen)
SELECT id, ticket_number, called_at
FROM tickets
WHERE counter_id = ? AND status = 'called'
ORDER BY called_at DESC
LIMIT 1;

-- A customer's position in the queue
SELECT COUNT(*) AS people_ahead
FROM tickets
WHERE service_id = (SELECT service_id FROM tickets WHERE id = ?)
  AND status = 'waiting'
  AND created_at < (SELECT created_at FROM tickets WHERE id = ?);

-- Full history of one ticket
SELECT h.old_status, h.new_status, h.changed_at, u.name AS changed_by
FROM ticket_history h
LEFT JOIN users u ON u.id = h.changed_by
WHERE h.ticket_id = ?
ORDER BY h.changed_at;


-- =========================================================
-- PART 4: REPORTS (for the admin)
-- =========================================================

-- Today's summary per service
SELECT s.name AS service_name,
       COUNT(t.id) AS total_tickets,
       SUM(t.status = 'served')    AS served,
       SUM(t.status = 'absent')    AS absent,
       SUM(t.status = 'cancelled') AS cancelled,
       SUM(t.status = 'waiting')   AS still_waiting
FROM services s
LEFT JOIN tickets t
       ON t.service_id = s.id
      AND t.created_at >= CURDATE()
GROUP BY s.id, s.name;

-- Average waiting time and service time today (in minutes)
SELECT s.name AS service_name,
       ROUND(AVG(TIMESTAMPDIFF(SECOND, t.created_at, t.called_at)) / 60, 1)
           AS avg_wait_minutes,
       ROUND(AVG(TIMESTAMPDIFF(SECOND, t.called_at, t.finished_at)) / 60, 1)
           AS avg_service_minutes
FROM tickets t
JOIN services s ON s.id = t.service_id
WHERE t.status = 'served'
  AND t.created_at >= CURDATE()
GROUP BY s.id, s.name;

-- Tickets served by each agent today
SELECT u.name AS agent_name,
       COUNT(*) AS tickets_served
FROM ticket_history h
JOIN users u ON u.id = h.changed_by
WHERE h.new_status = 'served'
  AND h.changed_at >= CURDATE()
GROUP BY u.id, u.name
ORDER BY tickets_served DESC;


-- =========================================================
-- PART 5: QUICK TEST (run these one by one after setup)
-- =========================================================
-- CALL take_ticket(1);           -- gives A001
-- CALL take_ticket(1);           -- gives A002
-- CALL take_ticket(2);           -- gives B001
-- CALL call_next(1, NULL);       -- counter 1 calls A001
-- SELECT * FROM v_display_board; -- shows A001 at Counter 1
-- CALL finish_ticket(1, 'served', NULL);
-- SELECT * FROM v_waiting_count; -- 1 waiting for Information
