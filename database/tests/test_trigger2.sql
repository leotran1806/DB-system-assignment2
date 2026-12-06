DELIMITER $$

DROP PROCEDURE IF EXISTS tuan_test_trigger2$$
CREATE PROCEDURE tuan_test_trigger2()
BEGIN
    DECLARE failures INT DEFAULT 0;
    DECLARE actual_rating DECIMAL(3,2) DEFAULT 0.00;
    DECLARE actual_count INT DEFAULT 0;
    DECLARE start_rating_91207 DECIMAL(3,2) DEFAULT 0.00;
    DECLARE start_rating_91208 DECIMAL(3,2) DEFAULT 0.00;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- Ensure base sample data is present
    SELECT COUNT(*) INTO actual_count FROM SHIPPER WHERE UserID IN (91207, 91208);
    IF actual_count < 2 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Please load 01_create_tables and 02_sample_data before running tests.';
    END IF;

    -- Record starting AverageRating for Shipper 91208 (fresh shipper, expected 0.00)
    SELECT AverageRating INTO start_rating_91208 FROM SHIPPER WHERE UserID = 91208;

    -- ------------------------------------------------------------------------
    -- T1: Verify starting state of Shipper 91208 with 0 customer feedback (AverageRating = 0.00)
    -- ------------------------------------------------------------------------
    SELECT 'T1: baseline AverageRating for shipper 91208 with no customer feedback' AS Test,
        IF(start_rating_91208 = 0.00, 'PASS', 'FAIL') AS Result,
        start_rating_91208 AS CurrentRating;
    SET failures = failures + IF(start_rating_91208 = 0.00, 0, 1);

    -- ------------------------------------------------------------------------
    -- T2: INSERT 1st Customer Feedback (Rating 4) -> AverageRating becomes 4.00
    -- ------------------------------------------------------------------------
    START TRANSACTION;
    INSERT INTO DELIVERY_ORDER (OrderID, CustomerID, PickupAddressDetail, PickupDistrict, PickupProvinceCity, DeliveryAddressDetail, DeliveryDistrict, DeliveryProvinceCity, CreatedDate, ServiceType, PickupContactName, PickupContactPhone, DeliveryContactName, DeliveryContactPhone, Distance, CODAmount, OrderStatus, Note, CompleteDate, CancellationReason)
    VALUES (99001, 91001, '10 Le Loi', 'District 1', 'Ho Chi Minh City', '20 Nguyen Hue', 'District 1', 'Ho Chi Minh City', '2026-11-05 08:00:00', 'Standard', 'Test Sender 1', '0909999001', 'Test Receiver 1', '0919999001', 3.00, 0, 'accepted', 'Trigger test order 1', NULL, NULL);

    INSERT INTO DELIVERY_ASSIGNMENT (OrderID, AssignmentNo, ShipperID, AssignedDate, AcceptedDate, CompleteDate, AssignmentStatus, RejectionReason)
    VALUES (99001, 1, 91208, '2026-11-05 08:05:00', '2026-11-05 08:10:00', '2026-11-05 09:00:00', 'completed', NULL);

    UPDATE DELIVERY_ORDER SET OrderStatus = 'completed', CompleteDate = '2026-11-05 09:00:00' WHERE OrderID = 99001;

    INSERT INTO FEEDBACK (FeedbackID, OrderID, CustomerID, ShipperID, Rating, Comment, CreatedDate, FeedbackType)
    VALUES (95001, 99001, 91001, 91208, 4, 'Test customer review 4 stars', NOW(), 'customer');

    SELECT AverageRating INTO actual_rating FROM SHIPPER WHERE UserID = 91208;
    SELECT 'T2: INSERT customer feedback (Rating=4) -> AverageRating=4.00' AS Test,
        IF(actual_rating = 4.00, 'PASS', 'FAIL') AS Result,
        actual_rating AS CurrentRating;
    SET failures = failures + IF(actual_rating = 4.00, 0, 1);
    ROLLBACK;

    -- ------------------------------------------------------------------------
    -- T3: INSERT multiple Customer Feedbacks (Rating 4 and Rating 5) -> AverageRating = 4.50
    -- ------------------------------------------------------------------------
    START TRANSACTION;
    INSERT INTO DELIVERY_ORDER (OrderID, CustomerID, PickupAddressDetail, PickupDistrict, PickupProvinceCity, DeliveryAddressDetail, DeliveryDistrict, DeliveryProvinceCity, CreatedDate, ServiceType, PickupContactName, PickupContactPhone, DeliveryContactName, DeliveryContactPhone, Distance, CODAmount, OrderStatus, Note, CompleteDate, CancellationReason) VALUES
    (99001, 91001, '10 Le Loi', 'District 1', 'Ho Chi Minh City', '20 Nguyen Hue', 'District 1', 'Ho Chi Minh City', '2026-11-05 08:00:00', 'Standard', 'Test Sender 1', '0909999001', 'Test Receiver 1', '0919999001', 3.00, 0, 'accepted', 'Trigger test order 1', NULL, NULL),
    (99002, 91002, '15 Dong Khoi', 'District 1', 'Ho Chi Minh City', '25 Hai Ba Trung', 'District 3', 'Ho Chi Minh City', '2026-11-05 10:00:00', 'Express', 'Test Sender 2', '0909999002', 'Test Receiver 2', '0919999002', 4.00, 0, 'accepted', 'Trigger test order 2', NULL, NULL);

    INSERT INTO DELIVERY_ASSIGNMENT (OrderID, AssignmentNo, ShipperID, AssignedDate, AcceptedDate, CompleteDate, AssignmentStatus, RejectionReason) VALUES
    (99001, 1, 91208, '2026-11-05 08:05:00', '2026-11-05 08:10:00', '2026-11-05 09:00:00', 'completed', NULL),
    (99002, 1, 91208, '2026-11-05 10:05:00', '2026-11-05 10:10:00', '2026-11-05 11:00:00', 'completed', NULL);

    UPDATE DELIVERY_ORDER SET OrderStatus = 'completed', CompleteDate = '2026-11-05 09:00:00' WHERE OrderID = 99001;
    UPDATE DELIVERY_ORDER SET OrderStatus = 'completed', CompleteDate = '2026-11-05 11:00:00' WHERE OrderID = 99002;

    INSERT INTO FEEDBACK (FeedbackID, OrderID, CustomerID, ShipperID, Rating, Comment, CreatedDate, FeedbackType)
    VALUES (95001, 99001, 91001, 91208, 4, 'Test review 1', NOW(), 'customer');
    INSERT INTO FEEDBACK (FeedbackID, OrderID, CustomerID, ShipperID, Rating, Comment, CreatedDate, FeedbackType)
    VALUES (95002, 99002, 91002, 91208, 5, 'Test review 2', NOW(), 'customer');

    SELECT AverageRating INTO actual_rating FROM SHIPPER WHERE UserID = 91208;
    SELECT 'T3: INSERT two customer feedbacks (4 and 5) -> AverageRating=4.50' AS Test,
        IF(actual_rating = 4.50, 'PASS', 'FAIL') AS Result,
        actual_rating AS CurrentRating;
    SET failures = failures + IF(actual_rating = 4.50, 0, 1);
    ROLLBACK;

    -- ------------------------------------------------------------------------
    -- T4: INSERT Shipper Feedback (Rating 1, FeedbackType='shipper') -> must NOT alter AverageRating
    -- ------------------------------------------------------------------------
    START TRANSACTION;
    INSERT INTO DELIVERY_ORDER (OrderID, CustomerID, PickupAddressDetail, PickupDistrict, PickupProvinceCity, DeliveryAddressDetail, DeliveryDistrict, DeliveryProvinceCity, CreatedDate, ServiceType, PickupContactName, PickupContactPhone, DeliveryContactName, DeliveryContactPhone, Distance, CODAmount, OrderStatus, Note, CompleteDate, CancellationReason)
    VALUES (99001, 91001, '10 Le Loi', 'District 1', 'Ho Chi Minh City', '20 Nguyen Hue', 'District 1', 'Ho Chi Minh City', '2026-11-05 08:00:00', 'Standard', 'Test Sender 1', '0909999001', 'Test Receiver 1', '0919999001', 3.00, 0, 'accepted', 'Trigger test order 1', NULL, NULL);

    INSERT INTO DELIVERY_ASSIGNMENT (OrderID, AssignmentNo, ShipperID, AssignedDate, AcceptedDate, CompleteDate, AssignmentStatus, RejectionReason)
    VALUES (99001, 1, 91208, '2026-11-05 08:05:00', '2026-11-05 08:10:00', '2026-11-05 09:00:00', 'completed', NULL);

    UPDATE DELIVERY_ORDER SET OrderStatus = 'completed', CompleteDate = '2026-11-05 09:00:00' WHERE OrderID = 99001;

    INSERT INTO FEEDBACK (FeedbackID, OrderID, CustomerID, ShipperID, Rating, Comment, CreatedDate, FeedbackType)
    VALUES (95001, 99001, 91001, 91208, 4, 'Customer review', NOW(), 'customer');
    INSERT INTO FEEDBACK (FeedbackID, OrderID, CustomerID, ShipperID, Rating, Comment, CreatedDate, FeedbackType)
    VALUES (95002, 99001, 91001, 91208, 1, 'Shipper review about customer', NOW(), 'shipper');

    SELECT AverageRating INTO actual_rating FROM SHIPPER WHERE UserID = 91208;
    SELECT 'T4: INSERT shipper feedback (Rating=1) -> AverageRating unchanged at 4.00' AS Test,
        IF(actual_rating = 4.00, 'PASS', 'FAIL') AS Result,
        actual_rating AS CurrentRating;
    SET failures = failures + IF(actual_rating = 4.00, 0, 1);
    ROLLBACK;

    -- ------------------------------------------------------------------------
    -- T5: UPDATE Customer Feedback Rating (4 -> 2) -> AverageRating recomputed
    -- ------------------------------------------------------------------------
    START TRANSACTION;
    INSERT INTO DELIVERY_ORDER (OrderID, CustomerID, PickupAddressDetail, PickupDistrict, PickupProvinceCity, DeliveryAddressDetail, DeliveryDistrict, DeliveryProvinceCity, CreatedDate, ServiceType, PickupContactName, PickupContactPhone, DeliveryContactName, DeliveryContactPhone, Distance, CODAmount, OrderStatus, Note, CompleteDate, CancellationReason) VALUES
    (99001, 91001, '10 Le Loi', 'District 1', 'Ho Chi Minh City', '20 Nguyen Hue', 'District 1', 'Ho Chi Minh City', '2026-11-05 08:00:00', 'Standard', 'Test Sender 1', '0909999001', 'Test Receiver 1', '0919999001', 3.00, 0, 'accepted', 'Trigger test order 1', NULL, NULL),
    (99002, 91002, '15 Dong Khoi', 'District 1', 'Ho Chi Minh City', '25 Hai Ba Trung', 'District 3', 'Ho Chi Minh City', '2026-11-05 10:00:00', 'Express', 'Test Sender 2', '0909999002', 'Test Receiver 2', '0919999002', 4.00, 0, 'accepted', 'Trigger test order 2', NULL, NULL);

    INSERT INTO DELIVERY_ASSIGNMENT (OrderID, AssignmentNo, ShipperID, AssignedDate, AcceptedDate, CompleteDate, AssignmentStatus, RejectionReason) VALUES
    (99001, 1, 91208, '2026-11-05 08:05:00', '2026-11-05 08:10:00', '2026-11-05 09:00:00', 'completed', NULL),
    (99002, 1, 91208, '2026-11-05 10:05:00', '2026-11-05 10:10:00', '2026-11-05 11:00:00', 'completed', NULL);

    UPDATE DELIVERY_ORDER SET OrderStatus = 'completed', CompleteDate = '2026-11-05 09:00:00' WHERE OrderID = 99001;
    UPDATE DELIVERY_ORDER SET OrderStatus = 'completed', CompleteDate = '2026-11-05 11:00:00' WHERE OrderID = 99002;

    INSERT INTO FEEDBACK (FeedbackID, OrderID, CustomerID, ShipperID, Rating, Comment, CreatedDate, FeedbackType)
    VALUES (95001, 99001, 91001, 91208, 4, 'Initial 4 star review', NOW(), 'customer');
    INSERT INTO FEEDBACK (FeedbackID, OrderID, CustomerID, ShipperID, Rating, Comment, CreatedDate, FeedbackType)
    VALUES (95002, 99002, 91002, 91208, 5, '5 star review', NOW(), 'customer');

    UPDATE FEEDBACK SET Rating = 2 WHERE FeedbackID = 95001;

    SELECT AverageRating INTO actual_rating FROM SHIPPER WHERE UserID = 91208;
    SELECT 'T5: UPDATE rating from 4 to 2 -> AverageRating recomputed to 3.50' AS Test,
        IF(actual_rating = 3.50, 'PASS', 'FAIL') AS Result,
        actual_rating AS CurrentRating;
    SET failures = failures + IF(actual_rating = 3.50, 0, 1);
    ROLLBACK;

    -- ------------------------------------------------------------------------
    -- T6: UPDATE ShipperID (Reassign feedback from Shipper 91208 to Shipper 91207)
    -- Both old and new shippers must be recomputed!
    -- ------------------------------------------------------------------------
    START TRANSACTION;
    INSERT INTO DELIVERY_ORDER (OrderID, CustomerID, PickupAddressDetail, PickupDistrict, PickupProvinceCity, DeliveryAddressDetail, DeliveryDistrict, DeliveryProvinceCity, CreatedDate, ServiceType, PickupContactName, PickupContactPhone, DeliveryContactName, DeliveryContactPhone, Distance, CODAmount, OrderStatus, Note, CompleteDate, CancellationReason) VALUES
    (99001, 91001, '10 Le Loi', 'District 1', 'Ho Chi Minh City', '20 Nguyen Hue', 'District 1', 'Ho Chi Minh City', '2026-11-05 08:00:00', 'Standard', 'Test Sender 1', '0909999001', 'Test Receiver 1', '0919999001', 3.00, 0, 'accepted', 'Trigger test order 1', NULL, NULL),
    (99002, 91002, '15 Dong Khoi', 'District 1', 'Ho Chi Minh City', '25 Hai Ba Trung', 'District 3', 'Ho Chi Minh City', '2026-11-05 10:00:00', 'Express', 'Test Sender 2', '0909999002', 'Test Receiver 2', '0919999002', 4.00, 0, 'accepted', 'Trigger test order 2', NULL, NULL);

    INSERT INTO DELIVERY_ASSIGNMENT (OrderID, AssignmentNo, ShipperID, AssignedDate, AcceptedDate, CompleteDate, AssignmentStatus, RejectionReason) VALUES
    (99001, 1, 91208, '2026-11-05 08:05:00', '2026-11-05 08:10:00', '2026-11-05 09:00:00', 'completed', NULL),
    (99002, 1, 91208, '2026-11-05 10:05:00', '2026-11-05 10:10:00', '2026-11-05 11:00:00', 'completed', NULL);

    UPDATE DELIVERY_ORDER SET OrderStatus = 'completed', CompleteDate = '2026-11-05 09:00:00' WHERE OrderID = 99001;
    UPDATE DELIVERY_ORDER SET OrderStatus = 'completed', CompleteDate = '2026-11-05 11:00:00' WHERE OrderID = 99002;

    INSERT INTO FEEDBACK (FeedbackID, OrderID, CustomerID, ShipperID, Rating, Comment, CreatedDate, FeedbackType)
    VALUES (95001, 99001, 91001, 91208, 2, 'Review to move', NOW(), 'customer');
    INSERT INTO FEEDBACK (FeedbackID, OrderID, CustomerID, ShipperID, Rating, Comment, CreatedDate, FeedbackType)
    VALUES (95002, 99002, 91002, 91208, 5, 'Review to keep', NOW(), 'customer');

    -- Reassign 95001 to Shipper 91207:
    -- Shipper 91208 now has only Rating 5 -> AverageRating = 5.00
    -- Shipper 91207 receives Rating 2 -> AverageRating = 2.00
    UPDATE FEEDBACK SET ShipperID = 91207 WHERE FeedbackID = 95001;

    SELECT AverageRating INTO actual_rating FROM SHIPPER WHERE UserID = 91208;
    SELECT AverageRating INTO start_rating_91207 FROM SHIPPER WHERE UserID = 91207;

    SELECT 'T6: UPDATE ShipperID -> both old shipper (5.00) and new shipper (2.00) updated' AS Test,
        IF(actual_rating = 5.00 AND start_rating_91207 = 2.00, 'PASS', 'FAIL') AS Result,
        CONCAT('OldShipper=', actual_rating, ', NewShipper=', start_rating_91207) AS CurrentRating;
    SET failures = failures + IF(actual_rating = 5.00 AND start_rating_91207 = 2.00, 0, 1);
    ROLLBACK;

    -- ------------------------------------------------------------------------
    -- T7: DELETE Customer Feedback -> AverageRating recalculated back to 0.00
    -- ------------------------------------------------------------------------
    START TRANSACTION;
    INSERT INTO DELIVERY_ORDER (OrderID, CustomerID, PickupAddressDetail, PickupDistrict, PickupProvinceCity, DeliveryAddressDetail, DeliveryDistrict, DeliveryProvinceCity, CreatedDate, ServiceType, PickupContactName, PickupContactPhone, DeliveryContactName, DeliveryContactPhone, Distance, CODAmount, OrderStatus, Note, CompleteDate, CancellationReason)
    VALUES (99001, 91001, '10 Le Loi', 'District 1', 'Ho Chi Minh City', '20 Nguyen Hue', 'District 1', 'Ho Chi Minh City', '2026-11-05 08:00:00', 'Standard', 'Test Sender 1', '0909999001', 'Test Receiver 1', '0919999001', 3.00, 0, 'accepted', 'Trigger test order 1', NULL, NULL);

    INSERT INTO DELIVERY_ASSIGNMENT (OrderID, AssignmentNo, ShipperID, AssignedDate, AcceptedDate, CompleteDate, AssignmentStatus, RejectionReason)
    VALUES (99001, 1, 91208, '2026-11-05 08:05:00', '2026-11-05 08:10:00', '2026-11-05 09:00:00', 'completed', NULL);

    UPDATE DELIVERY_ORDER SET OrderStatus = 'completed', CompleteDate = '2026-11-05 09:00:00' WHERE OrderID = 99001;

    INSERT INTO FEEDBACK (FeedbackID, OrderID, CustomerID, ShipperID, Rating, Comment, CreatedDate, FeedbackType)
    VALUES (95001, 99001, 91001, 91208, 5, 'Single customer review', NOW(), 'customer');

    DELETE FROM FEEDBACK WHERE FeedbackID = 95001;

    SELECT AverageRating INTO actual_rating FROM SHIPPER WHERE UserID = 91208;
    SELECT 'T7: DELETE customer feedback -> AverageRating resets to 0.00' AS Test,
        IF(actual_rating = 0.00, 'PASS', 'FAIL') AS Result,
        actual_rating AS CurrentRating;
    SET failures = failures + IF(actual_rating = 0.00, 0, 1);
    ROLLBACK;

    -- ------------------------------------------------------------------------
    -- Final Summary
    -- ------------------------------------------------------------------------
    SELECT failures AS FailedTests, IF(failures = 0, 'ALL PASS', 'TESTS FAILED') AS Summary;
    IF failures > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Derived attribute trigger tests failed; inspect result sets.';
    END IF;
END$$

DELIMITER ;

CALL tuan_test_trigger2();
DROP PROCEDURE IF EXISTS tuan_test_trigger2;