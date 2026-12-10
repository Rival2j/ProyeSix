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
SELECT * FROM Especies

-- ---------- Razas (54 registros) ----------
INSERT INTO Razas (IdEspecie, NombreRaza, Descripcion) VALUES
(1,'Labrador','Raza grande y sociable'),
(1,'Pastor Aleman','Raza grande, activa'),
(1,'Criollo','Mestizo'),
(2,'Siames','Pelo corto'),
(2,'Persa','Pelo largo'),
(2,'Criollo','Mestizo'),
(1, 'Golden Retriever', 'Raza canina'),
(1, 'Beagle', 'Raza canina'),
(1, 'Bulldog Ingles', 'Raza canina'),
(1, 'Bulldog Frances', 'Raza canina'),
(1, 'Boxer', 'Raza canina'),
(1, 'Chihuahua', 'Raza canina'),
(1, 'Poodle', 'Raza canina'),
(1, 'Schnauzer', 'Raza canina'),
(1, 'Husky Siberiano', 'Raza canina'),
(1, 'Rottweiler', 'Raza canina'),
(1, 'Doberman', 'Raza canina'),
(1, 'Dalmata', 'Raza canina'),
(1, 'Cocker Spaniel', 'Raza canina'),
(1, 'Pug', 'Raza canina'),
(1, 'Shih Tzu', 'Raza canina'),
(1, 'Yorkshire Terrier', 'Raza canina'),
(1, 'Gran Danes', 'Raza canina'),
(1, 'San Bernardo', 'Raza canina'),
(1, 'Border Collie', 'Raza canina'),
(1, 'Pastor Belga', 'Raza canina'),
(1, 'Akita', 'Raza canina'),
(1, 'Xoloitzcuintle', 'Raza canina'),
(1, 'Schnauzer Gigante', 'Raza canina'),
(2, 'Angora', 'Raza felina'),
(2, 'Maine Coon', 'Raza felina'),
(2, 'Bengali', 'Raza felina'),
(2, 'Ragdoll', 'Raza felina'),
(2, 'Sphynx', 'Raza felina'),
(2, 'British Shorthair', 'Raza felina'),
(2, 'Azul Ruso', 'Raza felina'),
(2, 'Abisinio', 'Raza felina'),
(2, 'Birmano', 'Raza felina'),
(2, 'Siberiano', 'Raza felina'),
(2, 'Scottish Fold', 'Raza felina'),
(2, 'Oriental', 'Raza felina'),
(2, 'Bombay', 'Raza felina'),
(2, 'Exotico', 'Raza felina'),
(2, 'Himalayo', 'Raza felina'),
(2, 'Burmes', 'Raza felina'),
(2, 'Cornish Rex', 'Raza felina'),
(2, 'Devon Rex', 'Raza felina'),
(2, 'Bosque de Noruega', 'Raza felina'),
(2, 'Chartreux', 'Raza felina'),
(2, 'Manx', 'Raza felina'),
(2, 'Tonkines', 'Raza felina'),
(2, 'Savannah', 'Raza felina'),
(2, 'Ocicat', 'Raza felina'),
(2, 'Somali', 'Raza felina')
GO

-- ---------- Jaulas (17 registros) ----------

INSERT INTO Jaulas (CodigoJaula, IdEspecie, Capacidad, Ubicacion, Caracteristicas, EstadoJaula) VALUES
('JP-01',1,4,'Pasillo A','Techada con patio','OCUPADA'),
('JP-02',1,4,'Pasillo A','Techada','OCUPADA'),
('JG-01',2,6,'Pasillo B','Con rascadores','OCUPADA'),
('JG-02',2,6,'Pasillo B','Con rascadores','DISPONIBLE'),
('JP-03', 1, 3, 'Zona perros B', 'Techada', 'INACTIVA'),
('JP-04', 1, 4, 'Zona perros C', 'Con patio amplio', 'OCUPADA'),
('JP-05', 1, 5, 'Zona perros D', 'Techada con patio', 'DISPONIBLE'),
('JP-06', 1, 6, 'Zona perros E', 'Techada', 'OCUPADA'),
('JP-07', 1, 2, 'Zona perros F', 'Con patio amplio', 'DISPONIBLE'),
('JP-08', 1, 3, 'Zona perros G', 'Techada con patio', 'OCUPADA'),
('JP-09', 1, 4, 'Zona perros H', 'Techada', 'DISPONIBLE'),
('JP-10', 1, 5, 'Zona perros I', 'Con patio amplio', 'OCUPADA'),
('JP-11', 1, 6, 'Zona perros J', 'Techada con patio', 'DISPONIBLE'),
('JP-12', 1, 2, 'Zona perros A', 'Techada', 'MANTENIMIENTO'),
('JP-13', 1, 3, 'Zona perros B', 'Con patio amplio', 'INACTIVA'),
('JP-14', 1, 4, 'Zona perros C', 'Techada con patio', 'OCUPADA'),
('JP-15', 1, 5, 'Zona perros D', 'Techada', 'DISPONIBLE')
GO

