<?php
session_start();
if ($_SESSION['rol'] != 1)
{
	header("location: ./");
}
include "../conexion.php";
if (!empty($_POST))
{
	$alert = '';
	if(empty($_POST['nombre']) || empty($_POST['correo']) || empty($_POST['usuario']) || empty($_POST['clave']) || empty($_POST['rol']))
	{
		$alert = '<p class ="msg_error">Todos los campos son obligatorios.</p>';
	}
	else
	{
		$nombre = $_POST['nombre'];
		$email = $_POST['correo'];
		$user =  $_POST['usuario'];
		$clave = md5($_POST['clave']);
        $rol = $_POST['rol'];
        $query = mysqli_query($conection, "SELECT * FROM usuario WHERE usuario = '$user' OR correo = '$email'");
        $result = mysqli_fetch_array($query);

        if ($result > 0) {
        	$alert = '<p class ="msg_error">Usuario o correo ya existe.</p>';
        }
        else
        {
        	$query_insert = mysqli_query($conection, "INSERT INTO usuario(nombre,correo,usuario,clave,rol) VALUES('$nombre','$email','$user','$clave','$rol')");

        	if ($query_insert)
        	{
        		$alert = '<p class ="msg_save">Usuario creado con éxito.</p>';
        	}
        	else
        	{
        		$alert = '<p class ="msg_error">Error al crear el usuario.</p>';
        	}
        }
	}
}
?>
<!DOCTYPE html>
<html lang="en">
<head>
	<meta charset="UTF-8">
	<?php include "includes/scripts.php";?>
	<title>Registro de Usuario</title>
</head>
<body>
    <?php include "includes/header.php";?>
	<section id="container">
		<div class="form_register">
			<h1><i class="fas fa-user-plus"></i> Registro de Usuario</h1>
			<hr>
			<div class="alert"><?php echo isset($alert) ? $alert : ''; ?></div>
			<form action="" method="post">
				<label for="nombre">Nombre</label>
				<input type="text" name="nombre" id="nombre" placeholder="Nombre Completo">
				<label for="correo">Correo Electrónico</label>
				<input type="email" name="correo" id="correo" placeholder="Correo Electrónico">
				<label for="usuario">Usuario</label>
				<input type="text" name="usuario" id="usuario" placeholder="Usuario">
				<label for="clave">Clave</label>
				<input type="password" name="clave" id="clave" placeholder="Clave de acceso">
				<label for="rol">Tipo Usuario</label>
				<?php
					$query_rol = mysqli_query($conection, "SELECT * FROM rol");
					$result_rol = mysqli_num_rows($query_rol);
				?>
				<select name="rol" id="rol">
					<?php
						if ($result_rol > 0)
						{
							while ($rol = mysqli_fetch_array($query_rol))
							{
					?>
								<option value="<?php echo $rol["idrol"] ?>"><?php echo $rol["rol"]?></option>
					<?php
							}
						}
					?>
				</select>
				<button type="submit" class="btn_save"><i class="far fa-save fa-lg"></i> Crear Usuario</button>
			</form>
		</div>
	</section>
    <?php include "includes/footer.php";?>
</body>
</html>
