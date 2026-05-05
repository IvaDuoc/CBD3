
ALTER SESSION SET nls_date_format = 'DD/MM/YYYY'; -- importante para la poblacion de tablas
-- caso 1
﻿/* Creación de usuario si estás trabajando con BD Oracle XE */
ALTER SESSION SET "_Oracle_Script"=TRUE;

--creacion de usuarios
CREATE USER PRY2205_USER1 
IDENTIFIED BY "password1"
DEFAULT TABLESPACE USERS
TEMPORARY TABLESPACE TEMP
QUOTA UNLIMITED ON USERS;

CREATE USER PRY2205_USER2 
IDENTIFIED BY "password2"
DEFAULT TABLESPACE USERS
TEMPORARY TABLESPACE TEMP
QUOTA UNLIMITED ON USERS;

--permisos basicos de conexion
GRANT CREATE SESSION TO PRY2205_USER1;
GRANT CREATE SESSION TO PRY2205_USER2;

--creacion de roles
CREATE ROLE PRY2205_ROL_D;
CREATE ROLE PRY2205_ROL_P;

--permisos del rol
GRANT CREATE TABLE TO PRY2205_ROL_D;
GRANT CREATE VIEW TO PRY2205_ROL_D;
GRANT CREATE SYNONYM TO PRY2205_ROL_D;
GRANT CREATE PUBLIC SYNONYM TO PRY2205_ROL_D;

--asigno rol
GRANT PRY2205_ROL_D TO PRY2205_USER1;

--permisos del rol
GRANT CREATE VIEW TO PRY2205_ROL_P;
GRANT CREATE PROFILE TO PRY2205_ROL_P;
GRANT CREATE USER TO PRY2205_ROL_P;

--asigno rol
GRANT PRY2205_ROL_P TO PRY2205_USER2;

-- hasta el siguiente comentario se debe usar el PRY2205_USER1
--mas permisos para el un rol dado por el otro
GRANT SELECT ON PACIENTE TO PRY2205_USER2;
GRANT SELECT ON MEDICO TO PRY2205_USER2;
GRANT SELECT ON ESPECIALIDAD_MEDICA TO PRY2205_USER2;
GRANT SELECT ON BONO_CONSULTA TO PRY2205_USER2;
GRANT SELECT ON PAGOS TO PRY2205_USER2;
GRANT SELECT ON SALUD TO PRY2205_USER2;
GRANT SELECT ON SISTEMA_SALUD TO PRY2205_USER2;
-- Fin

--sinonimos privados
CREATE SYNONYM MED FOR PRY2205_USER1.MEDICO;
CREATE SYNONYM CAR FOR PRY2205_USER1.CARGO;

--sinonimos publicos
CREATE PUBLIC SYNONYM PAC FOR PRY2205_USER1.PACIENTE;
CREATE PUBLIC SYNONYM BONO FOR PRY2205_USER1.BONO_CONSULTA;
CREATE PUBLIC SYNONYM SAL FOR PRY2205_USER1.SALUD;
CREATE PUBLIC SYNONYM SIS FOR PRY2205_USER1.SISTEMA_SALUD;

-- por como lo hice no tengo mucha idea en que partes hay que usar un usuario o el otro porque a medida de que avanzaba en el caso 2 me daba cuenta de los problemas y al intentar arreglarlos lo probaba con los diferentes usuario y no me acuerdo con cual los arregle

-- caso 2


CREATE OR REPLACE VIEW VW_RECALCULO_COSTOS AS
SELECT
    TO_CHAR(p.pac_run, 'FM999G999G999', 'NLS_NUMERIC_CHARACTERS = '',.'' ') || '-' || p.dv_run AS RUT_PACIENTE,
    UPPER(p.apaterno || ' ' || p.amaterno || ' ' || p.pnombre) AS NOMBRE_PACIENTE,
    INITCAP(s.descripcion) AS SISTEMA_SALUD,
    TO_CHAR(NVL(b.costo, 0), 'FML999G999G999', 'NLS_NUMERIC_CHARACTERS = '',.'' ') AS COSTO_ORIGINAL,
    b.hr_consulta AS HORARIO_ATENCION,
    TO_CHAR(b.fecha_bono, 'MM-YYYY') AS FECHA_CONSULTA,
    
    -- Reajuste
    TO_CHAR(
        ROUND(
            CASE
                WHEN NVL(b.costo,0) BETWEEN 15000 AND 25000 THEN NVL(b.costo,0) * 1.15
                WHEN NVL(b.costo,0) > 25000 THEN NVL(b.costo,0) * 1.20
                ELSE NVL(b.costo,0)
            END
        ,0), 
    'FML999G999G999',
    'NLS_NUMERIC_CHARACTERS = '',.'' ')AS COSTO_RECALCULADO
    

FROM BONO b
JOIN PAC p 
    ON b.pac_run = p.pac_run
JOIN SAL s 
    ON p.sal_id = s.sal_id
JOIN SIS ss 
    ON s.tipo_sal_id = ss.tipo_sal_id

WHERE
    EXTRACT(YEAR FROM b.fecha_bono) = EXTRACT(YEAR FROM SYSDATE) - 1

    -- Hora mayor a 17:15 (conversión)
    AND TO_DATE(b.hr_consulta, 'HH24:MI') > TO_DATE('17:15', 'HH24:MI')

    AND s.tipo_sal_id IN (
        SELECT tipo_sal_id
        FROM SIS
        WHERE UPPER(descripcion) IN ('ISAPRE', 'FONASA')
    )

ORDER BY 
    b.fecha_bono ASC,
    p.pac_run ASC;
    
-- caso 3.1

CREATE OR REPLACE VIEW VW_AUM_MEDICO_X_CARGO AS
SELECT
    TO_CHAR(
        m.rut_med,
        'FM00G000G000',
        'NLS_NUMERIC_CHARACTERS = '',.'' '
    ) || '-' || m.dv_run AS RUT_MEDICO,
    INITCAP(c.nombre) AS CARGO,
    TO_CHAR(NVL(m.sueldo_base,0), 'FM999G999G999', 'NLS_NUMERIC_CHARACTERS = '',.'' ') AS SUELDO_ACTUAL,
    
    -- Sueldo aumentado 15%
    TO_CHAR(
        ROUND(
            NVL(m.sueldo_base,0) * 1.15,0
        ), 'FM999G999G999', 'NLS_NUMERIC_CHARACTERS = '',.'' '
    )AS SUELDO_AUMENTADO

FROM MED m
JOIN CAR c ON m.car_id = c.car_id
    
WHERE
    UPPER(c.nombre) LIKE '%ATENCIÓN%'

ORDER BY
    ROUND(NVL(m.sueldo_base,0) * 1.15,0) DESC;

-- caso 3.2

DROP INDEX IDX_MEDICO_CAR_ID;
DROP INDEX IDX_CARGO_NOMBRE_UPPER;

CREATE INDEX IDX_MEDICO_CAR_ID
ON MED (car_id);
CREATE INDEX IDX_CARGO_NOMBRE_UPPER
ON CARGO (UPPER(nombre));