-- ---------- Animales (50 registros) ----------
INSERT INTO Animales (Nombre, IdEspecie, IdRaza, IdJaula, Sexo, FechaNacimiento, FechaIngreso, PesoKg, Tamano, Color, Estado, Observaciones) VALUES
('Coco', 1, 2, 2, 'M', '2026-07-28', '2026-11-02', 11.10, 'MEDIANO', 'Blanco', 'RESERVADO', NULL),
('Bella', 2, 6, 3, 'H', '2026-06-14', '2026-10-26', 2.70, 'PEQUENO', 'Cafe', 'EN TRATAMIENTO', 'En tratamiento veterinario'),
('Rex', 1, 7, 7, 'H', '2026-05-01', '2026-10-19', 28.30, 'GRANDE', 'Dorado', 'CUARENTENA', 'Aislado por ingreso reciente'),
('Kira', 2, 30, 3, 'M', '2026-03-18', '2026-10-12', 4.40, 'MEDIANO', 'Gris', 'OBSERVACION', 'En observacion de conducta'),
('Lola', 1, 9, 9, 'M', '2026-02-02', '2026-10-05', 7.50, 'PEQUENO', 'Canela', 'DISPONIBLE', NULL),
('Zeus', 2, 31, 4, 'H', '2025-12-20', '2026-09-28', 6.10, 'GRANDE', 'Crema', 'DISPONIBLE', NULL),
('Chispa', 1, 11, 11, 'H', '2025-11-06', '2026-09-21', 17.70, 'MEDIANO', 'Atigrado', 'DISPONIBLE', NULL),
('Mia', 2, 32, 3, 'M', '2025-09-23', '2026-09-14', 3.30, 'PEQUENO', 'Manchado', 'DISPONIBLE', NULL),
('Oso', 1, 13, 13, 'M', '2025-08-10', '2026-09-07', 34.90, 'GRANDE', 'Cafe y blanco', 'DISPONIBLE', NULL),
('Pelusa', 2, NULL, NULL, 'H', '2025-06-27', '2026-08-31', 5.00, 'MEDIANO', 'Negro y blanco', 'ADOPTADO', NULL),
('Duque', 1, 15, 17, 'H', '2025-05-14', '2026-08-24', 4.10, 'PEQUENO', 'Chocolate', 'RESERVADO', NULL),
('Maya', 2, 33, 4, 'M', '2025-03-31', '2026-08-17', 6.70, 'GRANDE', 'Negro', 'EN TRATAMIENTO', 'En tratamiento veterinario'),
('Nico', 1, 17, 1, 'M', '2025-02-15', '2026-08-10', 23.30, 'MEDIANO', 'Blanco', 'CUARENTENA', 'Aislado por ingreso reciente'),
('Princesa', 2, 34, 3, 'H', '2025-01-02', '2026-08-03', 3.90, 'PEQUENO', 'Cafe', 'OBSERVACION', 'En observacion de conducta'),
('Tigre', 1, 19, 6, 'H', '2024-11-19', '2026-07-27', 40.50, 'GRANDE', 'Dorado', 'DISPONIBLE', NULL),
('Pepe', 2, 35, 4, 'M', '2024-10-06', '2026-07-20', 4.10, 'MEDIANO', 'Gris', 'DISPONIBLE', NULL),
('Manchas', 1, 21, 8, 'M', '2024-08-23', '2026-07-13', 10.70, 'PEQUENO', 'Canela', 'DISPONIBLE', NULL),
('Daisy', 2, 36, 3, 'H', '2024-07-10', '2026-07-06', 7.30, 'GRANDE', 'Crema', 'DISPONIBLE', NULL),
('Lucky', 1, 23, 10, 'H', '2024-05-27', '2026-06-29', 15.90, 'MEDIANO', 'Atigrado', 'DISPONIBLE', NULL),
('Boby', 2, NULL, NULL, 'M', '2024-04-13', '2026-06-22', 3.00, 'PEQUENO', 'Manchado', 'ADOPTADO', NULL),
('Chato', 1, 25, 12, 'M', '2024-02-29', '2026-06-15', 30.10, 'GRANDE', 'Cafe y blanco', 'RESERVADO', NULL),
('Gizmo', 2, 37, 4, 'H', '2024-01-16', '2026-06-08', 4.70, 'MEDIANO', 'Negro y blanco', 'EN TRATAMIENTO', 'En tratamiento veterinario'),
('Frida', 1, 27, 16, 'H', '2023-12-03', '2026-06-01', 7.30, 'PEQUENO', 'Chocolate', 'CUARENTENA', 'Aislado por ingreso reciente'),
('Pancho', 2, 38, NULL, 'M', '2023-10-20', '2026-05-25', 7.90, 'GRANDE', 'Negro', 'FALLECIDO', 'Baja por fallecimiento'),
('Mimi', 1, 29, 1, 'M', '2023-09-06', '2026-05-18', 21.50, 'MEDIANO', 'Blanco', 'DISPONIBLE', NULL),
('Bigotes', 2, 39, 3, 'H', '2023-07-24', '2026-05-11', 3.60, 'PEQUENO', 'Cafe', 'DISPONIBLE', NULL),
('Misifu', 1, 1, 2, 'H', '2023-06-10', '2026-05-04', 36.70, 'GRANDE', 'Dorado', 'DISPONIBLE', NULL),
('Copito', 2, 40, 4, 'M', '2023-04-27', '2026-04-27', 5.30, 'MEDIANO', 'Gris', 'DISPONIBLE', NULL),
('Ciclon', 1, 3, 6, 'M', '2023-03-14', '2026-04-20', 4.90, 'PEQUENO', 'Canela', 'DISPONIBLE', NULL),
('Neron', 2, NULL, NULL, 'H', '2023-01-29', '2026-04-13', 6.00, 'GRANDE', 'Crema', 'ADOPTADO', NULL),
('Kiara', 1, 8, 7, 'H', '2022-12-16', '2026-04-06', 13.10, 'MEDIANO', 'Atigrado', 'RESERVADO', NULL),
('Rufo', 2, 41, 3, 'M', '2022-11-02', '2026-03-30', 2.70, 'PEQUENO', 'Manchado', 'EN TRATAMIENTO', 'En tratamiento veterinario'),
('Paco', 1, 10, 8, 'M', '2022-09-19', '2026-03-23', 26.30, 'GRANDE', 'Cafe y blanco', 'CUARENTENA', 'Aislado por ingreso reciente'),
('Dante', 2, 42, 4, 'H', '2022-08-06', '2026-03-16', 4.40, 'MEDIANO', 'Negro y blanco', 'OBSERVACION', 'En observacion de conducta'),
('Olivia', 1, 12, 9, 'H', '2022-06-23', '2026-03-09', 10.50, 'PEQUENO', 'Chocolate', 'DISPONIBLE', NULL),
('Chiqui', 2, 43, 3, 'M', '2022-05-10', '2026-03-02', 6.60, 'GRANDE', 'Negro', 'DISPONIBLE', NULL),
('Gala', 1, 14, 10, 'M', '2022-03-27', '2026-02-23', 19.70, 'MEDIANO', 'Blanco', 'DISPONIBLE', NULL),
('Hachi', 2, 44, 4, 'H', '2022-02-11', '2026-02-16', 3.30, 'PEQUENO', 'Cafe', 'DISPONIBLE', NULL),
('Mango', 1, 16, 11, 'H', '2021-12-29', '2026-02-09', 32.90, 'GRANDE', 'Dorado', 'DISPONIBLE', NULL),
('Ringo', 2, NULL, NULL, 'M', '2021-11-15', '2026-02-02', 5.00, 'MEDIANO', 'Gris', 'ADOPTADO', NULL),
('Sasha', 1, 18, 12, 'M', '2021-10-02', '2026-01-26', 7.10, 'PEQUENO', 'Canela', 'RESERVADO', NULL),
('Tango', 2, 45, 3, 'H', '2021-08-19', '2026-01-19', 7.20, 'GRANDE', 'Crema', 'EN TRATAMIENTO', 'En tratamiento veterinario'),
('Ulises', 1, 20, 2, 'H', '2021-07-06', '2026-01-12', 11.30, 'MEDIANO', 'Atigrado', 'CUARENTENA', 'Aislado por ingreso reciente'),
('Wendy', 2, 46, 4, 'M', '2021-05-23', '2026-01-05', 3.90, 'PEQUENO', 'Manchado', 'OBSERVACION', 'En observacion de conducta'),
('Yoko', 1, 22, 13, 'M', '2021-04-09', '2025-12-29', 38.50, 'GRANDE', 'Cafe y blanco', 'DISPONIBLE', NULL),
('Zafiro', 2, 47, 3, 'H', '2021-02-24', '2025-12-22', 4.10, 'MEDIANO', 'Negro y blanco', 'DISPONIBLE', NULL),
('Panda', 1, 24, 16, 'H', '2021-01-11', '2025-12-15', 4.70, 'PEQUENO', 'Chocolate', 'DISPONIBLE', NULL),
('Canelo', 2, 48, 4, 'M', '2021-10-24', '2026-11-03', 7.80, 'GRANDE', 'Negro', 'DISPONIBLE', NULL),
('Thor', 1, 26, NULL, 'M', '2021-09-10', '2026-10-27', 17.90, 'MEDIANO', 'Blanco', 'FALLECIDO', 'Baja por fallecimiento'),
('Coco', 2, NULL, NULL, 'H', '2021-07-28', '2026-10-20', 3.00, 'PEQUENO', 'Cafe', 'ADOPTADO', NULL),
('Bella', 1, 28, 17, 'H', '2021-06-14', '2026-10-13', 28.10, 'GRANDE', 'Dorado', 'RESERVADO', NULL);
GO

