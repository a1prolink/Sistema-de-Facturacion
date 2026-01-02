<?php
	session_start();
	include "../conexion.php";

	if(!empty($_POST))
	{
		$alert='';
		if(empty($_POST['nombre']) || empty($_POST['telefono']) || empty($_POST['direccion']))
		{
			$alert='<p class="msg_error">Todos los campos son obligatorios.</p>';
		}else{
			$idcliente = $_POST['id'];
			$nit  = $_POST['nit'];
			$nombre = $_POST['nombre'];
			$télefono  = $_POST['telefono'];
			$direccion    = $_POST['direccion'];
			$result = 0;

			if (is_numeric($nit) and $nit !=0)
			{
                $query = mysqli_query($conection,"SELECT * FROM cliente WHERE (nit = '$nit' AND idcliente != $idcliente) ");
                $result = mysqli_fetch_array($query);
                $result_count = is_array($result) ? count($result) : 0;
			}
			if($result > 0){
				$alert='<p class="msg_error">El nit o el cliente ya existe.</p>';
			}else{
				if ($nit =='')
				{
					$nit = 0;
				}
                    $sql_update = mysqli_query($conection, "UPDATE cliente SET nit = $nit, nombre = '$nombre', telefono='$télefono', direccion='$direccion' WHERE idcliente= $idcliente ");

				if($sql_update){
					$alert='<p class="msg_save">Cliente actualizado correctamente.</p>';
				}else{
					$alert='<p class="msg_error">Error al actualizar al cliente.</p>';
				}
			}
		}
	}
	//Mostrar Datos
	if(empty($_REQUEST['id']))
	{
		header('Location: lista_clientes.php');
		mysqli_close($conection);
	}
	$idcliente = $_REQUEST['id'];

	$sql= mysqli_query($conection,"SELECT * FROM cliente WHERE idcliente = $idcliente and estatus =1");
	mysqli_close($conection);
	$result_sql = mysqli_num_rows($sql);
	if($result_sql == 0){
		header('Location: lista_clientes.php');
	}else{
		while ($data = mysqli_fetch_array($sql)) {
			$idcliente  = $data['idcliente'];
			$nit  = $data['nit'];
			$nombre  = $data['nombre'];
			$télefono = $data['telefono'];
			$direccion  = $data['direccion'];
		}
	}

 ?>
<!DOCTYPE html>
<html lang="en">
<head>
	<meta charset="UTF-8">
	<?php include "includes/scripts.php"; ?>
	<title>Actualizar Cliente</title>
</head>
<body>
	<?php include "includes/header.php"; ?>
	<section id="container">

		<div class="form_register">
			<h1>Actualizar Cliente</h1>
			<hr>
			<div class="alert"><?php echo isset($alert) ? $alert : ''; ?></div>
		 <form action="" method="post">
    <input type="hidden" name="id" value="<?php echo $idcliente; ?>">
    <label for="nit">Nit</label>
    <input type="number" name="nit" id="nit" placeholder="Numero de NIT" value="<?php echo $nit ?>" >
    <label for="nombre">Nombre</label>
    <input type="text" name="nombre" id="nombre" placeholder="Nombre Completo" value="<?php echo $nombre ?>">
    <label for="teléfono">Teléfono</label>
    <!-- Corregir el nombre del campo a "teléfono" en lugar de "télefono" -->
    <input type="number" name="telefono" id="teléfono" placeholder="teléfono" value="<?php echo $télefono ?>">
    <label for="direccion">Dirección</label>
    <input type="text" name="direccion" id="direccion" placeholder="direccion" value="<?php echo $direccion ?>">
    <input type="submit" value="Actualizar Cliente" class="btn_save">
</form>



		</div>


	</section>
	<?php include "includes/footer.php"; ?>
</body>
</html>