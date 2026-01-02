<?php
session_start();
include "../conexion.php";
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Tipo de Pago</title>
    <link rel="stylesheet" href="css/style.css">
</head>
<body>
    <?php include "includes/header.php"; ?>
    <section id="container">
        <div class="title_page">
            <h1><i class="fas fa-credit-card"></i> Tipo de Pago</h1>
        </div>
        <div class="divContainer">
            <form action="procesar_pago.php" method="post" class="form_pago">
                <h2>Elige una forma de Pago</h2>
                <div class="input_group">
                    <label for="nombre">Nombre completo</label>
                    <input type="text" name="nombre" id="nombre" required>
                </div>
                <div class="input_group">
                    <label for="email">Correo electrónico</label>
                    <input type="email" name="email" id="email" required>
                </div>

                <div class="payment_option">
                    <input type="radio" id="tarjeta" name="tipo_pago" value="Tarjeta" required>
                    <label for="tarjeta">
                        <span>Efectivo</span>
                        <div class="payment_images">
                            <img src="img/efectivo.png" alt="Visa">
                        </div>
                    </label>
                </div>
                <div class="payment_option">
                    <input type="radio" id="plin" name="tipo_pago" value="Plin" required>
                    <label for="plin">
                        <span>Billeteras Electrónicas</span>
                        <div class="payment_images">
                            <img src="img/plin.png" alt="Plin">
                            <img src="img/yape.png" alt="Yape">
                        </div>
                    </label>
                </div>

                <div class="terms">
                    <input type="checkbox" name="terminos" required>
                    <label for="terminos">
                        <span>Acepto los <a href="#">Términos y Condiciones</a> y la <a href="#">Política de Privacidad</a>.</span>
                    </label>
                </div>

                <div class="btn_container">
                    <div class="wd50">
                      <label>Acciones</label>
                      <div id="acciones_venta">
                      <a href="#" class="btn_ok textcenter" id="btn_anular_venta"><i class="fas fa-ban"></i> Anular</a>
                      <a href="#" class="btn_new textcenter" id="btn_facturar_venta"><i class="far fa-edit"></i> Procesar</a>
            </form>
        </div>
    </section>
    <?php include "includes/footer.php"; ?>
</body>
</html>
