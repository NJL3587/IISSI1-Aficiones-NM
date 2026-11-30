USE hobbies_nm_db;

delimiter //
CREATE OR REPLACE FUNCTION f_get_hobby_id(p_hobby_name VARCHAR(128))
RETURNS INT
READS SQL DATA
BEGIN
	DECLARE v_hobby_id INT;
	SELECT MIN(h.hobby_id) INTO v_hobby_id
	FROM hobbies h
	WHERE h.hobby_name = p_hobby_name;
	RETURN v_hobby_id;
END //
delimiter ;

-- pruebo la funcion con la siguiente instruccion
SELECT f_get_hobby_id('Cine') AS cine, f_get_hobby_id('Ajedrez') AS ajedrez;
-- una vez supera la prueba de que mas o menos funciona, comentar las instrucciones

delimiter //
CREATE OR REPLACE FUNCTION f_hobby_users(p_hobby_id INT)
RETURNS INT
READS SQL DATA
BEGIN
	DECLARE v_users INT;
	SELECT COUNT(*) INTO v_users
	FROM users_hobbies uh
	WHERE uh.hobby_id = p_hobby_id;
	RETURN v_users;	
END //
delimiter ;

SELECT h.hobby_id, h.hobby_name, f_hobby_users(h.hobby_id) AS users
FROM hobbies h
ORDER BY users DESC, h.hobby_id;