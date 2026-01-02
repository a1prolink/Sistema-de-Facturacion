<?php
session_start();
if ($_SESSION['rol'] != 1 and $_SESSION['rol'] != 2)
{
	header("location: ./");
}
include "../conexion.php";
if (!empty($_POST))
{
	$alert = '';
	if(empty($_POST['Proveedor']) || empty($_POST['contacto']) || empty($_POST['teléfono']) || empty($_POST['direccion'])) {
    $alert = '<p class="msg_error">Todos los campos son obligatorios.</p>';
} else {
    $Proveedor = $_POST['Proveedor'];
    $contacto = $_POST['contacto'];
    $télefono = $_POST['teléfono'];
    $direccion = $_POST['direccion'];
    $usuario_id = $_SESSION['idUser'];

    $query_insert = mysqli_query($conection,"INSERT INTO proveedor(Proveedor,contacto,telefono,direccion,usuario_id) VALUES('$Proveedor','$contacto','$télefono','$direccion','$usuario_id')");
    if ($query_insert) {
        $alert = '<p class="msg_save">Proveedor guardado correctamente.</p>';
    } else {
        $alert = '<p class="msg_save">Error al crear el Proveedor.</p>';
    }
}
mysqli_close($conection);

    }

 ?>
<!DOCTYPE html>
<html lang="en">
<head>
	<meta charset="UTF-8">
	<?php include "includes/scripts.php";?>
	<title>Registro de Proveedor</title>
</head>
<body>
    <?php include "includes/header.php";?>
	<section id="container">

		<div class="form_register">
        <h1><i class="far fa-building"></i> Registro de Proveedor</h1>
		<hr>
		<div class="alert"><?php echo isset($alert) ? $alert : ''; ?></div>
		<form action="" method="post">
			    <label for="Proveedor">Proveedor</label>
			    <input type="text" name="Proveedor" id="Proveedor" placeholder="Nombre del Proveedor">
			    <label for="contacto">Contacto</label>
			    <input type="text" name="contacto" id="contacto" placeholder="Nombre Completo del contacto">
			    <label for="teléfono">Teléfono</label>
			    <input type="number" name="teléfono" id="teléfono" placeholder="teléfono">
			    <label for="direccion">Dirección</label>
			    <input type="text" name="direccion" id="direccion" placeholder="Direccion">
			    <button type="submit" class="btn_save"><i class="far fa-save fa-lg"></i> Guardar Proveedor</button>
         </form>
		</div>
	</section>
    <?php include "includes/footer.php";?>
</body>
</html>