-- ============================================================================
-- 03_triggers.sql | A2 - Section 2.2 (1 point)
-- STARTER FILE: implement one business-constraint trigger set and one
-- derived-attribute trigger set. Test them with the scripts in database/tests.
-- ============================================================================
USE parcel_delivery;

-- ---------------------------------------------------------------------------
-- 2.2.1 BUSINESS CONSTRAINT — Duy: A1 #6.
-- CancellationReason is enforced by ck_order_cancel_reason in the table.
DELIMITER $$
CREATE TRIGGER trg_order_no_initial_completion
BEFORE INSERT ON DELIVERY_ORDER
FOR EACH ROW
BEGIN
    IF NEW.OrderStatus = 'completed' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Create the order before completing its assignment.';
    END IF;
END$$

CREATE TRIGGER trg_order_preserve_completed
BEFORE UPDATE ON DELIVERY_ORDER
FOR EACH ROW
BEGIN
    DECLARE v_assignment_status VARCHAR(20);
    DECLARE v_assignment_completed DATETIME;
    IF OLD.OrderStatus = 'completed'
       AND NOT (NEW.OrderStatus <=> 'completed') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Completed order cannot change to another status.';
    END IF;

    IF NEW.OrderStatus = 'completed' AND OLD.OrderStatus <> 'completed' THEN
        -- Use the most recently accepted assignment, with AssignmentNo as tie breaker.
        SELECT AssignmentStatus, CompleteDate
          INTO v_assignment_status, v_assignment_completed
          FROM DELIVERY_ASSIGNMENT
         WHERE OrderID = OLD.OrderID AND AcceptedDate IS NOT NULL
         ORDER BY AcceptedDate DESC, AssignmentNo DESC
         LIMIT 1 FOR SHARE;
        IF NOT (v_assignment_status <=> 'completed')
           OR v_assignment_completed IS NULL
           OR NEW.CompleteDate IS NULL
           OR NEW.CompleteDate < v_assignment_completed THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Order completion requires a successfully completed assignment.';
        END IF;
    END IF;
END$$
DELIMITER ;

-- ---------------------------------------------------------------------------

-- 2.2.2 DERIVED ATTRIBUTE CHOSEN FROM A1: SHIPPER.AverageRating
-- Implemented by: Lê Tuấn
-- Definition from A1 (#14): average rating from FEEDBACK submitted by Customers
-- about the shipper. Feedback submitted by the shipper about the customer is excluded.
--
-- DML operations that affect AverageRating:
--   * INSERT into FEEDBACK: when a new customer feedback is added.
--   * UPDATE on FEEDBACK: when Rating, ShipperID, or FeedbackType changes.
--   * DELETE from FEEDBACK: when a customer feedback is removed.
--
-- Formula:
--   AverageRating = ROUND(AVG(Rating), 2) for FeedbackType = 'customer'.
--   COALESCE to 0.00 if no customer feedback records exist.

DELIMITER $$

DROP TRIGGER IF EXISTS trg_feedback_after_insert$$
CREATE TRIGGER trg_feedback_after_insert
AFTER INSERT ON FEEDBACK
FOR EACH ROW
BEGIN
    IF NEW.FeedbackType = 'customer' THEN
        UPDATE SHIPPER
        SET AverageRating = COALESCE((
            SELECT ROUND(AVG(Rating), 2)
            FROM FEEDBACK
            WHERE ShipperID = NEW.ShipperID
              AND FeedbackType = 'customer'
        ), 0.00)
        WHERE UserID = NEW.ShipperID;
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_feedback_after_update$$
CREATE TRIGGER trg_feedback_after_update
AFTER UPDATE ON FEEDBACK
FOR EACH ROW
BEGIN
    -- Case 1: ShipperID reassigned to another shipper
    IF OLD.ShipperID <> NEW.ShipperID THEN
        IF OLD.FeedbackType = 'customer' THEN
            UPDATE SHIPPER
            SET AverageRating = COALESCE((
                SELECT ROUND(AVG(Rating), 2)
                FROM FEEDBACK
                WHERE ShipperID = OLD.ShipperID
                  AND FeedbackType = 'customer'
            ), 0.00)
            WHERE UserID = OLD.ShipperID;
        END IF;

        IF NEW.FeedbackType = 'customer' THEN
            UPDATE SHIPPER
            SET AverageRating = COALESCE((
                SELECT ROUND(AVG(Rating), 2)
                FROM FEEDBACK
                WHERE ShipperID = NEW.ShipperID
                  AND FeedbackType = 'customer'
            ), 0.00)
            WHERE UserID = NEW.ShipperID;
        END IF;
    ELSE
        -- Case 2: Same ShipperID, but Rating or FeedbackType changed
        IF (OLD.Rating <> NEW.Rating) OR (OLD.FeedbackType <> NEW.FeedbackType) THEN
            UPDATE SHIPPER
            SET AverageRating = COALESCE((
                SELECT ROUND(AVG(Rating), 2)
                FROM FEEDBACK
                WHERE ShipperID = NEW.ShipperID
                  AND FeedbackType = 'customer'
            ), 0.00)
            WHERE UserID = NEW.ShipperID;
        END IF;
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_feedback_after_delete$$
CREATE TRIGGER trg_feedback_after_delete
AFTER DELETE ON FEEDBACK
FOR EACH ROW
BEGIN
    IF OLD.FeedbackType = 'customer' THEN
        UPDATE SHIPPER
        SET AverageRating = COALESCE((
            SELECT ROUND(AVG(Rating), 2)
            FROM FEEDBACK
            WHERE ShipperID = OLD.ShipperID
              AND FeedbackType = 'customer'
        ), 0.00)
        WHERE UserID = OLD.ShipperID;
    END IF;
END$$

DELIMITER ;

-- SEMANTIC CONSTRAINT 1:
DELIMITER $$
CREATE TRIGGER trg_order_require_active_customer
BEFORE INSERT ON DELIVERY_ORDER FOR EACH ROW
BEGIN
    DECLARE account_status VARCHAR(20);
    SELECT AccountStatus INTO account_status FROM `USER`
    WHERE UserID = NEW.CustomerID FOR SHARE;
    IF NOT (account_status <=> 'active') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Order creation requires an active customer account.';
    END IF;
END$$
DELIMITER ;

DELIMITER $$

DROP TRIGGER IF EXISTS trg_assignment_require_active_shipper_bi$$
CREATE TRIGGER trg_assignment_require_active_shipper_bi
BEFORE INSERT ON DELIVERY_ASSIGNMENT
FOR EACH ROW
BEGIN
    DECLARE v_account_status VARCHAR(20);
    DECLARE v_availability_status VARCHAR(20);
    IF NEW.AssignmentStatus = 'accepted' THEN
        SELECT u.AccountStatus, s.AvailabilityStatus
        INTO v_account_status, v_availability_status
        FROM SHIPPER s
        JOIN `USER` u ON u.UserID = s.UserID
        WHERE s.UserID = NEW.ShipperID;
        IF NOT (v_account_status <=> 'active') THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'An inactive Shipper cannot accept a delivery assignment.';
        END IF;
        IF NOT (v_availability_status <=> 'available') THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Shipper must be available to accept an assignment.';
        END IF;
    END IF;
END$$
DELIMITER ;