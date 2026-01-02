<?php
session_start();
include "../conexion.php";
if (!empty($_POST))
{
	$alert = '';
	if(empty($_POST['nombre']) || empty($_POST['teléfono']) || empty($_POST['direccion']))
	{
       $alert = '<p class ="msg_error">Todos los campos son obligatorios.</p>';
	}else{
	   $nit        = $_POST['nit'];
	   $nombre     = $_POST['nombre'];
	   $télefono   = $_POST['teléfono'];
	   $direccion  =  $_POST['direccion'];
       $usuario_id = $_SESSION['idUser'];

        $result = 0;

        if(is_numeric($nit) and $nit !=0)
        {
            $query = mysqli_query($conection,"SELECT * FROM cliente WHERE nit = '$nit'");
            $result = mysqli_fetch_array($query);
        }
        if ($result > 0) {
                $alert = '<p class ="msg_error">El numero de NIT ya existe.</p>';
        }else{
            $query_insert = mysqli_query($conection,"INSERT INTO cliente(nit,nombre,telefono,direccion,usuario_id) VALUES('$nit','$nombre','$télefono','$direccion','$usuario_id')");

             if ($query_insert) {
        		$alert = '<p class ="msg_save">Cliente creado con exito.</p>';
        	}else{
                $alert = '<p class ="msg_save">Error al crear el Cliente.</p>';
        	}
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
	<title>Registro de Clientes</title>
</head>
<body>
    <?php include "includes/header.php";?>
	<section id="container">

		<div class="form_register">
        <h1><i class="fas fa-user-plus"></i> Registro de Clientes</h1>
		<hr>
		<div class="alert"><?php echo isset($alert) ? $alert : ''; ?></div>
		<form action="" method="post">
			    <label for="nit">DNI</label>
			    <input type="number" name="nit" id="nit" placeholder="Numero de DNI">
			    <label for="nombre">Nombre</label>
			    <input type="text" name="nombre" id="nombre" placeholder="Nombre Completo">
			    <label for="teléfono">Teléfono</label>
			    <input type="number" name="teléfono" id="teléfono" placeholder="teléfono">
			    <label for="direccion">Dirección</label>
			    <input type="text" name="direccion" id="direccion" placeholder="direccion">
			    <button type="submit" class="btn_save"><i class="far fa-save fa-lg"></i> Crear Cliente</button>
         </form>
		</div>
	</section>
    <?php include "includes/footer.php";?>
</body>
</html>