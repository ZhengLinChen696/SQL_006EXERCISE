-- creating a stored procedure
DELIMITER $$
CREATE PROCEDURE get_clients()
BEGIN
	SELECT * 
	FROM sql_invoicing.clients;
END$$

DELIMITER ;


CALL sql_invoicing.get_clients()
;


-- create PROCEDURE get_invoices_with_balance() solution1 
DELIMITER $$
CREATE PROCEDURE get_invoices_with_balance()
BEGIN 
	SELECT
		invoice_id,
		number,
		client_id,
		invoice_total,
		payment_total,
		invoice_total - payment_total AS balance,
		invoice_date,
		due_date,
		payment_date
	FROM sql_invoicing.invoices
	WHERE (invoice_total - payment_total) > 0;
END$$

DELIMITER ;


-- create PROCEDURE get_invoices_with_balance() solution2
-- solution2 use the views of 'invoices_with_balance'
DELIMITER $$
CREATE PROCEDURE get_invoices_with_balance()
BEGIN 
	SELECT
		invoice_id,
		number,
		client_id,
		invoice_total,
		payment_total,
		invoice_total - payment_total AS balance,
		invoice_date,
		due_date,
		payment_date
	FROM invoices_with_balance
	WHERE balance > 0;
END$$

DELIMITER ;


CALL sql_invoicing.get_invoices_with_balance();


-- create PROCEDURE using MySQLWorkbench
CALL sql_invoicing.get_payments();


-- DROPPING PROCEDURES
DROP PROCEDURE get_clients;

DROP PROCEDURE IF EXISTS get_clients;

DELIMITER $$
CREATE PROCEDURE get_clients()
BEGIN
	SELECT * 
	FROM sql_invoicing.clients;
END$$

DELIMITER ;


-- PARAMETERS
DROP PROCEDURE IF EXISTS get_clients_by_state;

DELIMITER $$
CREATE PROCEDURE get_clients_by_state
(
state CHAR(2)
)
BEGIN
	SELECT * 
	FROM sql_invoicing.clients c
    WHERE c.state =  state;
END$$

DELIMITER ;

-- HERE WE MUST INPUT AN PARAMETER
-- OTHERWISE IT DOES NOT WORK
CALL sql_invoicing.get_clients_by_state('CA');


-- BELOW IS THE EXERCISE
DELIMITER $$
CREATE PROCEDURE get_invoices_by_client
(
client_id INT
)
BEGIN
	SELECT * 
	FROM sql_invoicing.invoices i
    WHERE i.client_id =  client_id;
END$$

DELIMITER ;

CALL sql_invoicing.get_invoices_by_client(5);
CALL sql_invoicing.get_invoices_by_client();


-- PARAMETERS WITH DEFAULT VALUES

DROP PROCEDURE IF EXISTS get_clients_by_state;

DELIMITER $$
CREATE PROCEDURE get_clients_by_state
(
state CHAR(2)
)
BEGIN
	IF state IS NULL THEN
		SET state = 'CA';
	END IF;
    
	SELECT * 
	FROM sql_invoicing.clients c
    WHERE c.state =  state;
END$$

DELIMITER ;

CALL sql_invoicing.get_clients_by_state(NULL);


DELIMITER $$
CREATE PROCEDURE get_clients_by_state
(
state CHAR(2)
)
BEGIN
	IF state IS NULL THEN
		SELECT * FROM sql_invoicing.clients;
    ELSE
		SELECT * FROM sql_invoicing.clients c
		WHERE c.state =  state;
    END IF;
END$$

DELIMITER ;


CALL sql_invoicing.get_clients_by_state(NULL);
CALL sql_invoicing.get_clients_by_state('CA');


DELIMITER $$
CREATE PROCEDURE get_clients_by_state
(
state CHAR(2)
)
BEGIN	
	SELECT * FROM sql_invoicing.clients c
	WHERE c.state =  IFNULL(state, c.state);
END$$

DELIMITER ;


-- below is the exercise
DROP PROCEDURE IF EXISTS get_payments;

DELIMITER $$
CREATE PROCEDURE get_payments
(
client_id INT,
payment_method TINYINT
)
BEGIN
	SELECT * FROM sql_invoicing.payments p
	WHERE p.client_id = IFNULL(client_id, p.client_id)
    AND p.payment_method = IFNULL(payment_method, p.payment_method);
