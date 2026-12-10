/* =========================================================
   PROYECTO INTEGRADOR U6 - RefugioMascotas
   Stored procedures + datos de prueba
   ========================================================= */
USE RefugioMascotas;
GO

/* ---------- STORED PROCEDURES ---------- */

-- SP 1: alta de animal
CREATE OR ALTER PROCEDURE sp_InsertarAnimal
    @Nombre          VARCHAR(40),
    @IdEspecie       TINYINT,
    @IdRaza          INT           = NULL,
    @IdJaula         INT           = NULL,
    @Sexo            CHAR(1),
    @FechaNacimiento DATE          = NULL,
    @PesoKg          DECIMAL(5,2)  = NULL,
    @Tamano          VARCHAR(10)   = NULL,
    @Color           VARCHAR(40)   = NULL,
    @Estado          VARCHAR(18)   = 'DISPONIBLE',
    @Observaciones   VARCHAR(500)  = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Animales (Nombre, IdEspecie, IdRaza, IdJaula, Sexo, FechaNacimiento,
                          PesoKg, Tamano, Color, Estado, Observaciones)
    VALUES (@Nombre, @IdEspecie, @IdRaza, @IdJaula, @Sexo, @FechaNacimiento,
            @PesoKg, @Tamano, @Color, @Estado, @Observaciones);
END
GO

-- SP 2: registrar solicitud de adopcion (transaccion: inserta y reserva al animal)
CREATE OR ALTER PROCEDURE sp_RegistrarAdopcion
    @IdAnimal      INT,
    @IdAdoptante   INT,
    @Observaciones VARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM Animales WHERE IdAnimal = @IdAnimal AND Estado = 'DISPONIBLE')
            THROW 50001, 'El animal no esta disponible para adopcion.', 1; --Error 50001, no se ejecuta nada, cae en el catch y hace rollback
            -- numero, mensaje, estado
        INSERT INTO Adopciones (IdAnimal, IdAdoptante, Observaciones)
        VALUES (@IdAnimal, @IdAdoptante, @Observaciones);

        UPDATE Animales SET Estado = 'RESERVADO' WHERE IdAnimal = @IdAnimal;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW; -- para pasarle el error a node en vez de manejar todos los errores a mano
    END CATCH
END
GO

USE RefugioMascotas;
-- SP 3: resolver adopcion (actualiza la adopcion y el estado del animal)
CREATE OR ALTER PROCEDURE sp_ResolverAdopcion
    @IdAdopcion INT,
    @ResultadoEstadoAdopcion  VARCHAR(15)   -- APROBADA, RECHAZADA, CANCELADA, ENTREGADA
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF @ResultadoEstadoAdopcion
 NOT IN ('APROBADA','RECHAZADA','CANCELADA','ENTREGADA')
            THROW 50002, 'Resultado de adopcion no valido.', 1; -- otro error "custom", VALIDAR RESULTADO

        DECLARE @IdAnimal INT;
        SELECT @IdAnimal = IdAnimal FROM Adopciones
        WHERE IdAdopcion = @IdAdopcion AND EstadoAdopcion IN ('SOLICITADA','APROBADA');
        IF @IdAnimal IS NULL
            THROW 50003, 'La adopcion no existe o ya fue resuelta.', 1; -- otro error, solo para cuando la sol fue solicitada/aprobada continuar
        UPDATE Adopciones
        SET EstadoAdopcion = @ResultadoEstadoAdopcion
, FechaResolucion = CONVERT(date, GETDATE())
        WHERE IdAdopcion = @IdAdopcion;

        DECLARE @NuevoEstado VARCHAR(18) = 'DISPONIBLE';   -- valor por defecto
        -- dependiendo de lo que se escoja (entregada -> animal adoptado/ aprobada -> animal reservado)
        IF @ResultadoEstadoAdopcion
 = 'ENTREGADA'
            SET @NuevoEstado = 'ADOPTADO';
        ELSE IF @ResultadoEstadoAdopcion
 = 'APROBADA'
            SET @NuevoEstado = 'RESERVADO';

        UPDATE Animales
        SET Estado = @NuevoEstado
        WHERE IdAnimal = @IdAnimal;

        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

/* ---------- DATOS DE PRUEBA (BD vacia, identities desde 1) ---------- */

INSERT INTO Especies (NombreEspecie) VALUES ('PERRO'), ('GATO');   -- 1=PERRO, 2=GATO

INSERT INTO Razas (IdEspecie, NombreRaza, Descripcion) VALUES
(1,'Labrador','Raza grande y sociable'),
(1,'Pastor Aleman','Raza grande, activa'),
(1,'Criollo','Mestizo'),
(2,'Siames','Pelo corto'),
(2,'Persa','Pelo largo'),
(2,'Criollo','Mestizo');

INSERT INTO Jaulas (CodigoJaula, IdEspecie, Capacidad, Ubicacion, Caracteristicas, EstadoJaula) VALUES
('JP-01',1,4,'Pasillo A','Techada con patio','OCUPADA'),
('JP-02',1,4,'Pasillo A','Techada','OCUPADA'),
('JG-01',2,6,'Pasillo B','Con rascadores','OCUPADA'),
('JG-02',2,6,'Pasillo B','Con rascadores','DISPONIBLE');

