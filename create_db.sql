--
-- Autor: David Ruiz
-- Fecha: Octubre de 2026
-- Descripción: Script para crear la BD de Aficiones Dinámicas
--

DROP DATABASE IF EXISTS hobbies_nm_db;
CREATE DATABASE hobbies_nm_db;
USE hobbies_nm_db;

-- =============================================================
-- Se eliminan las tablas previas
-- =============================================================
SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS users_hobbies;
DROP TABLE IF EXISTS hobbies;
DROP TABLE IF EXISTS users;
SET FOREIGN_KEY_CHECKS = 1;

-- =============================================================
-- Tabla: users
-- =============================================================
CREATE TABLE users (
    user_id INT AUTO_INCREMENT,
    full_name VARCHAR(64) NOT NULL,
    gender ENUM('MASCULINO','FEMENINO','OTRO') NULL,
    age TINYINT NOT NULL,
    email VARCHAR(255) NOT NULL,
    PRIMARY KEY (user_id),
    CONSTRAINT ck_users_rn01_adult_age CHECK (age >= 18),
    CONSTRAINT uq_users_rn02_email UNIQUE (email)
);

-- =============================================================
-- Tabla: hobbies
-- =============================================================
CREATE TABLE hobbies (
    hobby_id INT AUTO_INCREMENT,
    hobby_name VARCHAR(128) NOT NULL,
    PRIMARY KEY (hobby_id)
);

-- =============================================================
-- Tabla: users_hobbies
-- =============================================================
CREATE TABLE users_hobbies (
    user_hobby_id INT AUTO_INCREMENT,
    user_id INT NOT NULL,
    hobby_id INT NOT NULL,
    hobby_level ENUM('PRINCIPIANTE', 'INTERMEDIO', 'EXPERTO') NOT null,
    weekly_hours INT NOT NULL,
    PRIMARY KEY (user_hobby_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id),
    FOREIGN KEY (hobby_id) REFERENCES hobbies(hobby_id),
    CONSTRAINT uq_users_hobbies_rn03 UNIQUE (user_id, hobby_id),
    CONSTRAINT ck_users_hobbies_ra01_weekly_hours CHECK (weekly_hours BETWEEN 1 AND 20),
    CONSTRAINT ck_users_hobbies_ra02_experto CHECK (hobby_level <> 'EXPERTO' OR weekly_hours >= 5)
);

--  TRIGGERS --

delimiter //

CREATE OR REPLACE TRIGGER t_biu_users_hobbies_ra03
BEFORE INSERT OR UPDATE ON users_hobbies
FOR EACH ROW 
BEGIN
	DECLARE v_other_hours INT;
	SELECT COALESCE(SUM(uh.weekly_hours),0) INTO v_other_hours
	FROM users_hobbies uh
	WHERE uh.user_id = NEW.user_id AND uh.user_hobby_id <> IFNULL(NEW.user_hobby_id, 0);
	if v_other_hours + NEW.weekly_hours > 30 then
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'RA03: Un usuario no puede dedicar más de 30 horas semanales';
	END if;
END //

CREATE OR REPLACE TRIGGER t_biu_users_hobbies_ra04
BEFORE INSERT OR UPDATE ON users_hobbies
FOR EACH ROW 
BEGIN
	DECLARE v_other_experts INT;
	if NEW.hobby_level = 'EXPERTO' then
		SELECT COUNT(*) INTO v_other_experts
		FROM users_hobbies uh
		WHERE uh.user_id = NEW.user_id AND uh.hobby_level = 'EXPERTO'
			AND uh.user_hobby_id <> IFNULL(NEW.user_hobby_id, 0);
		if v_other_experts >= 2 then
			SIGNAL SQLSTATE '45000'
				SET MESSAGE_TEXT = 'RA04: Un usuario no puede ser EXPERTO en más de dos aficiones';
		END if;
	END if;
END //

delimiter ;