-- ---------- Adoptantes (100 registros) ----------
INSERT INTO Adoptantes (Nombre, ApellidoPaterno, ApellidoMaterno, Telefono, Correo, Calle, Numero, Colonia, CodigoPostal, Ciudad, Estado, FechaRegistro) VALUES
('Maria', 'Perez', 'Rivera', '3311007919', 'maria.perez1@mail.com', 'Calle Hidalgo', '23', 'Jardines', '44101', 'Guadalajara', 'Jalisco', '2026-12-04'),
('Jose', 'Cruz', 'Vargas', '3221015838', 'jose.cruz2@mail.com', 'Calle Morelos', '36', 'Lindavista', '82002', 'Mazatlan', 'Sinaloa', '2026-11-29'),
('Ana', 'Ruiz', 'Sanchez', '3331023757', 'ana.ruiz3@mail.com', 'Av. Insurgentes', '49', 'Las Brisas', '48303', 'Puerto Vallarta', 'Jalisco', '2026-11-24'),
('Luis', 'Hernandez', 'Jimenez', '3111031676', 'luis.hernandez4@mail.com', 'Calle Juarez', '62', 'Oriente', '80004', 'Culiacan', 'Sinaloa', '2026-11-19'),
('Laura', 'Flores', 'Gonzalez', '3311039595', 'laura.flores5@mail.com', 'Blvd. Colosio', '75', 'Benito Juarez', '64005', 'Monterrey', 'Nuevo Leon', '2026-11-14'),
('Jorge', 'Gutierrez', 'Reyes', '3221047514', 'jorge.gutierrez6@mail.com', 'Calle Allende', '88', 'Reforma', '06006', 'Ciudad de Mexico', 'Ciudad de Mexico', '2026-11-09'),
('Sofia', 'Romero', 'Garcia', '3331055433', NULL, 'Av. Tecnologico', '101', 'Americana', '76007', 'Queretaro', 'Queretaro', '2026-11-04'),
('Miguel', 'Rodriguez', 'Diaz', '3111063352', 'miguel.rodriguez8@mail.com', 'Calle Zaragoza', '114', 'San Antonio', '63008', 'Tepic', 'Nayarit', '2026-10-30'),
('Fernanda', 'Diaz', NULL, '3311071271', 'fernanda.diaz9@mail.com', 'Calle Revolucion', '127', 'Los Pinos', '44109', 'Guadalajara', 'Jalisco', '2026-10-25'),
('Diego', 'Mendoza', 'Flores', '3221079190', 'diego.mendoza10@mail.com', 'Av. Mexico Norte', '140', 'Centro', '82010', 'Mazatlan', 'Sinaloa', '2026-10-20'),
('Daniela', 'Garcia', 'Ruiz', '3331087109', 'daniela.garcia11@mail.com', 'Calle Libertad', '153', 'Jardines', '48311', 'Puerto Vallarta', 'Jalisco', '2026-10-15'),
('Ricardo', 'Torres', 'Perez', '3111095028', 'ricardo.torres12@mail.com', 'Av. Mexico', '166', 'Lindavista', '80012', 'Culiacan', 'Sinaloa', '2026-10-10'),
('Paola', 'Reyes', 'Ortiz', '3311102947', 'paola.reyes13@mail.com', 'Calle Hidalgo', '179', 'Las Brisas', '64013', 'Monterrey', 'Nuevo Leon', '2026-10-05'),
('Alejandro', 'Castillo', 'Martinez', '3221110866', NULL, 'Calle Morelos', '192', 'Oriente', '06014', 'Ciudad de Mexico', 'Ciudad de Mexico', '2026-09-30'),
('Gabriela', 'Gonzalez', 'Morales', '3331118785', 'gabriela.gonzalez15@mail.com', 'Av. Insurgentes', '205', 'Benito Juarez', '76015', 'Queretaro', 'Queretaro', '2026-09-25'),
('Fernando', 'Gomez', 'Lopez', '3111126704', 'fernando.gomez16@mail.com', 'Calle Juarez', '218', 'Reforma', '63016', 'Tepic', 'Nayarit', '2026-09-20'),
('Valeria', 'Jimenez', 'Gomez', '3311134623', 'valeria.jimenez17@mail.com', 'Blvd. Colosio', '231', 'Americana', '44117', 'Guadalajara', 'Jalisco', '2026-09-15'),
('Roberto', 'Lopez', NULL, '3221142542', 'roberto.lopez18@mail.com', 'Calle Allende', '244', 'San Antonio', '82018', 'Mazatlan', 'Sinaloa', '2026-09-10'),
('Andrea', 'Sanchez', 'Torres', '3331150461', 'andrea.sanchez19@mail.com', 'Av. Tecnologico', '257', 'Los Pinos', '48319', 'Puerto Vallarta', 'Jalisco', '2026-09-05'),
('Javier', 'Morales', 'Mendoza', '3111158380', 'javier.morales20@mail.com', 'Calle Zaragoza', '270', 'Centro', '80020', 'Culiacan', 'Sinaloa', '2026-08-31'),
('Mariana', 'Vargas', 'Rodriguez', '3311166299', NULL, 'Calle Revolucion', '283', 'Jardines', '64021', 'Monterrey', 'Nuevo Leon', '2026-08-26'),
('Eduardo', 'Martinez', 'Gutierrez', '3221174218', 'eduardo.martinez22@mail.com', 'Av. Mexico Norte', '296', 'Lindavista', '06022', 'Ciudad de Mexico', 'Ciudad de Mexico', '2026-08-21'),
('Claudia', 'Rivera', 'Hernandez', '3331182137', 'claudia.rivera23@mail.com', 'Calle Libertad', '309', 'Las Brisas', '76023', 'Queretaro', 'Queretaro', '2026-08-16'),
('Hector', 'Ortiz', 'Cruz', '3111190056', 'hector.ortiz24@mail.com', 'Av. Mexico', '322', 'Oriente', '63024', 'Tepic', 'Nayarit', '2026-08-11'),
('Carlos', 'Ramirez', 'Ramirez', '3311197975', 'carlos.ramirez25@mail.com', 'Calle Hidalgo', '335', 'Benito Juarez', '44125', 'Guadalajara', 'Jalisco', '2026-08-06'),
('Maria', 'Perez', 'Rivera', '3221205894', 'maria.perez26@mail.com', 'Calle Morelos', '348', 'Reforma', '82026', 'Mazatlan', 'Sinaloa', '2026-08-01'),
('Jose', 'Cruz', NULL, '3331213813', 'jose.cruz27@mail.com', 'Av. Insurgentes', '361', 'Americana', '48327', 'Puerto Vallarta', 'Jalisco', '2026-07-27'),
('Ana', 'Ruiz', 'Sanchez', '3111221732', NULL, 'Calle Juarez', '374', 'San Antonio', '80028', 'Culiacan', 'Sinaloa', '2026-07-22'),
('Luis', 'Hernandez', 'Jimenez', '3311229651', 'luis.hernandez29@mail.com', 'Blvd. Colosio', '387', 'Los Pinos', '64029', 'Monterrey', 'Nuevo Leon', '2026-07-17'),
('Laura', 'Flores', 'Gonzalez', '3221237570', 'laura.flores30@mail.com', 'Calle Allende', '400', 'Centro', '06030', 'Ciudad de Mexico', 'Ciudad de Mexico', '2026-07-12'),
('Jorge', 'Gutierrez', 'Reyes', '3331245489', 'jorge.gutierrez31@mail.com', 'Av. Tecnologico', '413', 'Jardines', '76031', 'Queretaro', 'Queretaro', '2026-07-07'),
('Sofia', 'Romero', 'Garcia', '3111253408', 'sofia.romero32@mail.com', 'Calle Zaragoza', '426', 'Lindavista', '63032', 'Tepic', 'Nayarit', '2026-07-02'),
('Miguel', 'Rodriguez', 'Diaz', '3311261327', 'miguel.rodriguez33@mail.com', 'Calle Revolucion', '439', 'Las Brisas', '44133', 'Guadalajara', 'Jalisco', '2026-06-27'),
('Fernanda', 'Diaz', 'Romero', '3221269246', 'fernanda.diaz34@mail.com', 'Av. Mexico Norte', '452', 'Oriente', '82034', 'Mazatlan', 'Sinaloa', '2026-06-22'),
('Diego', 'Mendoza', 'Flores', '3331277165', NULL, 'Calle Libertad', '465', 'Benito Juarez', '48335', 'Puerto Vallarta', 'Jalisco', '2026-06-17'),
('Daniela', 'Garcia', NULL, '3111285084', 'daniela.garcia36@mail.com', 'Av. Mexico', '478', 'Reforma', '80036', 'Culiacan', 'Sinaloa', '2026-06-12'),
('Ricardo', 'Torres', 'Perez', '3311293003', 'ricardo.torres37@mail.com', 'Calle Hidalgo', '491', 'Americana', '64037', 'Monterrey', 'Nuevo Leon', '2026-06-07'),
('Paola', 'Reyes', 'Ortiz', '3221300922', 'paola.reyes38@mail.com', 'Calle Morelos', '504', 'San Antonio', '06038', 'Ciudad de Mexico', 'Ciudad de Mexico', '2026-06-02'),
('Alejandro', 'Castillo', 'Martinez', '3331308841', 'alejandro.castillo39@mail.com', 'Av. Insurgentes', '517', 'Los Pinos', '76039', 'Queretaro', 'Queretaro', '2026-05-28'),
('Gabriela', 'Gonzalez', 'Morales', '3111316760', 'gabriela.gonzalez40@mail.com', 'Calle Juarez', '530', 'Centro', '63040', 'Tepic', 'Nayarit', '2026-05-23'),
('Fernando', 'Gomez', 'Lopez', '3311324679', 'fernando.gomez41@mail.com', 'Blvd. Colosio', '543', 'Jardines', '44141', 'Guadalajara', 'Jalisco', '2026-05-18'),
('Valeria', 'Jimenez', 'Gomez', '3221332598', NULL, 'Calle Allende', '556', 'Lindavista', '82042', 'Mazatlan', 'Sinaloa', '2026-05-13'),
('Roberto', 'Lopez', 'Castillo', '3331340517', 'roberto.lopez43@mail.com', 'Av. Tecnologico', '569', 'Las Brisas', '48343', 'Puerto Vallarta', 'Jalisco', '2026-05-08'),
('Andrea', 'Sanchez', 'Torres', '3111348436', 'andrea.sanchez44@mail.com', 'Calle Zaragoza', '582', 'Oriente', '80044', 'Culiacan', 'Sinaloa', '2026-05-03'),
('Javier', 'Morales', NULL, '3311356355', 'javier.morales45@mail.com', 'Calle Revolucion', '595', 'Benito Juarez', '64045', 'Monterrey', 'Nuevo Leon', '2026-04-28'),
('Mariana', 'Vargas', 'Rodriguez', '3221364274', 'mariana.vargas46@mail.com', 'Av. Mexico Norte', '608', 'Reforma', '06046', 'Ciudad de Mexico', 'Ciudad de Mexico', '2026-04-23'),
('Eduardo', 'Martinez', 'Gutierrez', '3331372193', 'eduardo.martinez47@mail.com', 'Calle Libertad', '621', 'Americana', '76047', 'Queretaro', 'Queretaro', '2026-04-18'),
('Claudia', 'Rivera', 'Hernandez', '3111380112', 'claudia.rivera48@mail.com', 'Av. Mexico', '634', 'San Antonio', '63048', 'Tepic', 'Nayarit', '2026-04-13'),
('Hector', 'Ortiz', 'Cruz', '3311388031', NULL, 'Calle Hidalgo', '647', 'Los Pinos', '44149', 'Guadalajara', 'Jalisco', '2026-04-08'),
('Carlos', 'Ramirez', 'Ramirez', '3221395950', 'carlos.ramirez50@mail.com', 'Calle Morelos', '660', 'Centro', '82000', 'Mazatlan', 'Sinaloa', '2026-04-03');
GO

