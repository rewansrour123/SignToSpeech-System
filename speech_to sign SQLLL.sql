CREATE DATABASE IF NOT EXISTS SpeechToSign;
USE SpeechToSign;

CREATE TABLE IF NOT EXISTS audioInput (
    audio_id INT AUTO_INCREMENT,
    audio_path VARCHAR(255),
    duration DECIMAL(5,2),
    languages VARCHAR(50),
    recorded_at DATETIME,
    source_type VARCHAR(50),
    CONSTRAINT audio_pk PRIMARY KEY (audio_id)
);
CREATE TABLE IF NOT EXISTS transcript (
    transcript_id INT AUTO_INCREMENT,
    audio_id INT,
    text_output TEXT,
    text_cleaned TEXT,
    added_at DATETIME,
    transcript_method VARCHAR(100),
    CONSTRAINT transcript_pk PRIMARY KEY (transcript_id),
    
    CONSTRAINT transcript_fk FOREIGN KEY (audio_id)
        REFERENCES audioInput(audio_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);



CREATE TABLE IF NOT EXISTS dictionary (
    dict_id INT AUTO_INCREMENT,
    transcript VARCHAR(255),
    sign_language VARCHAR(50),
    sign_type VARCHAR(50), 
    sign_path TEXT,
    category VARCHAR(50),
    added_at DATETIME,
    CONSTRAINT dict_pk PRIMARY KEY (dict_id)
);

CREATE TABLE IF NOT EXISTS signTranslation (
    sign_id INT AUTO_INCREMENT,
    transcript_id INT,
    sign_output TEXT,
    sign_path TEXT,
    added_at DATETIME,
    sign_language VARCHAR(50),
    dict_id INT,
    CONSTRAINT sign_pk PRIMARY KEY (sign_id),
    
    CONSTRAINT sign_dict_fk FOREIGN KEY (dict_id)
        REFERENCES dictionary(dict_id)
        ON DELETE SET NULL
        ON UPDATE CASCADE
);
-- (transcript_sign_id, transcript_id, sign_id, sign_order, display_mode)
CREATE TABLE IF NOT EXISTS transcript_sign (
    transcript_id INT,
    sign_id INT,
    sign_order INT,
    display_mode VARCHAR(50),
    
    constraint comp_pk PRIMARY KEY (transcript_id, sign_id),
    
    CONSTRAINT transcript_sign_fk1 FOREIGN KEY (transcript_id)
        REFERENCES transcript(transcript_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT transcript_sign_fk2 FOREIGN KEY (sign_id)
        REFERENCES signTranslation(sign_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);


-- =========================== UPDATE =============================================== --

update audioinput
set duration=17.25
where audio_id=1;

update transcript
set added_at=curdate() +interval 3 day
where transcript_id=2;

update dictionary
set sign_type='dynamic', category='statement'
where dict_id=4;

select * from signtranslation;

SET SQL_SAFE_UPDATES = 0;

UPDATE signTranslation
SET dict_id = 5
WHERE sign_language = 'BSL';

SET SQL_SAFE_UPDATES = 1;


SET SQL_SAFE_UPDATES = 0;

update signtranslation
set sign_path=replace(sign_path,'.mp4','.mov')
where sign_language='ArSL';

SET SQL_SAFE_UPDATES = 1;

-- ========================================================================== --
select * from signTranslation;

SELECT sign_id, sign_path
FROM signTranslation
WHERE sign_language = 'ArSL'
  AND LOWER(sign_path) LIKE '%.mov';
  



delete from dictionary
where dict_id=4;

select  sign_id,sign_path
 from signtranslation
 where sign_path like '%.mp4';
 
 select *
 from transcript_sign
 where display_mode= 'overlay';
 
 select * from signtranslation
 order by added_at ;
 
 SELECT * FROM dictionary
WHERE added_at = (
    SELECT MAX(added_at) FROM dictionary
);

 update signtranslation
 set dict_id =(
 select transcript_id
 from transcript
 where text_output='Transcript text for audio 3'
 )
 where sign_output='Sign output for transcript 2';
 
 
 
select audio_id, count(transcript_id) as transcript_count
 from transcript
 group by audio_id;
 
 select added_at
 from dictionary
 union 
 select added_at
 from signtranslation;


select s.sign_id, s.sign_path, t.text_output
from transcript t
 join transcript_sign ts
 on t.transcript_id=ts.transcript_id
 join signtranslation s
 on s.sign_id=ts.sign_id
 where s.sign_language='ArSL' and s.sign_path LIKE '%.mp4';
 
 select s.sign_id, s.sign_path, d.sign_type, d.category
 from dictionary d
 join signtranslation s
 on d.dict_id=s.dict_id;
 
 select a.audio_id, a.audio_path, t.transcript_id, t.text_output
 from audioinput a
 left join transcript t
 on a.audio_id=t.audio_id;
 
SELECT s.sign_id, s.sign_output, ts.display_mode
FROM signTranslation s
RIGHT JOIN transcript_sign ts 
ON s.sign_id = ts.sign_id;
DROP VIEW IF EXISTS v_signs_with_transcripts;

CREATE VIEW v_signs_with_transcripts AS
SELECT 
    s.sign_id, 
    s.sign_path, 
    s.sign_language,
    t.text_output,
    ts.display_mode
FROM transcript_sign ts
JOIN signTranslation s ON ts.sign_id = s.sign_id
JOIN transcript t ON ts.transcript_id = t.transcript_id;

SELECT * FROM v_signs_with_transcripts WHERE sign_language = 'ArSL';

CREATE VIEW v_signs_with_dict_info AS
SELECT 
    s.sign_id, 
    s.sign_output,
    s.sign_path,
    d.sign_type,
    d.category,
    d.sign_language
FROM signTranslation s
JOIN dictionary d ON s.dict_id = d.dict_id;

SELECT * FROM v_signs_with_dict_info WHERE sign_type = 'dynamic';

CREATE VIEW v_audio_transcript_info AS
SELECT 
    a.audio_id, 
    a.audio_path, 
    t.transcript_id, 
    t.text_output
    FROM audioInput a
LEFT JOIN transcript t
 ON a.audio_id = t.audio_id;

SELECT * FROM v_audio_transcript_info WHERE transcript_id IS NULL;
drop procedure if exists Get_Latest_Signs;

DELIMITER $$
create procedure Get_Latest_Signs()
BEGIN
select s.sign_id,s.sign_output,s.sign_path
from signtranslation s
order by s.added_at desc
limit 10;
END $$
DELIMITER ;
call Get_Latest_Signs();

DELIMITER //

CREATE PROCEDURE Count_Signs_Per_Transcript()
BEGIN
    SELECT t.transcript_id, COUNT(ts.sign_id) AS sign_count
    FROM transcript t
    LEFT JOIN transcript_sign ts ON t.transcript_id = ts.transcript_id
    GROUP BY t.transcript_id;
END //

DELIMITER ;
CALL Count_Signs_Per_Transcript();


DELIMITER $$
CREATE PROCEDURE Add_Transcript(
    IN p_audio_id INT,
    IN p_text_output TEXT,
    IN p_text_cleaned TEXT,
    IN p_method VARCHAR(100)
)
BEGIN
    INSERT INTO transcript (transcript_id, audio_id, text_output, text_cleaned, added_at, transcript_method)
    VALUES (NULL, p_audio_id, p_text_output, p_text_cleaned, NOW(), p_method);
END $$
DELIMITER ;

CALL Add_Transcript(1,'This is the original transcript text.',
    'this is the cleaned transcript','Auto');



drop procedure if exists add_SignTranslation ;
DELIMITER $$
create procedure add_SignTranslation(
in p_transcript_id int, in p_sign_output text,
in p_sign_path text, in p_sign_language varchar(50),
in p_dict_id int)
BEGIN
INSERT INTO signTranslation (transcript_id, sign_output,
 sign_path, added_at, sign_language, dict_id)
VALUES (p_transcript_id, p_sign_output,
 p_sign_path, NOW(), p_sign_language, p_dict_id);
END $$
DELIMITER ;

CALL add_SignTranslation(2, 'Sign output for transcript 2', '/path/to/sign_output_2.mp4', 'ArSL', 5);

DELIMITER $$
CREATE PROCEDURE Get_Dictionary_Info_By_Id(
    IN p_dict_id INT,
    OUT p_sign_type VARCHAR(50),
    OUT p_category VARCHAR(50)
)
BEGIN
    SELECT sign_type, category
    INTO p_sign_type, p_category
    FROM dictionary
    WHERE dict_id = p_dict_id;
END $$
DELIMITER ;
CALL Get_Dictionary_Info_By_Id(5, @type, @cat);
SELECT @type AS sign_type, @cat AS category;


-- ==============================================================================

SELECT sign_language, COUNT(*) AS sign_count
FROM signTranslation
GROUP BY sign_language;


SELECT t.transcript_id, LENGTH(t.text_output) - LENGTH(REPLACE(t.text_output, ' ', '')) + 1 AS word_count
FROM transcript t;


SELECT s.sign_id, s.sign_path, t.text_output
FROM signTranslation s
JOIN transcript_sign ts ON s.sign_id = ts.sign_id
JOIN transcript t ON ts.transcript_id = t.transcript_id
WHERE t.text_output LIKE '%hello%';

UPDATE signTranslation
SET sign_path = REPLACE(sign_path, '.mov', '.webm')
WHERE sign_language = 'ArSL';



SELECT t.transcript_id, t.text_output, s.sign_id, s.sign_path
FROM transcript t
LEFT JOIN transcript_sign ts ON t.transcript_id = ts.transcript_id
LEFT JOIN signTranslation s ON ts.sign_id = s.sign_id
UNION
SELECT t.transcript_id, t.text_output, s.sign_id, s.sign_path
FROM transcript t
RIGHT JOIN transcript_sign ts ON t.transcript_id = ts.transcript_id
RIGHT JOIN signTranslation s ON ts.sign_id = s.sign_id;




DELIMITER $$
CREATE PROCEDURE Get_Signs_Added_In_Last_Days(IN p_days INT)
BEGIN
    SELECT sign_id, sign_path, added_at
    FROM signTranslation
    WHERE added_at >= NOW() - INTERVAL p_days DAY
    ORDER BY added_at DESC;
END $$
DELIMITER ;

CALL Get_Signs_Added_In_Last_Days(7);
