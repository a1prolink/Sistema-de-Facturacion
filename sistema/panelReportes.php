<?php
session_start();
include "includes/header.php";
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Panel de Reportes</title>
    <link rel="stylesheet" href="css/style.css">
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
</head>
<body>
    <section id="container">
        <div class="title_page">
            <h1><i class="fas fa-chart-line"></i> Panel de Reportes</h1>
        </div>
        <div class="divContainer">
            <div class="dashboard">
                <!-- Gráficos existentes -->
                <div class="chart-container">
                    <canvas id="gananciaDiaChart"></canvas>
                    <div id="totalGananciaDia" class="total-display"></div>
                </div>
                <div class="chart-container">
                    <canvas id="gananciaSemanaChart"></canvas>
                    <div id="totalGananciaSemana" class="total-display"></div>
                </div>
                <div class="chart-container">
                    <canvas id="gananciaMesChart"></canvas>
                    <div id="totalGananciaMes" class="total-display"></div>
                </div>
                <!-- Gráfico exclusivo para búsqueda por fecha -->
                <div class="chart-container">
                    <canvas id="gananciaPorFechaChart"></canvas>
                    <div id="totalGananciaPorFecha" class="total-display"></div>
                </div>
                <div class="date-filter">
                    <label for="startDate">De:</label>
                    <input type="date" id="startDate">
                    <label for="endDate">A:</label>
                    <input type="date" id="endDate">
                    <button onclick="fetchGananciaPorFecha()">Buscar</button>
                </div>
                <div class="product-info">
                    <h2>Producto Más Vendido: <span id="productoMasVendido"></span></h2>
                    <h2>Producto Menos Vendido: <span id="productoMenosVendido"></span></h2>
                </div>
            </div>
        </div>
    </section>

    <script>
        let gananciaDiaChart, gananciaSemanaChart, gananciaMesChart, gananciaPorFechaChart;
        function fetchData(url) {
            return fetch(url).then(response => response.json());
        }
        function renderChart(chartVar, ctx, labels, data, label, totalElementId) {
            if (chartVar) {
                chartVar.destroy();
            }
            chartVar = new Chart(ctx, {
                type: 'line',
                data: {
                    labels: labels,
                    datasets: [{
                        label: label,
                        data: data,
                        borderColor: 'rgba(75, 192, 192, 1)',
                        borderWidth: 1
                    }]
                },
                options: {
                    scales: {
                        y: {
                            beginAtZero: true
                        }
                    }
                }
            });
            const total = data.reduce((acc, value) => acc + parseFloat(value), 0);
            document.getElementById(totalElementId).textContent = `Total: ${total.toFixed(2)}`;

            return chartVar;
        }
        function fetchGananciaPorFecha() {
            const startDate = document.getElementById('startDate').value;
            const endDate = document.getElementById('endDate').value;
            if (startDate && endDate) {
                fetchData(`reportes.php?action=gananciaPorFecha&start=${startDate}&end=${endDate}`)
                    .then(data => {
                        const labels = data.map(d => d.fecha);
                        const ganancias = data.map(d => d.ganancia);
                        gananciaPorFechaChart = renderChart(gananciaPorFechaChart, document.getElementById('gananciaPorFechaChart').getContext('2d'), labels, ganancias, 'Ganancia por Fecha', 'totalGananciaPorFecha');
                    });
            }
        }
        document.addEventListener('DOMContentLoaded', () => {
            fetchData('reportes.php?action=gananciaDia').then(data => {
                const labels = data.map(d => d.dia);
                const ganancias = data.map(d => d.ganancia);
                gananciaDiaChart = renderChart(gananciaDiaChart, document.getElementById('gananciaDiaChart').getContext('2d'), labels, ganancias, 'Ganancia por Día', 'totalGananciaDia');
            });
            fetchData('reportes.php?action=gananciaSemana').then(data => {
                const labels = data.map(d => `Semana ${d.semana}`);
                const ganancias = data.map(d => d.ganancia);
                gananciaSemanaChart = renderChart(gananciaSemanaChart, document.getElementById('gananciaSemanaChart').getContext('2d'), labels, ganancias, 'Ganancia por Semana', 'totalGananciaSemana');
            });
            fetchData('reportes.php?action=gananciaMes').then(data => {
                const labels = data.map(d => d.mes);
                const ganancias = data.map(d => d.ganancia);
                gananciaMesChart = renderChart(gananciaMesChart, document.getElementById('gananciaMesChart').getContext('2d'), labels, ganancias, 'Ganancia por Mes', 'totalGananciaMes');
            });
            fetchData('reportes.php?action=productoMasVendido').then(data => {
                const productoMasVendido = data[0];
                document.getElementById('productoMasVendido').textContent = `${productoMasVendido.nombre} (${productoMasVendido.cantidad_vendida})`;
            });
            fetchData('reportes.php?action=productoMenosVendido').then(data => {
                const productoMenosVendido = data[0];
                document.getElementById('productoMenosVendido').textContent = `${productoMenosVendido.nombre} (${productoMenosVendido.cantidad_vendida})`;
            });
        });
    </script>
</body>
</html>