-- ---------- Adopciones (20 registros) ----------
INSERT INTO Adopciones (IdAnimal, IdAdoptante, FechaSolicitud, FechaResolucion, EstadoAdopcion, Observaciones) VALUES
(11,  1, '2026-11-06', '2026-11-09', 'APROBADA',   'Pendiente de entrega'),
(12,  2, '2026-10-31', '2026-11-04', 'CANCELADA',  'Cancelada por el solicitante'),
(13,  3, '2026-10-25', '2026-10-30', 'CANCELADA',  'Cancelada por el solicitante'),
(14,  4, '2026-10-19', '2026-10-25', 'CANCELADA',  'Cancelada por el solicitante'),
(15,  5, '2026-10-13', '2026-10-20', 'CANCELADA',  'Cancelada por el solicitante'),
(16,  6, '2026-10-07', NULL,         'SOLICITADA', 'Pendiente de visita domiciliaria'),
(17,  7, '2026-10-01', '2026-10-10', 'RECHAZADA',  'No cumple requisitos del domicilio'),
(18,  8, '2026-09-25', '2026-10-05', 'CANCELADA',  'Cancelada por el solicitante'),
(19,  9, '2026-09-19', NULL,         'SOLICITADA', 'Pendiente de visita domiciliaria'),
(20, 10, '2026-09-03', '2026-09-15', 'ENTREGADA',  'Adopcion sin incidentes'),
(21, 11, '2026-08-28', '2026-09-10', 'APROBADA',   'Pendiente de entrega'),
(22, 12, '2026-08-22', '2026-08-24', 'CANCELADA',  'Cancelada por el solicitante'),
(23, 13, '2026-08-16', '2026-08-19', 'CANCELADA',  'Cancelada por el solicitante'),
(24, 14, '2026-08-10', '2026-08-14', 'CANCELADA',  'Cancelada por el solicitante'),
(25, 15, '2026-08-04', NULL,         'SOLICITADA', 'Pendiente de visita domiciliaria'),
(26, 16, '2026-07-29', '2026-08-04', 'RECHAZADA',  'No cumple requisitos del domicilio'),
(27, 17, '2026-07-23', '2026-07-30', 'CANCELADA',  'Cancelada por el solicitante'),
(28, 18, '2026-07-17', NULL,         'SOLICITADA', 'Pendiente de visita domiciliaria'),
(29, 19, '2026-07-11', '2026-07-20', 'RECHAZADA',  'No cumple requisitos del domicilio'),
(30, 20, '2026-06-25', '2026-07-05', 'ENTREGADA',  'Adopcion sin incidentes');
GO

