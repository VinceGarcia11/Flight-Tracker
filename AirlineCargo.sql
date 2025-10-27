-- Author: Vince Garcia
-- CALTECH CTME Course-end project for SQL



use AirCargo;
-- -----------------------------------------------------
-- Schema aircargo
-- Foward engineering used to create tables from ER Diagram
-- ----------------------------------------------------
CREATE SCHEMA IF NOT EXISTS `aircargo`;
USE `aircargo` ;

-- -----------------------------------------------------
-- Table `aircargo`.`ticket_details`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `aircargo`.`ticket_details` (
  `p_date` TEXT,
  `customer_id` INT,
  `aircraft_id` TEXT,
  `class_id` TEXT,
  `no_of_tickets` INT,
  `a_code` TEXT,
  `Price_per_ticket` INT,
  `brand` TEXT,
  PRIMARY KEY (`customer_id`, `aircraft_id`));
-- -----------------------------------------------------
-- Table `aircargo`.`passengers_on_flights` from Foward Engineer command
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `aircargo`.`passengers_on_flights` (
  `customer_id`INT,
  `aircraft_id` TEXT,
  `route_id` INT,
  `depart` TEXT,
  `arrival` TEXT,
  `seat_num` TEXT,
  `class_id` TEXT,
  `travel_date` TEXT,
  `flight_num` INT,
  PRIMARY KEY (`customer_id`, `aircraft_id`, `route_id`),
  CONSTRAINT `fk_passengers_on_flights_ticket_details`
    FOREIGN KEY (`customer_id` , `aircraft_id` , `class_id`)
    REFERENCES `aircargo`.`ticket_details` (`customer_id` , `aircraft_id` , `class_id`)
    );


-- -----------------------------------------------------
-- Table `aircargo`.`customer` Foward Engineered
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `aircargo`.`customer` (
  `customer_id` INT,
  `first_name` TEXT,
  `last_name` TEXT,
  `date_of_birth` TEXT,
  `gender` TEXT,
  PRIMARY KEY (`customer_id`),
  CONSTRAINT `fk_customer_passengers_on_flights1`
    FOREIGN KEY (`customer_id`)
    REFERENCES `aircargo`.`passengers_on_flights` (`customer_id`)
    );

-- -----------------------------------------------------
-- Table `aircargo`.`routes` Foward Engineered
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `aircargo`.`routes` (
  `route_id` INT,
  `flight_num` INT,
  `origin_airport` TEXT,
  `destination_airport` TEXT,
  `aircraft_id` TEXT,
  `distance_miles` INT,
  PRIMARY KEY (`route_id`, `aircraft_id`),
  CONSTRAINT `fk_routes_passengers_on_flights1`
    FOREIGN KEY (`aircraft_id` , `flight_num` , `route_id`)
    REFERENCES `aircargo`.`passengers_on_flights` (`aircraft_id` , `route_id` , `flight_num`)
    );
-- Actions 1 - 11 begin here
-- this query will take the full names of those flying on routes 1-25 with their respective route numbers
SELECT 
    first_name,
    last_name,
    route_id
FROM customer AS c
JOIN passengers_on_flights AS p ON c.customer_id = p.customer_id
WHERE p.route_id BETWEEN 1 AND 25
ORDER BY p.route_id ASC;
-- This query will find all passengers who flew business class
SELECT 
    COUNT(customer_id) AS business_class_flyers,
    SUM(Price_per_ticket * no_of_tickets) AS total_revenue
FROM ticket_details
WHERE class_id = 'business';
-- extracts all customers from customer
SELECT
first_name, last_name
FROM customer
ORDER BY last_name ASC;
-- extracts all customers from customers and ticket details who bought tickets
SELECT 
    c.customer_id,
    c.first_name,
    c.last_name
FROM ticket_details t
LEFT JOIN customer c ON t.customer_id = c.customer_id
WHERE t.no_of_tickets > 0;
-- extract first and last name from customer ID and find the brand that the customer used. Also removing duplicates
SELECT DISTINCT
c.customer_id,
c.first_name,
c.last_name
FROM ticket_details t
LEFT JOIN customer c ON c.customer_id = t.customer_id
WHERE brand = "Emirates"
ORDER BY customer_id ASC;
-- find all customers who flew Economy Plus
SELECT DISTINCT
c.customer_id,
c.first_name,
c.last_name
FROM passengers_on_flights p
LEFT JOIN customer c ON c.customer_id = p.customer_id
WHERE class_id = "Economy Plus"
ORDER BY customer_id ASC;
-- Determine if the revenue exceeded 10,000 in ticket_details from each customer
SELECT
customer_id,
no_of_tickets,
Price_per_ticket,
IF(no_of_tickets * Price_per_ticket >10000, 'High Spending', 'Regular') AS customer_type,
(no_of_tickets * Price_per_ticket) AS total_revenue
FROM ticket_details;
-- Grant access to a new user to make database operations
CREATE USER IF NOT EXISTS 'Garcia'@'localhost' IDENTIFIED BY 'SQL2025!';
GRANT SELECT, INSERT, UPDATE, DELETE ON aircargo.* TO 'Garcia'@'localhost';
-- Find the max ticket price for each class of ticket
SELECT DISTINCT
    class_id,
    MAX(Price_per_ticket) OVER (PARTITION BY class_id) AS max_price_in_class
FROM ticket_details;
-- Create an index for the route numbers (uncommented once used)
CREATE INDEX Index_route_ID ON passengers_on_flights(route_id);
SELECT * FROM passengers_on_flights where route_id = 4;
-- view the execution plan of this new index
EXPLAIN SELECT * FROM passengers_on_flights where route_id = 4;
-- possible keys column said "Index_route_ID". 
-- find the total revenue, from each customer, sort by aircraft ID and customer ID, use ROLLUP to show total revenue
SELECT
customer_id,
-- this was hard to read so I added an IFNULL()
IFNULL(aircraft_id, 'Total:') AS aircraft,
aircraft_id, 
SUM(Price_per_ticket * no_of_tickets) as revenue
FROM ticket_details
GROUP BY customer_id, aircraft_id WITH ROLLUP;
-- Create a view exclusively for business class customers and show the brand they fly
 CREATE VIEW business_class_fliers AS
SELECT 
c.customer_id,
c.last_name,
c.first_name,
class_id, 
brand
FROM ticket_details t
LEFT JOIN customer c ON c.customer_id = t.customer_id
WHERE class_id = 'business'
ORDER BY last_name ASC;
-- I need to see the view I created
SHOW TABLES LIKE 'business_class_fliers';

-- Create a stored proecdure that extracts all the details from the routes table where the traveled distance > 2000 miles
DELIMITER //

CREATE PROCEDURE CrossCountry ()
BEGIN
    SELECT *
    FROM routes
    WHERE distance_miles > 2000;
END //

DELIMITER ;

Call CrossCountry;
-- Find the total revenue produced by each customer using a GROUP BY clause
SELECT DISTINCT
c.customer_id,
c.last_name,
c.first_name,
no_of_tickets,
sum(t.no_of_tickets * t.Price_per_ticket) AS Total_Cost
FROM ticket_details t
LEFT JOIN customer c on c.customer_id = t.customer_id
GROUP BY c.customer_id, c.last_name, c.first_name, no_of_tickets
ORDER BY c.customer_id ASC;
-- Get the average number of passengers per flight
SELECT
		r.route_id,
		COUNT(customer_id)/COUNT(DISTINCT r.route_id) AS AVG_Per_Route
FROM routes r 
LEFT JOIN ticket_details t ON t.aircraft_id = r.aircraft_id
GROUP BY route_id