END$$

DELIMITER ;

CALL sql_invoicing.get_payments(NULL, NULL);
CALL sql_invoicing.get_payments(1, NULL);
CALL sql_invoicing.get_payments(5, NULL);
CALL sql_invoicing.get_payments(5, 2);
CALL sql_invoicing.get_payments(5, 3);
CALL sql_invoicing.get_payments(NULL, 2);


-- parameter validation
DELIMITER $$
CREATE PROCEDURE make_payments
(
invoice_id INT,
payment_amount DECIMAL(9,2),
payment_date DATE
)
BEGIN
	UPDATE sql_invoicing.invoices i
    SET i.payment_total = payment_amount,
		i.payment_date = payment_date
	WHERE i.invoice_id = invoice_id;
END$$

DELIMITER ;

CALL sql_invoicing.make_payments(3, 100, '2019-01-01');
CALL sql_invoicing.make_payments(3, -100, '2019-01-01');


DROP PROCEDURE IF EXISTS make_payments;

DELIMITER $$
CREATE PROCEDURE make_payments
(
invoice_id INT,
payment_amount DECIMAL(9,2),
payment_date DATE
)
BEGIN
	IF payment_amount < 0 THEN
		SIGNAL SQLSTATE '22003' 
        SET MESSAGE_TEXT = 'INVAILD PAYMENT AMOUNT';
    END IF;
	UPDATE sql_invoicing.invoices i
    SET i.payment_total = payment_amount,
		i.payment_date = payment_date
	WHERE i.invoice_id = invoice_id;
END$$

DELIMITER ;

CALL sql_invoicing.make_payments(3, -100, '2019-01-01');

-- output parameters
DROP PROCEDURE IF EXISTS get_unpaid_invoices_for_client;

DELIMITER $$
CREATE PROCEDURE get_unpaid_invoices_for_client
(
	client_id INT
)
BEGIN
	SELECT COUNT(*), SUM(invoice_total)
    FROM sql_invoicing.invoices i
	WHERE i.client_id = client_id
		AND payment_total = 0;
END$$

DELIMITER ;



DELIMITER $$
CREATE PROCEDURE get_unpaid_invoices_for_client
(
	client_id INT,
	OUT invoices_count INT,
    OUT invoices_total DECIMAL(9,2)
)
BEGIN
	SELECT COUNT(*), SUM(invoice_total)
    INTO invoices_count, invoices_total
    FROM sql_invoicing.invoices i
	WHERE i.client_id = client_id
		AND payment_total = 0;
END$$

DELIMITER ;

-- CALL sql_invoicing.get_unpaid_invoices_for_client(3);

-- VARIABLES
-- user or session variables
set @invoices_count = 0;


DROP PROCEDURE IF EXISTS get_risk_factor;

DELIMITER $$
CREATE PROCEDURE get_risk_factor ()
BEGIN
	DECLARE risk_factor DECIMAL(9,2) DEFAULT 0;
    DECLARE invoices_total DECIMAL(9,2);
    DECLARE invoices_count INT;
    
    SELECT COUNT(*), SUM(invoice_total)
    INTO invoices_count, invoices_total
    FROM sql_invoicing.invoices;
    
    SET risk_factor = invoices_total / invoices_count * 5;
    
    SELECT risk_factor;
END$$

DELIMITER ;


-- functions
-- functions only return a single value
DROP FUNCTION IF EXISTS get_risk_factor_for_client;

DELIMITER $$
CREATE FUNCTION get_risk_factor_for_client
(
client_id INT
) 
RETURNS INTEGER
READS SQL DATA
BEGIN 
	DECLARE risk_factor DECIMAL(9,2) DEFAULT 0;
    DECLARE invoices_total DECIMAL(9,2);
    DECLARE invoices_count INT;
    
    SELECT COUNT(*), SUM(invoice_total)
    INTO invoices_count, invoices_total
    FROM sql_invoicing.invoices i
    WHERE i.client_id = client_id;
    
    SET risk_factor = invoices_total / invoices_count * 5;
    
	RETURN IFNULL(risk_factor, 0);
END$$

DELIMITER ;


SELECT 
	client_id, 
    name, 
    get_risk_factor_for_client(client_id) AS risk_factor
FROM sql_invoicing.clients
;