INSERT INTO Animales (Nombre, IdEspecie, IdRaza, IdJaula, Sexo, FechaNacimiento, FechaIngreso, PesoKg, Tamano, Color, Estado) VALUES
('Max',    1,1,1,'M','2022-03-10','2026-09-01',28.50,'GRANDE', 'Dorado',      'DISPONIBLE'),
('Luna',   1,3,1,'H','2023-06-15','2026-09-10',12.30,'MEDIANO','Negro',       'DISPONIBLE'),
('Rocky',  1,2,2,'M','2021-01-20','2026-08-15',32.00,'GRANDE', 'Cafe y negro','EN TRATAMIENTO'),
('Canela', 1,3,2,'H','2024-02-05','2026-10-05', 8.40,'PEQUENO','Canela',      'DISPONIBLE'),
('Toby',   1,NULL,2,'M','2025-05-01','2026-11-02',5.10,'PEQUENO','Blanco',    'CUARENTENA'),
('Michi',  2,6,3,'H','2024-04-12','2026-09-20', 4.20,'PEQUENO','Gris',        'DISPONIBLE'),
('Simba',  2,4,3,'M','2023-08-30','2026-10-12', 4.80,'MEDIANO','Crema',       'RESERVADO'),
('Nala',   2,5,3,'H','2022-11-11','2026-07-25', 3.90,'PEQUENO','Blanco',      'DISPONIBLE'),
('Sombra', 2,6,3,'M','2025-01-18','2026-11-10', 3.10,'PEQUENO','Negro',       'DISPONIBLE'),
('Bruno',  1,1,NULL,'M','2020-09-09','2026-06-30',30.20,'GRANDE','Chocolate', 'ADOPTADO');

INSERT INTO Adoptantes (Nombre, ApellidoPaterno, ApellidoMaterno, Telefono, Correo, Calle, Numero, Colonia, CodigoPostal, Ciudad, Estado) VALUES
('Carlos','Ramirez','Soto','3331234567','carlos.ramirez@mail.com','Av. Vallarta','1234','Americana','44160','Guadalajara','Jalisco'),
('Maria','Lopez','Garcia','3111239876','maria.lopez@mail.com','Calle Hidalgo','56','Centro','63000','Tepic','Nayarit'),
('Ana','Torres',NULL,'3111112233',NULL,'Calle Morelos','78','Centro','63000','Tepic','Nayarit');

INSERT INTO Adopciones (IdAnimal, IdAdoptante, FechaSolicitud, FechaResolucion, EstadoAdopcion, Observaciones) VALUES
(10,1,'2026-09-01','2026-09-15','ENTREGADA','Adopcion sin incidentes'),
(7, 2,'2026-11-20',NULL,'SOLICITADA','Pendiente de visita domiciliaria');

INSERT INTO Veterinarios (Nombre, ApellidoPaterno, ApellidoMaterno, CedulaProfesional, Telefono, Correo, Especialidad, Activo) VALUES
('Laura','Hernandez','Diaz','CED1234567','3115556677','laura.vet@mail.com','Medicina general',1),
('Jorge','Mendoza',NULL,'CED7654321','3118889900',NULL,'Cirugia',1);

INSERT INTO Vacunas (NombreVacuna, IdEspecie, Descripcion, EdadMinimaSemanas, VigenciaMeses, Activa) VALUES
('Rabia',1,'Antirrabica canina',12,12,1),
('Parvovirus',1,'Proteccion contra parvovirus',6,12,1),
('Triple felina',2,'Panleucopenia, calicivirus y rinotraqueitis',8,12,1),
('Rabia',2,'Antirrabica felina',12,12,1);

INSERT INTO Vacunacion (IdAnimal, IdVacuna, IdVeterinario, FechaAplicacion, Dosis, Lote, FechaProxima) VALUES
(1,1,1,'2026-09-05','1 dosis','L-2201','2027-09-05'),
(2,2,1,'2026-09-12','1 dosis','L-2202','2027-09-12'),
(6,3,2,'2026-09-25','1 dosis','L-3301','2027-09-25');

INSERT INTO ConsultasVeterinarias (IdAnimal, IdVeterinario, FechaConsulta, Motivo, Diagnostico, Tratamiento, PesoKg, ProximaConsulta) VALUES
(3,1,'2026-11-25T10:00:00','Cojera pata trasera','Esguince leve','Reposo y antiinflamatorio',32.00,'2026-12-10'),
(5,2,'2026-11-03T09:30:00','Revision de ingreso','Sin hallazgos','Desparasitacion',5.10,'2026-11-17');
GO

-- agregar mas de ser necesario

-- SP 1: alta de Adoptantes
CREATE OR ALTER PROCEDURE sp_InsertarAdoptante
    @Nombre          VARCHAR(60),
    @ApellidoPaterno VARCHAR(40),
    @ApellidoMaterno VARCHAR(40)  = NULL,
    @Telefono        VARCHAR(15),
    @Correo          VARCHAR(100) = NULL,
    @Calle           VARCHAR(80),
    @Numero          VARCHAR(12),
    @Colonia         VARCHAR(60),
    @CodigoPostal    CHAR(5),
    @Ciudad          VARCHAR(60),
    @Estado          VARCHAR(60)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Adoptantes (Nombre, ApellidoPaterno, ApellidoMaterno, Telefono, Correo,
                            Calle, Numero, Colonia, CodigoPostal, Ciudad, Estado)
    VALUES (@Nombre, @ApellidoPaterno, @ApellidoMaterno, @Telefono, @Correo,
            @Calle, @Numero, @Colonia, @CodigoPostal, @Ciudad, @Estado);
END
GO
