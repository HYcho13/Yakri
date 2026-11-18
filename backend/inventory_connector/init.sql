SET NAMES utf8mb4;
USE inventory_demo;
CREATE TABLE inventory (
 pharmacy_id CHAR(36) NOT NULL,
 product_code VARCHAR(40) NOT NULL,
 display_name VARCHAR(500) NOT NULL,
 quantity BIGINT UNSIGNED NOT NULL,
 unit VARCHAR(20) NOT NULL,
 as_of DATETIME NOT NULL,
 PRIMARY KEY(pharmacy_id,product_code)
);
INSERT INTO inventory VALUES
('11111111-1111-4111-8111-111111111111','641602130','이지엔6애니연질캡슐(이부프로펜)_(0.2g/1캡슐)',30,'캡슐',UTC_TIMESTAMP()),
('11111111-1111-4111-8111-111111111111','672300240','타이레놀8시간이알서방정(아세트아미노펜)_(0.65g/1정)',0,'정',UTC_TIMESTAMP());
REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'inventory_reader'@'%';
GRANT SELECT ON inventory_demo.inventory TO 'inventory_reader'@'%';