-- ---------- Veterinarios (10 registros) ----------
INSERT INTO Veterinarios (Nombre, ApellidoPaterno, ApellidoMaterno, CedulaProfesional, Telefono, Correo, Especialidad, Activo) VALUES
('Ana', 'Torres', 'Diaz', 'CED2000001', '3122006007', 'dr.ana.torres1@vet.com', 'Cirugia', 1),
('Jorge', 'Ortiz', 'Lopez', 'CED2000002', '3132012014', 'dr.jorge.ortiz2@vet.com', 'Dermatologia', 1),
('Fernanda', 'Garcia', 'Cruz', 'CED2000003', '3112018021', 'dr.fernanda.garcia3@vet.com', 'Cardiologia', 1),
('Ricardo', 'Rivera', 'Garcia', 'CED2000004', '3122024028', 'dr.ricardo.rivera4@vet.com', 'Odontologia veterinaria', 1),
('Gabriela', 'Mendoza', 'Morales', 'CED2000005', '3132030035', 'dr.gabriela.mendoza5@vet.com', 'Oncologia', 1),
('Roberto', 'Martinez', 'Hernandez', 'CED2000006', '3112036042', NULL, 'Ortopedia', 1),
('Mariana', 'Diaz', 'Reyes', 'CED2000007', '3122042049', 'dr.mariana.diaz7@vet.com', 'Medicina felina', 1),
('Hector', 'Vargas', 'Martinez', 'CED2000008', '3132048056', 'dr.hector.vargas8@vet.com', 'Medicina general', 1),
('Jose', 'Rodriguez', NULL, 'CED2000009', '3112054063', 'dr.jose.rodriguez9@vet.com', 'Cirugia', 1),
('Laura', 'Morales', 'Gonzalez', 'CED2000010', '3122060070', 'dr.laura.morales10@vet.com', 'Dermatologia', 0)
GO

