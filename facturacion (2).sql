-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Servidor: localhost
-- Tiempo de generación: 22-07-2024 a las 19:10:55
-- Versión del servidor: 10.4.32-MariaDB
-- Versión de PHP: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Base de datos: `facturacion`
--

DELIMITER $$
--
-- Procedimientos
--
CREATE DEFINER=`root`@`localhost` PROCEDURE `actualizar_precio_producto` (`n_cantidad` INT, `n_precio` DECIMAL(10,2), `codigo` INT)   BEGIN
     DECLARE nueva_existencia int;
     DECLARE nuevo_total decimal(10,2);
     DECLARE nuevo_precio decimal(10,2);
     
     DECLARE cant_actual int;
     DECLARE pre_actual decimal(10,2);
     
     DECLARE actual_existencia int;
     DECLARE actual_precio decimal(10,2);
     
     SELECT precio,existencia INTO actual_precio,actual_existencia FROM producto WHERE codproducto = codigo;
     SET nueva_existencia = actual_existencia + n_cantidad;
     SET nuevo_total = (actual_existencia * actual_precio) + (n_cantidad * n_precio);
     SET nuevo_precio = nuevo_total / nueva_existencia;
     
     UPDATE producto SET existencia = nueva_existencia, precio = nuevo_precio WHERE codproducto = codigo;
     SELECT nueva_existencia,nuevo_precio;
     
     END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `add_detalle_temp` (`codigo` INT, `cantidad` INT, `token_user` VARCHAR(50))   BEGIN 
            DECLARE precio_actual DECIMAL(10,2);
            SELECT precio INTO precio_actual FROM producto WHERE codproducto = codigo;
            INSERT INTO detalle_temp(token_user,codproducto,cantidad,precio_venta) VALUES(token_user,codigo,cantidad,precio_actual);
            SELECT tmp.correlativo, tmp.codproducto,p.descripcion,tmp.cantidad,tmp.precio_venta FROM detalle_temp tmp INNER JOIN producto p
            ON tmp.codproducto = p.codproducto
            WHERE tmp.token_user = token_user;
         END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `anular_factura` (`no_factura` INT)   BEGIN
    DECLARE existe_factura INT;
    DECLARE registros INT;
    DECLARE a INT;
    
    DECLARE cod_producto INT;
    DECLARE cant_producto INT;
    DECLARE existencia_actual INT;
    DECLARE nueva_existencia INT;
    
    -- Verificar si la factura existe y está activa (estatus = 1)
    SET existe_factura = (SELECT COUNT(*) FROM factura WHERE nofactura = no_factura AND estatus = 1);
    
    IF existe_factura > 0 THEN 
        -- Crear tabla temporal para almacenar los productos de la factura
        CREATE TEMPORARY TABLE tbl_tmp (
            id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
            cod_prod BIGINT,
            cant_prod INT
        );
        
        SET a = 1;
        -- Obtener el número de registros en detallefactura para la factura dada
        SET registros = (SELECT COUNT(*) FROM detallefactura WHERE nofactura = no_factura);
        
        IF registros > 0 THEN
            -- Insertar los productos de la factura en la tabla temporal
            INSERT INTO tbl_tmp (cod_prod, cant_prod)
            SELECT codproducto, cantidad FROM detallefactura WHERE nofactura = no_factura;
            
            -- Actualizar la existencia de los productos
            WHILE a <= registros DO
                SELECT cod_prod, cant_prod INTO cod_producto, cant_producto
                FROM tbl_tmp WHERE id = a;
                
                SELECT existencia INTO existencia_actual
                FROM producto WHERE codproducto = cod_producto;
                
                SET nueva_existencia = existencia_actual + cant_producto;
                UPDATE producto SET existencia = nueva_existencia WHERE codproducto = cod_producto;
                
                SET a = a + 1;
            END WHILE;
            
            -- Actualizar el estatus de la factura a anulada (estatus = 2)
            UPDATE factura SET estatus = 2 WHERE nofactura = no_factura;
            
            -- Eliminar la tabla temporal
            DROP TEMPORARY TABLE tbl_tmp;
            
            -- Seleccionar la factura anulada
            SELECT * FROM factura WHERE nofactura = no_factura;
        END IF;
    ELSE
        -- Si la factura no existe o no está activa, devolver un resultado vacío
        SELECT 0 AS factura;
    END IF;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `dataDashboard` ()   BEGIN 
    DECLARE usuarios INT;
    DECLARE clientes INT;
    DECLARE proveedores INT;
    DECLARE productos INT;
    DECLARE ventas INT;
   
    SELECT COUNT(*) INTO usuarios FROM usuario WHERE estatus != 10;
    SELECT COUNT(*) INTO clientes FROM cliente WHERE estatus != 10;
    SELECT COUNT(*) INTO proveedores FROM proveedor WHERE estatus != 10;
    SELECT COUNT(*) INTO productos FROM producto;
    SELECT COUNT(*) INTO ventas FROM factura WHERE estatus != 10;
   
    SELECT usuarios, clientes, proveedores, productos, ventas;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `del_detalle_temp` (`id_detalle` INT, `token` VARCHAR(50))   BEGIN 
        DELETE FROM detalle_temp WHERE correlativo = id_detalle;
        
        SELECT tmp.correlativo, tmp.codproducto,p.descripcion,tmp.cantidad,tmp.precio_venta FROM detalle_temp tmp 
        INNER JOIN producto p
        ON tmp.codproducto = p.codproducto
        WHERE tmp.token_user = token;
    END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `procesar_venta` (`cod_usuario` INT, `cod_cliente` INT, `token` VARCHAR(50))   BEGIN
    DECLARE factura INT;
    DECLARE registros INT;
    DECLARE total DECIMAL(10,2);
    DECLARE nueva_existencia INT;
    DECLARE existencia_actual INT;
    DECLARE tmp_cod_producto INT;
    DECLARE tmp_cant_producto INT;
    DECLARE a INT;
    SET a = 1;

    CREATE TEMPORARY TABLE tbl_tmp_tokenuser (
        id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
        cod_prod BIGINT,
        cant_prod INT
    );

    SET registros = (SELECT COUNT(*) FROM detalle_temp WHERE token_user = token);

    IF registros > 0 THEN
        INSERT INTO tbl_tmp_tokenuser (cod_prod, cant_prod) 
        SELECT codproducto, cantidad FROM detalle_temp WHERE token_user = token;
        
        INSERT INTO factura (usuario, codcliente) VALUES (cod_usuario, cod_cliente);
        SET factura = LAST_INSERT_ID();
        
        INSERT INTO detallefactura (nofactura, codproducto, cantidad, precio_venta) 
        SELECT factura, codproducto, cantidad, precio_venta FROM detalle_temp WHERE token_user = token;
        
        WHILE a <= registros DO
            SELECT cod_prod, cant_prod INTO tmp_cod_producto, tmp_cant_producto 
            FROM tbl_tmp_tokenuser WHERE id = a;
            
            SELECT existencia INTO existencia_actual 
            FROM producto WHERE codproducto = tmp_cod_producto;
            
            SET nueva_existencia = existencia_actual - tmp_cant_producto;
            UPDATE producto SET existencia = nueva_existencia WHERE codproducto = tmp_cod_producto;
            
            SET a = a + 1;
        END WHILE;
        
        SET total = (SELECT SUM(cantidad * precio_venta) FROM detalle_temp WHERE token_user = token);
        UPDATE factura SET totalfactura = total WHERE nofactura = factura;
        
        DELETE FROM detalle_temp WHERE token_user = token;
        DROP TEMPORARY TABLE tbl_tmp_tokenuser;
        
        SELECT * FROM factura WHERE nofactura = factura;
    ELSE
        SELECT 0;
    END IF;
