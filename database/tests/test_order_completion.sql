USE parcel_delivery;
-- Run after loading the sample data, in a dedicated test connection.
DELIMITER $$
CREATE PROCEDURE duy_test_order_completion()
BEGIN
    DECLARE actual_error INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

    START TRANSACTION;
    SET actual_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
            GET DIAGNOSTICS CONDITION 1 actual_error = MYSQL_ERRNO;
        UPDATE DELIVERY_ORDER SET OrderStatus='completed', CompleteDate='2026-11-01 11:00:00' WHERE OrderID=92001;
    END;
    ROLLBACK;
    IF actual_error <> 1644 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Failed: No assignment';
    END IF;
    SELECT 'No assignment' AS TestCase, 'PASS' AS Result;

    START TRANSACTION;
    SET actual_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
            GET DIAGNOSTICS CONDITION 1 actual_error = MYSQL_ERRNO;
        UPDATE DELIVERY_ORDER SET OrderStatus='completed', CompleteDate='2026-11-01 11:00:00' WHERE OrderID=92003;
    END;
    ROLLBACK;
    IF actual_error <> 1644 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Failed: Accepted assignment';
    END IF;
    SELECT 'Accepted assignment' AS TestCase, 'PASS' AS Result;

    START TRANSACTION;
    SET actual_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
            GET DIAGNOSTICS CONDITION 1 actual_error = MYSQL_ERRNO;
        UPDATE DELIVERY_ASSIGNMENT SET AssignmentStatus='completed', CompleteDate='2026-11-01 11:00:00' WHERE OrderID=92003;
    UPDATE DELIVERY_ORDER SET OrderStatus='completed', CompleteDate='2026-11-01 11:00:00' WHERE OrderID=92003;
    END;
    ROLLBACK;
    IF actual_error <> 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Failed: Successful assignment';
    END IF;
    SELECT 'Successful assignment' AS TestCase, 'PASS' AS Result;

    START TRANSACTION;
    SET actual_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
            GET DIAGNOSTICS CONDITION 1 actual_error = MYSQL_ERRNO;
        UPDATE DELIVERY_ORDER SET OrderStatus='cancelled', CancellationReason=' ' WHERE OrderID=92001;
    END;
    ROLLBACK;
    IF actual_error <> 3819 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Failed: Cancellation without reason';
    END IF;
    SELECT 'Cancellation without reason' AS TestCase, 'PASS' AS Result;

END$$
DELIMITER ;
CALL duy_test_order_completion();
DROP PROCEDURE duy_test_order_completion;\n