-- ---------- Vacunas (41 registros) ----------
INSERT INTO Vacunas (NombreVacuna, IdEspecie, Descripcion, EdadMinimaSemanas, VigenciaMeses, Activa) VALUES
('Rabia - Primera dosis', 1, 'Vacuna rabia (primera dosis)', 8, 12, 1),
('Parvovirus - Primera dosis', 1, 'Vacuna parvovirus (primera dosis)', 10, 24, 1),
('Moquillo - Primera dosis', 1, 'Vacuna moquillo (primera dosis)', 12, 6, 1),
('Hepatitis - Primera dosis', 1, 'Vacuna hepatitis (primera dosis)', 6, 12, 1),
('Leptospirosis - Primera dosis', 1, 'Vacuna leptospirosis (primera dosis)', 8, 24, 1),
('Bordetella - Primera dosis', 1, 'Vacuna bordetella (primera dosis)', 10, 6, 1),
('Coronavirus canino - Primera dosis', 1, 'Vacuna coronavirus canino (primera dosis)', 12, 12, 1),
('Giardia - Primera dosis', 1, 'Vacuna giardia (primera dosis)', 6, 24, 1),
('Lyme - Primera dosis', 1, 'Vacuna lyme (primera dosis)', 8, 6, 1),
('Parainfluenza - Primera dosis', 1, 'Vacuna parainfluenza (primera dosis)', 10, 12, 1),
('Rabia - Segunda dosis', 1, 'Vacuna rabia (segunda dosis)', 12, 24, 1),
('Parvovirus - Segunda dosis', 1, 'Vacuna parvovirus (segunda dosis)', 6, 6, 0),
('Moquillo - Segunda dosis', 1, 'Vacuna moquillo (segunda dosis)', 8, 12, 1),
('Hepatitis - Segunda dosis', 1, 'Vacuna hepatitis (segunda dosis)', 10, 24, 1),
('Leptospirosis - Segunda dosis', 1, 'Vacuna leptospirosis (segunda dosis)', 12, 6, 1),
('Bordetella - Segunda dosis', 1, 'Vacuna bordetella (segunda dosis)', 6, 12, 1),
('Coronavirus canino - Segunda dosis', 1, 'Vacuna coronavirus canino (segunda dosis)', 8, 24, 1),
('Giardia - Segunda dosis', 1, 'Vacuna giardia (segunda dosis)', 10, 6, 1),
('Lyme - Segunda dosis', 1, 'Vacuna lyme (segunda dosis)', 12, 12, 1),
('Parainfluenza - Segunda dosis', 1, 'Vacuna parainfluenza (segunda dosis)', 6, 24, 1),
('Rabia - Refuerzo anual', 1, 'Vacuna rabia (refuerzo anual)', 8, 6, 1),
('Parvovirus - Refuerzo anual', 1, 'Vacuna parvovirus (refuerzo anual)', 10, 12, 1),
('Moquillo - Refuerzo anual', 1, 'Vacuna moquillo (refuerzo anual)', 12, 24, 1),
('Hepatitis - Refuerzo anual', 1, 'Vacuna hepatitis (refuerzo anual)', 6, 6, 0),
('Leptospirosis - Refuerzo anual', 1, 'Vacuna leptospirosis (refuerzo anual)', 8, 12, 1),
('Bordetella - Refuerzo anual', 1, 'Vacuna bordetella (refuerzo anual)', 10, 24, 1),
('Coronavirus canino - Refuerzo anual', 1, 'Vacuna coronavirus canino (refuerzo anual)', 12, 6, 1),
('Giardia - Refuerzo anual', 1, 'Vacuna giardia (refuerzo anual)', 6, 12, 1),
('Lyme - Refuerzo anual', 1, 'Vacuna lyme (refuerzo anual)', 8, 24, 1),
('Parainfluenza - Refuerzo anual', 1, 'Vacuna parainfluenza (refuerzo anual)', 10, 6, 1),
('Rabia - Adulto', 1, 'Vacuna rabia (adulto)', 12, 12, 1),
('Parvovirus - Adulto', 1, 'Vacuna parvovirus (adulto)', 6, 24, 1),
('Moquillo - Adulto', 1, 'Vacuna moquillo (adulto)', 8, 6, 1),
('Hepatitis - Adulto', 1, 'Vacuna hepatitis (adulto)', 10, 12, 1),
('Leptospirosis - Adulto', 1, 'Vacuna leptospirosis (adulto)', 12, 24, 1),
('Bordetella - Adulto', 1, 'Vacuna bordetella (adulto)', 6, 6, 0),
('Coronavirus canino - Adulto', 1, 'Vacuna coronavirus canino (adulto)', 8, 12, 1),
('Giardia - Adulto', 1, 'Vacuna giardia (adulto)', 10, 24, 1),
('Lyme - Adulto', 1, 'Vacuna lyme (adulto)', 12, 6, 1),
('Parainfluenza - Adulto', 1, 'Vacuna parainfluenza (adulto)', 6, 12, 1),
('Parvovirus - Monovalente', 1, 'Vacuna parvovirus (monovalente)', 10, 6, 1);
GO