END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `cliente`
--

CREATE TABLE `cliente` (
  `idcliente` int(11) NOT NULL,
  `nit` int(11) DEFAULT NULL,
  `nombre` varchar(80) DEFAULT NULL,
  `telefono` int(11) DEFAULT NULL,
  `direccion` text DEFAULT NULL,
  `date_add` datetime NOT NULL DEFAULT current_timestamp(),
  `usuario_id` int(11) NOT NULL,
  `estatus` int(11) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

--
-- Volcado de datos para la tabla `cliente`
--

INSERT INTO `cliente` (`idcliente`, `nit`, `nombre`, `telefono`, `direccion`, `date_add`, `usuario_id`, `estatus`) VALUES
(1, 101011, 'Rosa Socualya', 1234456, 'Palian Huancayo', '2024-05-27 15:44:12', 2, 1),
(2, 939393, 'Carlos', 99999, 'san martin', '2024-05-27 15:48:24', 2, 1),
(3, 707070, 'Rios ', 1111, 'Palian Huancayo', '2024-05-27 23:01:00', 2, 1),
(4, 78232373, 'Sofia Buendia', 99334374, 'Chila ', '2024-07-03 22:28:55', 2, 1);

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `configuracion`
--

CREATE TABLE `configuracion` (
  `id` bigint(20) NOT NULL,
  `nit` varchar(20) NOT NULL,
  `nombre` varchar(100) NOT NULL,
  `razon_social` varchar(100) NOT NULL,
  `telefono` bigint(20) NOT NULL,
  `email` varchar(200) NOT NULL,
  `direccion` text NOT NULL,
  `iva` decimal(10,2) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Volcado de datos para la tabla `configuracion`
--

INSERT INTO `configuracion` (`id`, `nit`, `nombre`, `razon_social`, `telefono`, `email`, `direccion`, `iva`) VALUES
(1, '20202020', 'BOTICA HEALTHY', '', 98374754, 'ejeje@gmail.com', 'Huancayo - Peru', 12.00);

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `detallefactura`
--

CREATE TABLE `detallefactura` (
  `correlativo` bigint(11) NOT NULL,
  `nofactura` bigint(11) DEFAULT NULL,
  `codproducto` int(11) DEFAULT NULL,
  `cantidad` int(11) DEFAULT NULL,
  `precio_venta` decimal(10,2) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

--
-- Volcado de datos para la tabla `detallefactura`
--

INSERT INTO `detallefactura` (`correlativo`, `nofactura`, `codproducto`, `cantidad`, `precio_venta`) VALUES
(1, 1, 2, 2, 8766.67),
(2, 2, 7, 5, 2300.00),
(3, 2, 6, 5, 200.00),
(5, 3, 1, 2, 15.45),
(6, 3, 3, 5, 25.23),
(8, 4, 1, 10, 15.45),
(9, 5, 4, 1, 500.00),
(10, 6, 3, 2, 25.23),
(11, 7, 5, 1, 2000.00),
(12, 7, 6, 2, 200.00),
(13, 8, 4, 3, 500.00),
(14, 8, 6, 2, 200.00),
(16, 9, 4, 5, 500.00),
(17, 9, 3, 1, 25.23),
(19, 10, 8, 1, 12.00),
(20, 11, 4, 1, 500.00),
(21, 12, 4, 1, 500.00),
(22, 12, 4, 1, 500.00),
(23, 12, 4, 1, 500.00),
(24, 13, 6, 2, 200.00),
(25, 13, 3, 1, 25.23),
(26, 14, 5, 1, 1994.74),
(27, 15, 1, 50, 15.45),
(28, 16, 5, 3, 4.40);

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `detalle_temp`
--

CREATE TABLE `detalle_temp` (
  `correlativo` int(11) NOT NULL,
  `token_user` varchar(50) NOT NULL,
  `codproducto` int(11) NOT NULL,
  `cantidad` int(11) NOT NULL,
  `precio_venta` decimal(10,2) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

--
-- Volcado de datos para la tabla `detalle_temp`
--

INSERT INTO `detalle_temp` (`correlativo`, `token_user`, `codproducto`, `cantidad`, `precio_venta`) VALUES
(40, 'eccbc87e4b5ce2fe28308fd9f2a7baf3', 6, 1, 40.30);

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `entradas`
--

CREATE TABLE `entradas` (
  `correlativo` int(11) NOT NULL,
  `codproducto` int(11) NOT NULL,
  `fecha` datetime NOT NULL DEFAULT current_timestamp(),
  `cantidad` int(11) NOT NULL,
  `precio` decimal(10,2) NOT NULL,
  `usuario_id` int(11) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

--
-- Volcado de datos para la tabla `entradas`
--

INSERT INTO `entradas` (`correlativo`, `codproducto`, `fecha`, `cantidad`, `precio`, `usuario_id`) VALUES
(1, 6, '2024-05-27 17:05:09', 5, 200.00, 2),
(2, 7, '2024-05-27 17:07:52', 25, 2300.00, 2),
(3, 1, '2024-05-27 22:29:37', 10, 1200.00, 2),
(4, 3, '2024-05-27 22:30:24', 60, 5.00, 2),
(5, 1, '2024-05-27 22:31:38', 1250, 4.00, 2),
(6, 1, '2024-05-27 22:32:22', 1, 1299.00, 2),
(7, 2, '2024-05-27 22:32:47', 5, 1300.00, 2),
(8, 6, '2024-05-28 17:12:18', 10, 200.00, 2),
(9, 8, '2024-07-02 15:41:13', 120, 12.00, 2),
(10, 9, '2024-07-03 22:22:50', 10, 10.00, 2),
(11, 12, '2024-07-04 15:35:03', 0, 0.00, 0),
(12, 10, '2024-07-04 15:35:03', 2, 29.41, 1),
(13, 11, '2024-07-04 15:35:03', 74, 15.61, 2),
(14, 12, '2024-07-04 15:35:03', 70, 38.50, 2),
(15, 13, '2024-07-04 15:35:03', 82, 39.10, 2),
(16, 14, '2024-07-04 15:35:03', 29, 36.66, 2),
(17, 15, '2024-07-04 15:35:03', 90, 63.68, 2),
(18, 16, '2024-07-04 15:35:03', 16, 62.66, 2),
(19, 17, '2024-07-04 15:35:03', 90, 89.13, 2),
(20, 18, '2024-07-04 15:35:03', 98, 33.17, 2),
(21, 19, '2024-07-04 15:35:03', 90, 11.09, 2),
(22, 20, '2024-07-04 15:35:03', 13, 11.54, 2),
(23, 21, '2024-07-04 15:35:03', 88, 56.77, 2),
(24, 22, '2024-07-04 15:35:03', 51, 70.37, 2),
(25, 23, '2024-07-04 15:35:03', 21, 69.49, 2),
(26, 24, '2024-07-04 15:35:03', 12, 82.95, 2),
(27, 25, '2024-07-04 15:35:03', 47, 52.94, 2),
(28, 26, '2024-07-04 15:35:03', 66, 27.86, 2),
(29, 27, '2024-07-04 15:35:03', 93, 89.96, 2),
(30, 28, '2024-07-04 15:35:03', 35, 52.57, 2),
(31, 29, '2024-07-04 15:35:03', 93, 34.86, 3),
(32, 30, '2024-07-04 15:35:03', 56, 36.27, 3),
(33, 31, '2024-07-04 15:35:03', 95, 46.02, 3),
(34, 32, '2024-07-04 15:35:03', 72, 27.60, 3),
(35, 33, '2024-07-04 15:35:03', 86, 71.81, 3),
(36, 34, '2024-07-04 15:35:03', 69, 44.58, 2),
(37, 35, '2024-07-04 15:35:03', 43, 90.95, 2),
(38, 36, '2024-07-04 15:35:03', 40, 76.53, 2),
(39, 37, '2024-07-04 15:35:03', 96, 87.79, 2),
(40, 38, '2024-07-04 15:35:03', 79, 26.85, 2),
(41, 39, '2024-07-04 15:35:03', 33, 51.84, 2),
(42, 40, '2024-07-04 15:35:03', 45, 82.53, 2),
(43, 41, '2024-07-04 15:35:03', 49, 53.83, 2),
(44, 42, '2024-07-04 15:35:03', 46, 45.27, 2),
(45, 43, '2024-07-04 15:35:03', 86, 91.39, 2),
(46, 44, '2024-07-04 15:35:03', 92, 50.36, 2),
(47, 45, '2024-07-04 15:35:03', 9, 10.43, 2),
(48, 46, '2024-07-04 15:35:03', 25, 95.37, 2),
(49, 47, '2024-07-04 15:35:03', 54, 54.11, 2),
(50, 48, '2024-07-04 15:35:03', 5, 17.90, 2),
(51, 49, '2024-07-04 15:35:03', 82, 58.47, 2),
(52, 4, '2024-07-04 15:47:34', 20, 500.00, 2),
(53, 6, '2024-07-04 15:56:49', 10, 1200.00, 2),
(54, 5, '2024-07-04 16:27:56', 10, 1990.00, 2),
(55, 2, '2024-07-04 19:48:41', 20, 20.00, 2);

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `factura`
--

CREATE TABLE `factura` (
  `nofactura` bigint(11) NOT NULL,
  `fecha` datetime NOT NULL DEFAULT current_timestamp(),
  `usuario` int(11) DEFAULT NULL,
  `codcliente` int(11) DEFAULT NULL,
  `totalfactura` decimal(10,2) DEFAULT NULL,
  `estatus` int(11) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

--
-- Volcado de datos para la tabla `factura`
--

INSERT INTO `factura` (`nofactura`, `fecha`, `usuario`, `codcliente`, `totalfactura`, `estatus`) VALUES
(1, '2024-05-28 17:09:08', 2, 3, 17533.34, 2),
(2, '2024-05-28 17:11:03', 2, 3, 12500.00, 1),
(3, '2024-06-28 21:06:59', 2, 1, 157.05, 1),
(4, '2024-06-28 21:09:55', 2, 2, 154.50, 1),
(5, '2024-06-28 21:59:32', 3, 3, 500.00, 1),
(6, '2024-06-28 22:02:37', 2, 3, 50.46, 1),
(7, '2024-07-01 22:07:42', 2, 1, 2400.00, 1),
(8, '2024-07-02 15:48:55', 2, 1, 1900.00, 1),
(9, '2024-07-02 16:46:47', 2, 1, 2525.23, 1),
(10, '2024-07-02 16:48:44', 2, 2, 12.00, 1),
(11, '2024-07-02 16:51:36', 2, 2, 500.00, 1),
(12, '2024-07-02 17:02:02', 2, 1, 1500.00, 2),
(13, '2024-07-03 22:39:22', 2, 3, 425.23, 1),
(14, '2024-07-04 16:30:34', 2, 3, 1994.74, 1),
(15, '2024-07-04 16:46:53', 2, 4, 772.50, 1),
(16, '2024-07-04 19:50:00', 2, 1, 13.20, 1);

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `producto`
--

CREATE TABLE `producto` (
  `codproducto` int(11) NOT NULL,
  `descripcion` varchar(100) DEFAULT NULL,
  `proveedor` int(11) DEFAULT NULL,
  `precio` decimal(10,2) DEFAULT NULL,
  `existencia` int(11) DEFAULT NULL,
  `foto` text DEFAULT NULL,
  `date_add` datetime NOT NULL DEFAULT current_timestamp(),
  `usuario_id` int(11) NOT NULL,
  `estatus` int(11) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

--
-- Volcado de datos para la tabla `producto`
--

INSERT INTO `producto` (`codproducto`, `descripcion`, `proveedor`, `precio`, `existencia`, `foto`, `date_add`, `usuario_id`, `estatus`) VALUES
(1, 'Barra Limpiadora Cetaphil Piel Sensible', 2, 15.45, 1200, 'img_2c851a363787edead88eef8e7576c2ae.jpg', '2024-05-27 16:32:25', 2, 1),
(2, 'Cetaphil loción humectante Frasco 473 ML', 8, 58.14, 35, 'img_913e0836b57266252514348cb1ce93ac.jpg', '2024-05-27 16:33:09', 2, 1),
(3, 'Bepanthen Crema Regeneradora', 8, 19.26, 86, 'img_5ef308b8fd042432b1a3dc6c2ca51649.jpg', '2024-05-27 16:39:57', 2, 1),
(4, 'IMPRESORA LASET JET M924', 11, 500.00, 20, 'img_e9a2aca3cdecd3dba71961acf6232b33.jpg', '2024-05-27 16:42:58', 2, 0),
(5, 'Enterogermina Suspensión Oral', 3, 4.40, 15, 'img_db241e1970ac9a01a86568e29a3170e9.jpg', '2024-05-27 16:44:07', 2, 1),
(6, 'Enterogermina Plus 4000 millones (4 millardos)/5mL Suspensión Oral', 3, 40.30, 14, 'img_3edb92d0a0bea654984e8a008b324263.jpg', '2024-05-27 17:05:09', 2, 1),
(7, 'Crema Regeneradora Bepanthen', 2, 56.60, 20, 'img_33d5e4cef2c5d21de9c0e6252780b026.jpg', '2024-05-27 17:07:52', 2, 1),
(8, 'Clearblue Plus Test Embarazo', 6, 12.00, 119, 'img_producto.png', '2024-07-02 15:41:13', 2, 1),
(9, 'Paracetamol 500mg Tableta', 2, 10.00, 10, 'img_producto.png', '2024-07-03 22:22:50', 2, 1),
(10, 'Paracetamol ante gripal', 1, 29.41, 2, 'img_producto.png', '0000-00-00 00:00:00', 1, 1),
(11, 'Ibuprofeno', 1, 15.61, 74, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(12, 'Aspirina', 1, 38.50, 70, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(13, 'Amoxicilina', 1, 39.10, 82, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(14, 'Omeprazol', 1, 36.66, 29, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(15, 'Loratadina', 1, 63.68, 90, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(16, 'Azitromicina', 1, 62.66, 16, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(17, 'Vitamina C', 1, 89.13, 90, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(18, 'Vitamina D', 1, 33.17, 98, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(19, 'Hierro', 1, 11.09, 90, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(20, 'Calcio', 1, 11.54, 13, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(21, 'Magnesio', 1, 56.77, 88, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(22, 'Zinc', 2, 70.37, 51, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(23, 'Jarabe para la tos', 1, 69.49, 21, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(24, 'Antialergico', 1, 82.95, 12, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(25, 'Antiseptico', 1, 52.94, 47, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(26, 'Alcohol en gel', 1, 27.86, 66, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(27, 'Desinfectante', 1, 89.96, 93, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(28, 'Crema antibi?tica', 1, 52.57, 35, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(29, 'Crema antibiotica', 1, 34.86, 93, 'img_producto.png', '0000-00-00 00:00:00', 3, 1),
(30, 'Curitas', 1, 36.27, 56, 'img_producto.png', '0000-00-00 00:00:00', 3, 1),
(31, 'Vendas', 1, 46.02, 95, 'img_producto.png', '0000-00-00 00:00:00', 3, 1),
(32, 'Termometro', 1, 27.60, 72, 'img_producto.png', '0000-00-00 00:00:00', 3, 1),
(33, 'Tensiometro', 1, 71.81, 86, 'img_producto.png', '0000-00-00 00:00:00', 3, 1),
(34, 'Glucometro', 1, 44.58, 69, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(35, 'Insulina', 2, 90.95, 43, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(36, 'Nebulizador', 2, 76.53, 40, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(37, 'Inhalador', 2, 87.79, 96, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(38, 'Protector solar', 2, 26.85, 79, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(39, 'Repelente de insectos', 2, 51.84, 33, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(40, 'Suero oral', 2, 82.53, 45, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(41, 'Pastillas para el mareo', 2, 53.83, 49, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(42, 'Laxante', 2, 45.27, 46, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(43, 'Antidiarreico', 2, 91.39, 86, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(44, 'Antigripal', 2, 50.36, 92, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(45, 'Antiinflamatorio', 2, 10.43, 9, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(46, 'Gotas para los ojos', 2, 95.37, 25, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(47, 'Gotas para los oidos', 2, 54.11, 54, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(48, 'Proteina en polvo', 2, 17.90, 5, 'img_producto.png', '0000-00-00 00:00:00', 2, 1),
(49, 'Paracetamol', 2, 58.47, 82, 'img_producto.png', '0000-00-00 00:00:00', 2, 1);

--
-- Disparadores `producto`
--
DELIMITER $$
CREATE TRIGGER `entradas_A_I` AFTER INSERT ON `producto` FOR EACH ROW BEGIN 
       INSERT INTO entradas (codproducto,cantidad,precio,usuario_id)
       VALUES(new.codproducto,new.existencia,new.precio,new.usuario_id);
  END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `proveedor`
--

CREATE TABLE `proveedor` (
  `codproveedor` int(11) NOT NULL,
  `proveedor` varchar(100) DEFAULT NULL,
  `contacto` varchar(100) DEFAULT NULL,
  `telefono` bigint(11) DEFAULT NULL,
  `direccion` text DEFAULT NULL,
  `date_add` datetime NOT NULL DEFAULT current_timestamp(),
  `usuario_id` int(11) NOT NULL,
  `estatus` int(11) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

--
-- Volcado de datos para la tabla `proveedor`
--

INSERT INTO `proveedor` (`codproveedor`, `proveedor`, `contacto`, `telefono`, `direccion`, `date_add`, `usuario_id`, `estatus`) VALUES
(1, 'Panadol', 'Claudia Rosales', 789877889, 'Avenida las Americas', '2000-01-27 00:00:00', 0, 1),
(2, 'Bepanthen', 'Jorge Herrera', 5656565, 'Calzada Las Flores', '2000-01-27 00:00:00', 0, 1),
(3, 'Omega', 'Julio Estrada', 982877489, 'Avenida Elena Zona 4, Guatemala', '2000-01-27 00:00:00', 0, 1),
(4, 'Dell Compani', 'Roberto Estrada', 2147483647, 'Guatemala, Guatemala', '2000-01-27 00:00:00', 0, 1),
(5, 'Cetahpil', 'Elena Franco Morales', 564535676, '5ta. Avenida Zona 00 Ciudad', '2000-01-27 00:00:00', 0, 1),
(6, 'Accu-chek', 'Fernando Guerra', 78987678, 'Calzada La Paz, Guatemala', '2000-01-27 00:00:00', 0, 1),
(7, 'ACELTECSA S.A', 'Ruben PÃ©rez', 789879889, 'Colonia las Victorias', '2000-01-27 00:00:00', 0, 1),
(8, 'Vick', 'Julieta Contreras', 89476787, 'Antigua Guatemala', '2000-01-27 00:00:00', 0, 1),
(9, 'VAIO', 'Felix Arnoldo Rojas', 476378276, 'Avenida las Americas Zona 13', '2000-01-27 00:00:00', 0, 1),
(10, 'SUMAR', 'Oscar Maldonado', 788376787, 'Colonia San Jose, Zona 5 Guatemala', '2000-01-27 00:00:00', 0, 0),
(11, 'Entogermina', 'JIM PONCE', 2147483647, '5ta. calle zona 4 Guatemala', '2000-01-27 00:00:00', 0, 1),
(12, 'SYSTEMC', 'Rodrigo rogelio', 6543, 'uñas', '2000-01-27 00:00:00', 0, 0),
(13, 'SYSTEMC', 'Senor mollero', 8765, 'San carlos', '2000-01-27 00:00:00', 0, 0),
(14, 'Vick', 'Ejemplo Prueba', 87625333, 'Lima Peru', '2024-07-03 23:10:48', 2, 0);

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `rol`
--

CREATE TABLE `rol` (
  `idrol` int(11) NOT NULL,
  `rol` varchar(20) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

--
-- Volcado de datos para la tabla `rol`
--

INSERT INTO `rol` (`idrol`, `rol`) VALUES
(1, 'Administrador'),
(2, 'Supervisor'),
(3, 'Vendedor');

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `usuario`
--

CREATE TABLE `usuario` (
  `idusuario` int(11) NOT NULL,
  `nombre` varchar(50) DEFAULT NULL,
  `correo` varchar(100) DEFAULT NULL,
  `usuario` varchar(15) DEFAULT NULL,
  `clave` varchar(100) DEFAULT NULL,
  `rol` int(11) DEFAULT NULL,
  `estatus` int(11) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

--
-- Volcado de datos para la tabla `usuario`
--

INSERT INTO `usuario` (`idusuario`, `nombre`, `correo`, `usuario`, `clave`, `rol`, `estatus`) VALUES
(2, 'Cornejo Herrera', 'sistemasa1cornejo@gmail.com', 'roger07', '827ccb0eea8a706c4c34a16891f84e7b', 1, 1),
(3, 'Palian', 'ejemplo@gmail.com', 'joel', '827ccb0eea8a706c4c34a16891f84e7b', 3, 1),
(4, 'wilder', 'joel@gmail.com', 'wilder', '202cb962ac59075b964b07152d234b70', 3, 1),
(5, 'Brando ', 'brandoC01@gmail.com', 'Brando', 'b0baee9d279d34fa1dfd71aadb908c3f', 3, 1),
(6, 'Jim Veli', 'JimVeli12@gmail.com', 'Veli', '827ccb0eea8a706c4c34a16891f84e7b', 2, 1),
(7, 'Karen Liz', 'karenLiz01@gmail.com', 'Liz', 'b0baee9d279d34fa1dfd71aadb908c3f', 3, 1),
(8, 'franb', 'fhgfh@gmail.com', 'rr', '827ccb0eea8a706c4c34a16891f84e7b', 2, 1);

--
-- Índices para tablas volcadas
--

--
-- Indices de la tabla `cliente`
--
ALTER TABLE `cliente`
  ADD PRIMARY KEY (`idcliente`),
  ADD KEY `usuario_id` (`usuario_id`);

--
-- Indices de la tabla `configuracion`
--
ALTER TABLE `configuracion`
  ADD PRIMARY KEY (`id`);

--
-- Indices de la tabla `detallefactura`
--
ALTER TABLE `detallefactura`
  ADD PRIMARY KEY (`correlativo`),
  ADD KEY `codproducto` (`codproducto`),
  ADD KEY `nofactura` (`nofactura`);

--
-- Indices de la tabla `detalle_temp`
--
ALTER TABLE `detalle_temp`
  ADD PRIMARY KEY (`correlativo`),
  ADD KEY `nofactura` (`token_user`),
  ADD KEY `codproducto` (`codproducto`);

--
-- Indices de la tabla `entradas`
--
ALTER TABLE `entradas`
  ADD PRIMARY KEY (`correlativo`),
  ADD KEY `codproducto` (`codproducto`),
  ADD KEY `usuario_id` (`usuario_id`);

--
-- Indices de la tabla `factura`
--
ALTER TABLE `factura`
  ADD PRIMARY KEY (`nofactura`),
  ADD KEY `usuario` (`usuario`),
  ADD KEY `codcliente` (`codcliente`);

--
-- Indices de la tabla `producto`
--
ALTER TABLE `producto`
  ADD PRIMARY KEY (`codproducto`),
  ADD KEY `proveedor` (`proveedor`),
  ADD KEY `usuario_id` (`usuario_id`);

--
-- Indices de la tabla `proveedor`
--
ALTER TABLE `proveedor`
  ADD PRIMARY KEY (`codproveedor`),
  ADD KEY `usuario_id` (`usuario_id`);

--
-- Indices de la tabla `rol`
--
ALTER TABLE `rol`
  ADD PRIMARY KEY (`idrol`);

--
-- Indices de la tabla `usuario`
--
ALTER TABLE `usuario`
  ADD PRIMARY KEY (`idusuario`),
  ADD KEY `rol` (`rol`);

--
-- AUTO_INCREMENT de las tablas volcadas
--

--
-- AUTO_INCREMENT de la tabla `cliente`
--
ALTER TABLE `cliente`
  MODIFY `idcliente` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT de la tabla `configuracion`
--
ALTER TABLE `configuracion`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT de la tabla `detallefactura`
--
ALTER TABLE `detallefactura`
  MODIFY `correlativo` bigint(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=29;

--
-- AUTO_INCREMENT de la tabla `detalle_temp`
--
ALTER TABLE `detalle_temp`
  MODIFY `correlativo` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=41;

--
-- AUTO_INCREMENT de la tabla `entradas`
--
ALTER TABLE `entradas`
  MODIFY `correlativo` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=56;

--
-- AUTO_INCREMENT de la tabla `factura`
--
ALTER TABLE `factura`
  MODIFY `nofactura` bigint(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=17;

--
-- AUTO_INCREMENT de la tabla `producto`
--
ALTER TABLE `producto`
  MODIFY `codproducto` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=50;

--
-- AUTO_INCREMENT de la tabla `proveedor`
--
ALTER TABLE `proveedor`
  MODIFY `codproveedor` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=15;

--
-- AUTO_INCREMENT de la tabla `rol`
--
ALTER TABLE `rol`
  MODIFY `idrol` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT de la tabla `usuario`
--
ALTER TABLE `usuario`
  MODIFY `idusuario` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=9;

--
-- Restricciones para tablas volcadas
--

--
-- Filtros para la tabla `cliente`
--
ALTER TABLE `cliente`
  ADD CONSTRAINT `cliente_ibfk_1` FOREIGN KEY (`usuario_id`) REFERENCES `usuario` (`idusuario`) ON DELETE CASCADE ON UPDATE CASCADE;

--
-- Filtros para la tabla `detallefactura`
--
ALTER TABLE `detallefactura`
  ADD CONSTRAINT `detallefactura_ibfk_1` FOREIGN KEY (`nofactura`) REFERENCES `factura` (`nofactura`) ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `detallefactura_ibfk_2` FOREIGN KEY (`codproducto`) REFERENCES `producto` (`codproducto`) ON DELETE CASCADE ON UPDATE CASCADE;

--
-- Filtros para la tabla `detalle_temp`
--
ALTER TABLE `detalle_temp`
  ADD CONSTRAINT `detalle_temp_ibfk_2` FOREIGN KEY (`codproducto`) REFERENCES `producto` (`codproducto`) ON DELETE CASCADE ON UPDATE CASCADE;

--
-- Filtros para la tabla `entradas`
--
ALTER TABLE `entradas`
  ADD CONSTRAINT `entradas_ibfk_1` FOREIGN KEY (`codproducto`) REFERENCES `producto` (`codproducto`) ON DELETE CASCADE ON UPDATE CASCADE;

--
-- Filtros para la tabla `factura`
--
ALTER TABLE `factura`
  ADD CONSTRAINT `factura_ibfk_1` FOREIGN KEY (`usuario`) REFERENCES `usuario` (`idusuario`) ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `factura_ibfk_2` FOREIGN KEY (`codcliente`) REFERENCES `cliente` (`idcliente`) ON DELETE CASCADE ON UPDATE CASCADE;

--
-- Filtros para la tabla `producto`
--
ALTER TABLE `producto`
  ADD CONSTRAINT `producto_ibfk_1` FOREIGN KEY (`proveedor`) REFERENCES `proveedor` (`codproveedor`) ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `producto_ibfk_2` FOREIGN KEY (`usuario_id`) REFERENCES `usuario` (`idusuario`) ON DELETE CASCADE ON UPDATE CASCADE;

--
-- Filtros para la tabla `usuario`
--
ALTER TABLE `usuario`
  ADD CONSTRAINT `usuario_ibfk_1` FOREIGN KEY (`rol`) REFERENCES `rol` (`idrol`) ON DELETE CASCADE ON UPDATE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
