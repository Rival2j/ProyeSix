/* =========================================================
   PROYECTO INTEGRADOR U6 - RefugioMascotas
   Stored procedures + datos de prueba (Supabase / PostgreSQL)
   Ejecutar después de schema_supabase.sql
   ========================================================= */

/* ---------- STORED PROCEDURES ---------- */

-- SP 1: alta de animal
CREATE OR REPLACE PROCEDURE sp_insertar_animal(
    p_nombre           VARCHAR(40),
    p_idespecie        SMALLINT,
    p_idraza           INTEGER       DEFAULT NULL,
    p_idjaula          INTEGER       DEFAULT NULL,
    p_sexo             CHAR(1)       DEFAULT 'M',
    p_fechanacimiento  DATE          DEFAULT NULL,
    p_pesokg           NUMERIC(5,2)  DEFAULT NULL,
    p_tamano           VARCHAR(10)   DEFAULT NULL,
    p_color            VARCHAR(40)   DEFAULT NULL,
    p_estado           VARCHAR(18)   DEFAULT 'DISPONIBLE',
    p_observaciones    VARCHAR(500)  DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO animales (
        nombre, idespecie, idraza, idjaula, sexo, fechanacimiento,
        pesokg, tamano, color, estado, observaciones
    )
    VALUES (
        p_nombre, p_idespecie, p_idraza, p_idjaula, p_sexo, p_fechanacimiento,
        p_pesokg, p_tamano, p_color, p_estado, p_observaciones
    );
END;
$$;

-- SP 2: registrar solicitud de adopcion (atomico: inserta y reserva al animal)
CREATE OR REPLACE PROCEDURE sp_registrar_adopcion(
    p_idanimal      INTEGER,
    p_idadoptante   INTEGER,
    p_observaciones VARCHAR(500) DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM animales WHERE idanimal = p_idanimal AND estado = 'DISPONIBLE'
    ) THEN
        RAISE EXCEPTION 'El animal no esta disponible para adopcion.'
            USING ERRCODE = 'P0001';
    END IF;

    INSERT INTO adopciones (idanimal, idadoptante, observaciones)
    VALUES (p_idanimal, p_idadoptante, p_observaciones);

    UPDATE animales
    SET estado = 'RESERVADO'
    WHERE idanimal = p_idanimal;
END;
$$;

-- SP 3: resolver adopcion (actualiza la adopcion y el estado del animal)
CREATE OR REPLACE PROCEDURE sp_resolver_adopcion(
    p_idadopcion                INTEGER,
    p_resultado_estado_adopcion VARCHAR(15)   -- APROBADA, RECHAZADA, CANCELADA, ENTREGADA
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_idanimal     INTEGER;
    v_nuevo_estado VARCHAR(18) := 'DISPONIBLE';
BEGIN
    IF p_resultado_estado_adopcion NOT IN ('APROBADA', 'RECHAZADA', 'CANCELADA', 'ENTREGADA') THEN
        RAISE EXCEPTION 'Resultado de adopcion no valido.'
            USING ERRCODE = 'P0002';
    END IF;

    SELECT idanimal INTO v_idanimal
    FROM adopciones
    WHERE idadopcion = p_idadopcion
      AND estadoadopcion IN ('SOLICITADA', 'APROBADA');

    IF v_idanimal IS NULL THEN
        RAISE EXCEPTION 'La adopcion no existe o ya fue resuelta.'
            USING ERRCODE = 'P0003';
    END IF;

    UPDATE adopciones
    SET estadoadopcion = p_resultado_estado_adopcion,
        fecharesolucion = CURRENT_DATE
    WHERE idadopcion = p_idadopcion;

    IF p_resultado_estado_adopcion = 'ENTREGADA' THEN
        v_nuevo_estado := 'ADOPTADO';
    ELSIF p_resultado_estado_adopcion = 'APROBADA' THEN
        v_nuevo_estado := 'RESERVADO';
    END IF;

    UPDATE animales
    SET estado = v_nuevo_estado
    WHERE idanimal = v_idanimal;
END;
$$;

-- SP 4: alta de adoptantes
CREATE OR REPLACE PROCEDURE sp_insertar_adoptante(
    p_nombre          VARCHAR(60),
    p_apellidopaterno VARCHAR(40),
    p_apellidomaterno VARCHAR(40)  DEFAULT NULL,
    p_telefono        VARCHAR(15)  DEFAULT '',
    p_correo          VARCHAR(100) DEFAULT NULL,
    p_calle           VARCHAR(80)  DEFAULT '',
    p_numero          VARCHAR(12)  DEFAULT '',
    p_colonia         VARCHAR(60)  DEFAULT '',
    p_codigopostal    CHAR(5)      DEFAULT '00000',
    p_ciudad          VARCHAR(60)  DEFAULT '',
    p_estado          VARCHAR(60)  DEFAULT ''
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO adoptantes (
        nombre, apellidopaterno, apellidomaterno, telefono, correo,
        calle, numero, colonia, codigopostal, ciudad, estado
    )
    VALUES (
        p_nombre, p_apellidopaterno, p_apellidomaterno, p_telefono, p_correo,
        p_calle, p_numero, p_colonia, p_codigopostal, p_ciudad, p_estado
    );
END;
$$;

/* ---------- DATOS DE PRUEBA (BD vacia, identities desde 1) ---------- */

INSERT INTO especies (nombreespecie) VALUES ('PERRO'), ('GATO');   -- 1=PERRO, 2=GATO

INSERT INTO razas (idespecie, nombreraza, descripcion) VALUES
(1, 'Labrador', 'Raza grande y sociable'),
(1, 'Pastor Aleman', 'Raza grande, activa'),
(1, 'Criollo', 'Mestizo'),
(2, 'Siames', 'Pelo corto'),
(2, 'Persa', 'Pelo largo'),
(2, 'Criollo', 'Mestizo');

INSERT INTO jaulas (codigojaula, idespecie, capacidad, ubicacion, caracteristicas, estadojaula) VALUES
('JP-01', 1, 4, 'Pasillo A', 'Techada con patio', 'OCUPADA'),
('JP-02', 1, 4, 'Pasillo A', 'Techada', 'OCUPADA'),
('JG-01', 2, 6, 'Pasillo B', 'Con rascadores', 'OCUPADA'),
('JG-02', 2, 6, 'Pasillo B', 'Con rascadores', 'DISPONIBLE');

INSERT INTO animales (nombre, idespecie, idraza, idjaula, sexo, fechanacimiento, fechaingreso, pesokg, tamano, color, estado) VALUES
('Max',    1, 1,    1,    'M', '2022-03-10', '2026-09-01', 28.50, 'GRANDE',  'Dorado',       'DISPONIBLE'),
('Luna',   1, 3,    1,    'H', '2023-06-15', '2026-09-10', 12.30, 'MEDIANO', 'Negro',        'DISPONIBLE'),
('Rocky',  1, 2,    2,    'M', '2021-01-20', '2026-08-15', 32.00, 'GRANDE',  'Cafe y negro', 'EN TRATAMIENTO'),
('Canela', 1, 3,    2,    'H', '2024-02-05', '2026-10-05',  8.40, 'PEQUENO', 'Canela',       'DISPONIBLE'),
('Toby',   1, NULL, 2,    'M', '2025-05-01', '2026-11-02',  5.10, 'PEQUENO', 'Blanco',       'CUARENTENA'),
('Michi',  2, 6,    3,    'H', '2024-04-12', '2026-09-20',  4.20, 'PEQUENO', 'Gris',         'DISPONIBLE'),
('Simba',  2, 4,    3,    'M', '2023-08-30', '2026-10-12',  4.80, 'MEDIANO', 'Crema',        'RESERVADO'),
('Nala',   2, 5,    3,    'H', '2022-11-11', '2026-07-25',  3.90, 'PEQUENO', 'Blanco',       'DISPONIBLE'),
('Sombra', 2, 6,    3,    'M', '2025-01-18', '2026-11-10',  3.10, 'PEQUENO', 'Negro',        'DISPONIBLE'),
('Bruno',  1, 1,    NULL, 'M', '2020-09-09', '2026-06-30', 30.20, 'GRANDE',  'Chocolate',    'ADOPTADO');

INSERT INTO adoptantes (nombre, apellidopaterno, apellidomaterno, telefono, correo, calle, numero, colonia, codigopostal, ciudad, estado) VALUES
('Carlos', 'Ramirez', 'Soto',   '3331234567', 'carlos.ramirez@mail.com', 'Av. Vallarta',  '1234', 'Americana', '44160', 'Guadalajara', 'Jalisco'),
('Maria',  'Lopez',   'Garcia', '3111239876', 'maria.lopez@mail.com',    'Calle Hidalgo', '56',   'Centro',    '63000', 'Tepic',       'Nayarit'),
('Ana',    'Torres',  NULL,     '3111112233', NULL,                      'Calle Morelos', '78',   'Centro',    '63000', 'Tepic',       'Nayarit');

INSERT INTO adopciones (idanimal, idadoptante, fechasolicitud, fecharesolucion, estadoadopcion, observaciones) VALUES
(10, 1, '2026-09-01', '2026-09-15', 'ENTREGADA',  'Adopcion sin incidentes'),
(7,  2, '2026-11-20', NULL,         'SOLICITADA', 'Pendiente de visita domiciliaria');

INSERT INTO veterinarios (nombre, apellidopaterno, apellidomaterno, cedulaprofesional, telefono, correo, especialidad, activo) VALUES
('Laura', 'Hernandez', 'Diaz', 'CED1234567', '3115556677', 'laura.vet@mail.com', 'Medicina general', true),
('Jorge', 'Mendoza',   NULL,   'CED7654321', '3118889900', NULL,                 'Cirugia',          true);

INSERT INTO vacunas (nombrevacuna, idespecie, descripcion, edadminimasemanas, vigenciameses, activa) VALUES
('Rabia',         1, 'Antirrabica canina',                            12, 12, true),
('Parvovirus',    1, 'Proteccion contra parvovirus',                   6, 12, true),
('Triple felina', 2, 'Panleucopenia, calicivirus y rinotraqueitis',    8, 12, true),
('Rabia',         2, 'Antirrabica felina',                            12, 12, true);

INSERT INTO vacunacion (idanimal, idvacuna, idveterinario, fechaaplicacion, dosis, lote, fechaproxima) VALUES
(1, 1, 1, '2026-09-05', '1 dosis', 'L-2201', '2027-09-05'),
(2, 2, 1, '2026-09-12', '1 dosis', 'L-2202', '2027-09-12'),
(6, 3, 2, '2026-09-25', '1 dosis', 'L-3301', '2027-09-25');

INSERT INTO consultasveterinarias (idanimal, idveterinario, fechaconsulta, motivo, diagnostico, tratamiento, pesokg, proximaconsulta) VALUES
(3, 1, '2026-11-25T10:00:00', 'Cojera pata trasera', 'Esguince leve',  'Reposo y antiinflamatorio', 32.00, '2026-12-10'),
(5, 2, '2026-11-03T09:30:00', 'Revision de ingreso', 'Sin hallazgos',  'Desparasitacion',            5.10, '2026-11-17');