-- ---------- Vacunacion (30 registros) ----------
INSERT INTO Vacunacion (IdAnimal, IdVacuna, IdVeterinario, FechaAplicacion, Dosis, Lote, FechaProxima) VALUES
(12,  2, 2, '2026-11-10', '2 dosis',  'L-4001', '2027-11-10'),
(14,  6, 4, '2026-10-29', '1 dosis',  'L-4002', '2028-10-29'),
(16,  8, 6, '2026-10-17', 'Refuerzo', 'L-4003', '2027-10-17'),
(18, 10, 8, '2026-10-05', '2 dosis',  'L-4004', '2027-04-05'),
(20, 13, 1, '2026-09-23', '1 dosis',  'L-4005', '2028-09-23'),
(22, 14, 3, '2026-09-11', 'Refuerzo', 'L-4006', '2027-09-11'),
(24, 17, 5, '2026-08-30', '2 dosis',  'L-4007', '2027-08-30'),
(26, 19, 7, '2026-08-18', '1 dosis',  'L-4008', '2027-02-18'),
(28, 21, 9, '2026-08-06', 'Refuerzo', 'L-4009', '2028-08-06'),
(30, 23, 2, '2026-07-25', '2 dosis',  'L-4010', '2027-07-25'),
(32, 25, 4, '2026-06-23', '1 dosis',  'L-4011', '2026-12-23'),
(34, 27, 6, '2026-06-11', 'Refuerzo', 'L-4012', '2028-06-11'),
(36, 30, 8, '2026-05-30', '2 dosis',  'L-4013', '2028-05-30'),
(38, 32, 1, '2026-05-18', '1 dosis',  'L-4014', '2027-05-18'),
(40, 34, 3, '2026-05-06', 'Refuerzo', 'L-4015', '2026-11-06'),
(42, 35, 5, '2026-04-24', '2 dosis',  'L-4016', '2028-04-24'),
(44, 37, 7, '2026-04-12', '1 dosis',  'L-4017', '2027-04-12'),
(46, 38, 9, '2026-03-31', 'Refuerzo', 'L-4018', '2027-03-31'),
(48, 39, 1, '2026-03-19', '2 dosis',  'L-4019', '2026-09-19'),
(50, 40, 3, '2026-03-07', '1 dosis',  'L-4020', '2027-03-07'),
(52, 31, 5, '2026-02-03', 'Refuerzo', 'L-4021', '2027-02-03'),
( 2,  1, 7, '2026-11-15', '1 dosis',  'L-4022', '2027-11-15'),
( 4,  3, 9, '2026-11-01', '2 dosis',  'L-4023', '2027-05-01'),
( 6,  4, 2, '2026-10-20', 'Refuerzo', 'L-4024', '2027-10-20'),
( 8,  5, 4, '2026-10-08', '1 dosis',  'L-4025', '2028-10-08'),
(10,  7, 6, '2026-09-26', '2 dosis',  'L-4026', '2027-09-26'),
(12,  9, 8, '2026-11-18', 'Refuerzo', 'L-4027', '2027-05-18'),
(14, 11, 1, '2026-11-05', '1 dosis',  'L-4028', '2028-11-05'),
(16, 15, 3, '2026-10-24', '2 dosis',  'L-4029', '2027-04-24'),
(18, 16, 5, '2026-10-12', 'Refuerzo', 'L-4030', '2027-10-12');
GO
-- ---------- ConsultasVeterinarias (50 registros) ----------
INSERT INTO ConsultasVeterinarias (IdAnimal, IdVeterinario, FechaConsulta, Motivo, Diagnostico, Tratamiento, PesoKg, ProximaConsulta) VALUES
(12, 3, '2026-11-08T08:30:00', 'Cojera', 'Esguince leve', 'Reposo y antiinflamatorio', 11.10, '2026-11-23'),
(14, 5, '2026-11-02T09:00:00', 'Vomito y diarrea', 'Gastroenteritis leve', 'Dieta blanda e hidratacion', 2.70, '2026-11-18'),
(16, 7, '2026-10-27T09:30:00', 'Revision de ingreso', 'Sin hallazgos', 'Vitaminas', 28.30, NULL),
(18, 9, '2026-10-21T10:00:00', 'Control de peso', 'Peso adecuado', 'Ajuste de alimentacion', 4.40, '2026-11-08'),
(20, 1, '2026-10-15T10:30:00', 'Problema en la piel', 'Dermatitis alergica', 'Shampoo medicado y antihistaminico', 7.50, '2026-11-03'),
(22, 2, '2026-10-09T11:00:00', 'Herida superficial', 'Herida sin infeccion', 'Limpieza y antibiotico topico', 6.10, NULL),
(24, 4, '2026-10-03T11:30:00', 'Desparasitacion', 'Parasitos intestinales', 'Antiparasitario oral', 17.70, '2026-10-24'),
(26, 6, '2026-09-27T12:00:00', 'Seguimiento postoperatorio', 'Recuperacion favorable', 'Curaciones y reposo', 3.30, '2026-10-19'),
(28, 8, '2026-09-21T12:30:00', 'Revision dental', 'Sarro dental leve', 'Limpieza dental', 34.90, NULL),
(30, 3, '2026-09-15T13:00:00', 'Revision general', 'Sin hallazgos', 'Ninguno', 5.00, '2026-10-09'),
(32, 5, '2026-09-09T13:30:00', 'Cojera', 'Esguince leve', 'Reposo y antiinflamatorio', 4.10, '2026-10-04'),
(34, 7, '2026-09-03T14:00:00', 'Vomito y diarrea', 'Gastroenteritis leve', 'Dieta blanda e hidratacion', 6.70, NULL),
(36, 9, '2026-08-28T14:30:00', 'Revision de ingreso', 'Sin hallazgos', 'Vitaminas', 23.30, '2026-09-24'),
(38, 1, '2026-08-22T15:00:00', 'Control de peso', 'Peso adecuado', 'Ajuste de alimentacion', 3.90, '2026-09-19'),
(40, 2, '2026-08-16T15:30:00', 'Problema en la piel', 'Dermatitis alergica', 'Shampoo medicado y antihistaminico', 40.50, NULL),
(42, 4, '2026-08-10T16:00:00', 'Herida superficial', 'Herida sin infeccion', 'Limpieza y antibiotico topico', 4.10, '2026-09-09'),
(44, 6, '2026-08-04T16:30:00', 'Desparasitacion', 'Parasitos intestinales', 'Antiparasitario oral', 10.70, '2026-09-04'),
(46, 8, '2026-07-29T17:00:00', 'Seguimiento postoperatorio', 'Recuperacion favorable', 'Curaciones y reposo', 7.30, NULL),
(48, 3, '2026-07-23T17:30:00', 'Revision dental', 'Sarro dental leve', 'Limpieza dental', 15.90, '2026-08-25'),
(50, 5, '2026-06-27T08:00:00', 'Revision general', 'Sin hallazgos', 'Ninguno', 3.00, '2026-07-31'),
(52, 7, '2026-06-21T08:30:00', 'Cojera', 'Esguince leve', 'Reposo y antiinflamatorio', 30.10, NULL),
(2, 9, '2026-06-15T09:00:00', 'Vomito y diarrea', 'Gastroenteritis leve', 'Dieta blanda e hidratacion', 4.70, '2026-07-21'),
(4, 1, '2026-06-09T09:30:00', 'Revision de ingreso', 'Sin hallazgos', 'Vitaminas', 7.30, '2026-07-16'),
(6, 2, '2026-06-03T10:00:00', 'Control de peso', 'Peso adecuado', 'Ajuste de alimentacion', 7.90, NULL),
(8, 4, '2026-05-28T10:30:00', 'Problema en la piel', 'Dermatitis alergica', 'Shampoo medicado y antihistaminico', 21.50, '2026-07-06'),
(10, 6, '2026-05-22T11:00:00', 'Herida superficial', 'Herida sin infeccion', 'Limpieza y antibiotico topico', 3.60, '2026-07-01'),
(12, 8, '2026-05-16T11:30:00', 'Desparasitacion', 'Parasitos intestinales', 'Antiparasitario oral', 36.70, NULL),
(14, 3, '2026-05-10T12:00:00', 'Seguimiento postoperatorio', 'Recuperacion favorable', 'Curaciones y reposo', 5.30, '2026-06-21'),
(16, 5, '2026-05-04T12:30:00', 'Revision dental', 'Sarro dental leve', 'Limpieza dental', 4.90, '2026-06-16'),
(18, 7, '2026-04-28T13:00:00', 'Revision general', 'Sin hallazgos', 'Ninguno', 6.00, NULL);
GO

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