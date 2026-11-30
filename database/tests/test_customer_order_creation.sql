-- Run on a seeded test database in a dedicated connection.
USE parcel_delivery;
DELIMITER $$
CREATE PROCEDURE duy_check_order_creation(IN test_status VARCHAR(20))
BEGIN
    DECLARE customer_id INT;
    DECLARE rejection TEXT DEFAULT NULL;
    DECLARE inserted_rows INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    SELECT MIN(UserID) INTO customer_id FROM CUSTOMER;
    IF customer_id IS NULL OR EXISTS (SELECT 1 FROM DELIVERY_ORDER WHERE OrderID=-91001) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Test needs a customer and unused order ID -91001.';
    END IF;
    UPDATE `USER` SET AccountStatus=test_status WHERE UserID=customer_id;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLSTATE '45000'
            GET DIAGNOSTICS CONDITION 1 rejection=MESSAGE_TEXT;
        INSERT INTO DELIVERY_ORDER
            (OrderID, CustomerID, PickupAddressDetail, PickupDistrict, PickupProvinceCity,
             DeliveryAddressDetail, DeliveryDistrict, DeliveryProvinceCity, ServiceType,
             PickupContactName, PickupContactPhone, DeliveryContactName, DeliveryContactPhone, Distance)
        VALUES (-91001, customer_id,'A','D1','HCM','B','D2','HCM','Standard',
                'Sender','0900000001','Recipient','0900000002',2);
    END;
    SELECT COUNT(*) INTO inserted_rows FROM DELIVERY_ORDER WHERE OrderID=-91001;
    ROLLBACK;
    IF NOT ((test_status='active' AND rejection IS NULL AND inserted_rows=1)
        OR (test_status IN ('suspended','closed') AND inserted_rows=0
            AND (rejection <=> 'Order creation requires an active customer account.'))) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unexpected order creation result.';
    END IF;
    SELECT test_status AS AccountStatus, 'PASS' AS Result;
END$$
DELIMITER ;
CALL duy_check_order_creation('active');
CALL duy_check_order_creation('suspended');
CALL duy_check_order_creation('closed');
DROP PROCEDURE duy_check_order_creation;
