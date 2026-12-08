-- Demo CancellationReason cannot be empty
UPDATE DELIVERY_ORDER SET OrderStatus = 'cancelled', CancellationReason = '   ' WHERE OrderID = 92001;
-- Demo trg_order_no_initial_completion
INSERT INTO DELIVERY_ORDER (OrderID, CustomerID, PickupAddressDetail, PickupDistrict, PickupProvinceCity, DeliveryAddressDetail, DeliveryDistrict, DeliveryProvinceCity, CreatedDate, ServiceType, PickupContactName, PickupContactPhone, DeliveryContactName, DeliveryContactPhone, Distance, CODAmount, OrderStatus, Note, CompleteDate, CancellationReason) VALUES
(92011,91001,'123 Nguyen Van Cu','District 5','Ho Chi Minh City','268 Ly Thuong Kiet','District 10','Ho Chi Minh City','2026-11-01 08:00:00','Standard','Sender 1','0901234501','Receiver 1','0911234501',5.50,100000,'completed','Demo order 1',"2026-12-08 13:00:00",NULL);

-- Demo trg_order_preserve_completed
-- 1. Completed order cannot change to another status.
UPDATE DELIVERY_ORDER SET OrderStatus = 'accepted', CompleteDate = NULL WHERE OrderID = 92004;
-- 2. Order completion requires a successfully completed assignment.
UPDATE DELIVERY_ORDER SET OrderStatus = 'completed', CompleteDate = '2026-11-01 11:00:00' WHERE OrderID = 92002;
-- 3: Cannot complete an order without an assignment
UPDATE DELIVERY_ORDER SET OrderStatus = 'completed', CompleteDate = '2026-11-01 12:00:00' WHERE OrderID = 92001;

-- Demo trg_feedback_after_insert
START TRANSACTION;
-- One feedback inserted
    INSERT INTO DELIVERY_ORDER (OrderID, CustomerID, PickupAddressDetail, PickupDistrict, PickupProvinceCity, DeliveryAddressDetail, DeliveryDistrict, DeliveryProvinceCity, CreatedDate, ServiceType, PickupContactName, PickupContactPhone, DeliveryContactName, DeliveryContactPhone, Distance, CODAmount, OrderStatus, Note, CompleteDate, CancellationReason)
    VALUES (99001, 91001, '10 Le Loi', 'District 1', 'Ho Chi Minh City', '20 Nguyen Hue', 'District 1', 'Ho Chi Minh City', '2026-11-05 08:00:00', 'Standard', 'Test Sender 1', '0909999001', 'Test Receiver 1', '0919999001', 3.00, 0, 'accepted', 'Trigger test order 1', NULL, NULL);

    INSERT INTO DELIVERY_ASSIGNMENT (OrderID, AssignmentNo, ShipperID, AssignedDate, AcceptedDate, CompleteDate, AssignmentStatus, RejectionReason)
    VALUES (99001, 1, 91208, '2026-11-05 08:05:00', '2026-11-05 08:10:00', '2026-11-05 09:00:00', 'completed', NULL);

    UPDATE DELIVERY_ORDER SET OrderStatus = 'completed', CompleteDate = '2026-11-05 09:00:00' WHERE OrderID = 99001;

    INSERT INTO FEEDBACK (FeedbackID, OrderID, CustomerID, ShipperID, Rating, Comment, CreatedDate, FeedbackType)
    VALUES (95001, 99001, 91001, 91208, 4, 'Test customer review 4 stars', NOW(), 'customer');

    SELECT * FROM SHIPPER WHERE UserID = 91208;
ROLLBACK;
-- Multiple feedback inserted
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

    SELECT * FROM SHIPPER WHERE UserID = 91208;
ROLLBACK;

-- Demo trg_feedback_after_update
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

    SELECT * FROM SHIPPER WHERE UserID = 91208;
ROLLBACK;

-- Demo trg_feedback_after_delete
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

-- Demo trg_order_require_active_customer
START TRANSACTION;
INSERT INTO `USER` (UserID, Email, PhoneNumber, PasswordHash, AccountStatus, CreatedDate, DateOfBirth, Gender, FirstName, LastName) VALUES
(91011, 'tranphat@mail.com', '0772771405', SHA2('Password@123', 256), 'closed', '2025-08-30', '2006-06-18', 'male', 'Phát', 'Trần Tiến');
INSERT INTO CUSTOMER (UserID) VALUES (91011);
INSERT INTO DELIVERY_ORDER (OrderID, CustomerID, PickupAddressDetail, PickupDistrict, PickupProvinceCity, DeliveryAddressDetail, DeliveryDistrict, DeliveryProvinceCity, CreatedDate, ServiceType, PickupContactName, PickupContactPhone, DeliveryContactName, DeliveryContactPhone, Distance, CODAmount, OrderStatus, Note, CompleteDate, CancellationReason) VALUES
(92001,91011,'123 Nguyen Van Cu','District 5','Ho Chi Minh City','268 Ly Thuong Kiet','District 10','Ho Chi Minh City','2026-11-01 08:00:00','Standard','Sender 1','0901234501','Receiver 1','0911234501',5.50,100000,'placed','Demo order 1',NULL,NULL);
ROLLBACK;

-- Demo trg_assignment_require_active_shipper_bi
ROLLBACK;
START TRANSACTION;
INSERT INTO `USER` (UserID, Email, PhoneNumber, PasswordHash, AccountStatus, CreatedDate, DateOfBirth, Gender, FirstName, LastName) VALUES
(91211, 'tranphat1@mail.com', '0772771405', SHA2('Password@123', 256), 'active', '2025-08-30', '2006-06-18', 'male', 'Phát', 'Trần Tiến');
INSERT INTO SHIPPER (UserID, NationalIdentificationNumber, AvailabilityStatus, JoinDate, ManagedByAdminID) VALUES
(91211, '079206001896', 'offline', '2025-01-15', 91101);
INSERT INTO DELIVERY_ASSIGNMENT (OrderID, AssignmentNo, ShipperID, AssignedDate, AcceptedDate, CompleteDate, AssignmentStatus, RejectionReason) VALUES
(92001, 1, 91211, '2026-11-01 08:45:00', '2026-11-01 09:00:00', NULL, 'accepted', NULL);
ROLLBACK;

SELECT * FROM `user`;