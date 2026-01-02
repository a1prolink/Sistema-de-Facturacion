<?php
include '../conexion.php';
session_start();

$action = $_GET['action'];

if ($action == 'gananciaDia') {
    $query = "SELECT SUM(df.precio_venta * df.cantidad) as ganancia
              FROM factura f
              JOIN detallefactura df ON f.nofactura = df.nofactura
              WHERE DATE(f.fecha) = CURDATE()";
} elseif ($action == 'gananciaSemana') {
    $query = "SELECT YEARWEEK(f.fecha) as semana, SUM(df.precio_venta * df.cantidad) as ganancia
              FROM factura f
              JOIN detallefactura df ON f.nofactura = df.nofactura
              GROUP BY YEARWEEK(f.fecha)
              ORDER BY YEARWEEK(f.fecha)";
} elseif ($action == 'gananciaMes') {
    $query = "SELECT DATE_FORMAT(f.fecha, '%Y-%m') as mes, SUM(df.precio_venta * df.cantidad) as ganancia
              FROM factura f
              JOIN detallefactura df ON f.nofactura = df.nofactura
              GROUP BY DATE_FORMAT(f.fecha, '%Y-%m')
              ORDER BY DATE_FORMAT(f.fecha, '%Y-%m')";
} elseif ($action == 'gananciaPorFecha') {
    $start = $_GET['start'];
    $end = $_GET['end'];
    $query = "SELECT DATE(f.fecha) as fecha, SUM(df.precio_venta * df.cantidad) as ganancia
              FROM factura f
              JOIN detallefactura df ON f.nofactura = df.nofactura
              WHERE DATE(f.fecha) BETWEEN '$start' AND '$end'
              GROUP BY DATE(f.fecha)
              ORDER BY DATE(f.fecha)";
} elseif ($action == 'productoMasVendido') {
    $query = "SELECT p.descripcion as nombre, SUM(df.cantidad) as cantidad_vendida
          FROM detallefactura df
          JOIN producto p ON df.codproducto = p.codproducto
          GROUP BY p.codproducto
          ORDER BY cantidad_vendida DESC
          LIMIT 1";

} elseif ($action == 'productoMenosVendido') {
    $query = "SELECT p.descripcion as nombre, SUM(df.cantidad) as cantidad_vendida
          FROM detallefactura df
          JOIN producto p ON df.codproducto = p.codproducto
          GROUP BY p.codproducto
          ORDER BY cantidad_vendida ASC
          LIMIT 1";
}

$result = mysqli_query($conection, $query);

if (!$result) {
    die('Error en la consulta: ' . mysqli_error($conection));
}

$data = mysqli_fetch_all($result, MYSQLI_ASSOC);
echo json_encode($data);
?>
