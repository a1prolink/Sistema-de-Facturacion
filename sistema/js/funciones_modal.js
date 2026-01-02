$(document).ready(function() {
    $('#btn_facturar_venta').click(function(e) {
        e.preventDefault();

        // Obtener el total de la venta desde el servidor
        var action = 'getTotalVenta';
        $.ajax({
            url: 'ajax.php',
            type: 'POST',
            async: true,
            data: {action: action},
            success: function(response) {
                try {
                    var info = JSON.parse(response);
                    var totalVenta = parseFloat(info.totalVenta);
                    $('#amountToPay').text(totalVenta.toFixed(2));
                    $('#paymentModal').fadeIn();
                } catch (error) {
                    console.error("Error al analizar JSON: " + error);
                }
            },
            error: function(error) {
                console.error("Error en la solicitud AJAX: " + error);
            }
        });
    });

    $('.close, .btn_close').click(function() {
        $('#paymentModal').fadeOut();
        $('#received').val('');
        $('#change').val('');
    });

    $('#calculateChange').click(function() {
        var received = parseFloat($('#received').val());
        var amountToPay = parseFloat($('#amountToPay').text());
        if (isNaN(received)) {
            alert('Por favor, ingrese un monto válido.');
            return;
        }
        var change = received - amountToPay;
        $('#change').val(change.toFixed(2));
    });
});
