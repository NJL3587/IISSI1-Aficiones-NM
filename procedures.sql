--
-- Autor: David Ruiz
-- Fecha: Octubre de 2026
-- Descripción: Procedimiento para insertar usuarios en Aficiones dinámicas
--

USE hobbies_nm_db;

-- Insertar usuario
DELIMITER //
CREATE OR REPLACE PROCEDURE p_insert_user(
    IN p_full_name VARCHAR(64),
    IN p_gender ENUM('MASCULINO','FEMENINO','OTRO'),
    IN p_age INT,
    IN p_email VARCHAR(255)
)
BEGIN
    INSERT INTO users (full_name, gender, age, email)
    VALUES (p_full_name, p_gender, p_age, p_email);
END //
DELIMITER ;

delimiter //
CREATE OR REPLACE PROCEDURE p_add_hobby_to_user(
	IN p_user_id INT,
	IN p_hobby_name VARCHAR(128),
	IN p_level ENUM('PRINCIPIANTE', 'INTERMEDIO', 'EXPERTO'),
	IN p_weekly_hours INT
)
BEGIN
	DECLARE v_hobby_id INT;
	SET v_hobby_id = f_get_hobby_id(p_hobby_name);
	if EXISTS ( -- si ya tiene hobby
	 	SELECT *
	 	FROM users_hobbies uh
	 	WHERE uh.user_id = p_user_id
	 		AND uh.hobby_id = v_hobby_id
	) then
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'RN03: El usuario ya tiene esa afición';
	END if;
	if v_hobby_id IS null then
		INSERT INTO hobbies (hobby_name) VALUES (p_hobby_name); -- si el hobby no existe se ejecuta
		SET v_hobby_id = LAST_INSERT_ID(); -- se tiene que ejecutar despues del insert directamente
	END if;
	INSERT INTO users_hobbies (user_id, hobby_id, hobby_level, weekly_hours) VALUES (p_user_id, v_hobby_id, p_level, p_weekly_hours);
END //
delimiter ;

SELECT uh.user_id, h.hobby_name
FROM users_hobbies uh
JOIN hobbies h ON h.hobby_id = uh.hobby_id
WHERE uh.user_id = 1;

CALL p_add_hobby_to_user(1, 'Ajedrez', 'INTERMEDIO', 4);

SELECT uh.user_id, h.hobby_name
FROM users_hobbies uh
JOIN hobbies h ON h.hobby_id = uh.hobby_id
WHERE uh.user_id = 1;

-- contamos numero de hobbies
SELECT COUNT(*) AS hobbies_in_catalog
FROM hobbies h;

delimiter //
-- el siguiente procedimiento es siempre igual dice (se convierte a transaccional porque toca
-- dos tablas o algo asi) ENTRA
CREATE OR REPLACE PROCEDURE p_add_hobby_to_user_tx(
	IN p_user_id INT,
	IN p_hobby_name VARCHAR(128),
	IN p_level ENUM('PRINCIPIANTE', 'INTERMEDIO', 'EXPERTO'),
	IN p_weekly_hours INT
)
BEGIN
-- "catch"
 DECLARE exit handler FOR sqlexception
 begin
 	ROLLBACK;
 	RESIGNAL;
 END;
-- "try"
	START TRANSACTION;
		CALL p_add_hobby_to_user(p_user_id, p_hobby_name, p_level, p_weekly_hours);
	COMMIT;
END //
delimiter ;

CALL p_add_hobby_to_user_tx(3, 'Ajedrez', 'PRINCIPIANTE', 3);

SELECT uh.user_id, h.hobby_id, h.hobby_name
FROM users_hobbies uh
join hobbies h ON h.hobby_id = uh.hobby_id
WHERE uh.user_id = 3;


-- Fusionar aficiones
delimiter //
CREATE OR REPLACE PROCEDURE p_merge_hobbies(
	IN p_old_hobby_id INT,
	IN p_new_hobby_id INT
)
BEGIN
	if p_old_hobby_id = p_new_hobby_id then
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'RI02: No se puede fusionar una afición consigo misma';
	END if;
	if NOT EXISTS (SELECT * FROM hobbies h WHERE h.hobby_id = p_old_hobby_id)
		OR NOT EXISTS (SELECT * FROM hobbies h WHERE h.hobby_id = p_new_hobby_id) then
			SIGNAL SQLSTATE '45000'
				SET MESSAGE_TEXT = 'RI02: Las dos aficiones deben estar en el catálogo';
	END if;
	DELETE FROM users_hobbies 
	WHERE hobby_id = p_old_hobby_id
		AND user_id IN (
			SELECT uh.user_id
			FROM users_hobbies uh
			WHERE uh.hobby_id = p_new_hobby_id
		);
	UPDATE users_hobbies SET hobby_id = p_new_hobby_id WHERE hobby_id = p_old_hobby_id;
	DELETE FROM hobbies WHERE hobby_id = p_old_hobby_id; -- borra la aficion vieja
END //
delimiter ;

-- Para hacerla transaccional se copia igual que la de arriba, se pone _tx y se cambia
-- los parametros

delimiter //
CREATE OR REPLACE PROCEDURE p_merge_hobbies_tx(
	IN p_old_hobby_id INT,
	IN p_new_hobby_id INT
)
BEGIN
-- "catch"
 DECLARE exit handler FOR sqlexception
 begin
 	ROLLBACK;
 	RESIGNAL;
 END;
-- "try"
	START TRANSACTION;
		CALL p_merge_hobbies(p_old_hobby_id, p_new_hobby_id);
	COMMIT;
END //
delimiter ;

CALL p_populate();

SELECT h.hobby_id, h.hobby_name, f_hobby_users(h.hobby_id) AS users
FROM hobbies h
ORDER BY users DESC, h.hobby_id;

CALL p_merge_hobbies_tx(3,2);

SELECT h.hobby_id, h.hobby_name, f_hobby_users(h.hobby_id) AS users
FROM hobbies h
ORDER BY users DESC, h.hobby_id;

SELECT uh.user_id
FROM users_hobbies uh
WHERE uh.hobby_id = 2
ORDER BY uh.user_id;

CALL p_populate();