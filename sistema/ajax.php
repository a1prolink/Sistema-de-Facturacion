<?php
include "../conexion.php";
session_start();

if (!empty($_POST)) {
    if ($_POST['action'] == 'infoProducto') {
        $producto_id = mysqli_real_escape_string($conection, $_POST['producto']);

        $query = mysqli_query($conection, "SELECT codproducto, descripcion, existencia, precio FROM producto WHERE codproducto = $producto_id AND estatus = 1");

        if ($query && mysqli_num_rows($query) > 0) {
            $data = mysqli_fetch_array($query);
            echo json_encode($data, JSON_UNESCAPED_UNICODE);
            exit;
        } else {
            echo json_encode(array("error" => "No se encontró el producto"), JSON_UNESCAPED_UNICODE);
            exit;
        }

    } elseif ($_POST['action'] == 'addProduct') {
        if (!empty($_POST['cantidad']) && !empty($_POST['precio']) && !empty($_POST['producto_id'])) {
            $cantidad = mysqli_real_escape_string($conection, $_POST['cantidad']);
            $precio = mysqli_real_escape_string($conection, $_POST['precio']);
            $producto_id = mysqli_real_escape_string($conection, $_POST['producto_id']);
            $usuario_id = $_SESSION['idUser'];

            $query_insert = mysqli_query($conection, "INSERT INTO entradas (codproducto, cantidad, precio, usuario_id) VALUES ($producto_id, $cantidad, $precio, $usuario_id)");
            if ($query_insert) {
                $query_upd = mysqli_query($conection, "CALL actualizar_precio_producto($cantidad, $precio, $producto_id)");

                if ($query_upd) {
                    $data = array("success" => "Producto agregado exitosamente");
                    $data['producto_id'] = $producto_id;
                    echo json_encode($data, JSON_UNESCAPED_UNICODE);
                    exit;
                }
            }
        }

        echo json_encode(array("error" => "Error al agregar el producto"), JSON_UNESCAPED_UNICODE);
        exit;
    } elseif ($_POST['action'] == 'delProduct') {
        if (empty($_POST['producto_id']) || !is_numeric($_POST['producto_id'])) {
            echo 'error';
        } else {
            $idproducto = $_POST['producto_id'];
            $query_delete = mysqli_query($conection, "UPDATE producto SET estatus = 0 WHERE codproducto = $idproducto ");
            mysqli_close($conection);

            if ($query_delete) {
                echo 'ok';
            } else {
                echo "error";
            }
        }
        exit;
    } elseif ($_POST['action'] == 'searchCliente') {
        if (!empty($_POST['cliente'])) {
            $nit = $_POST['cliente'];

            $query = mysqli_query($conection, "SELECT * FROM cliente WHERE nit LIKE '$nit' AND estatus = 1 ");
            mysqli_close($conection);
            $result = mysqli_num_rows($query);

            $data = '';
            if ($result > 0) {
                $data = mysqli_fetch_array($query);
            } else {
                $data = 0;
            }
            echo json_encode($data, JSON_UNESCAPED_UNICODE);
        }
        exit;
    //REGISTRAR CLIENTE - VENTAS
    }
    elseif ($_POST['action'] == 'addCliente')
    {
        $nit = $_POST['nit_cliente'];
        $nombre = $_POST['nom_cliente'];
        $telefono = $_POST['tel_cliente'];
        $direccion = $_POST['dir_cliente'];
        $usuario_id = $_SESSION['idUser'];

        $query_insert = mysqli_query($conection, "INSERT INTO cliente(nit,nombre,telefono,direccion,usuario_id) VALUES('$nit','$nombre','$telefono','$direccion','$usuario_id')");

        if ($query_insert) {
            $codCliente = mysqli_insert_id($conection);
            $msg = $codCliente;
        } else {
            $msg = 'error';
        }
        mysqli_close($conection);
        echo $msg;
        exit;
    }

    //Agregar producto al detalle temporal
    elseif($_POST['action'] == 'addProductoDetalle'){
           if (empty($_POST['producto']) || empty($_POST['cantidad']))
           {
               echo 'error';
           }else{
                $codproducto = $_POST['producto'];
                $cantidad    = $_POST['cantidad'];
                $token = md5($_SESSION['idUser']);

               $query_iva = mysqli_query($conection,"SELECT iva FROM configuracion");
               $result_iva = mysqli_num_rows($query_iva);

               $query_detalle_temp = mysqli_query($conection,"CALL add_detalle_temp($codproducto,$cantidad,'$token')");
               $result = mysqli_num_rows($query_detalle_temp);

               $detalleTabla = '';
               $sub_total = 0;
               $iva = 0;
               $total = 0;
               $arrayData = array();

               if ($result > 0) {
                   if ($result_iva > 0) {
                       $info_va = mysqli_fetch_assoc($query_iva);
                       $iva = $info_va['iva'];
                   }

                   while ($data = mysqli_fetch_assoc($query_detalle_temp)){
                        $precioTotal = round($data['cantidad'] * $data['precio_venta'], 2);
                        $sub_total = round($sub_total + $precioTotal, 2);
                        $total = round($total + $precioTotal, 2);

                       $detalleTabla .= '<tr>
                      <td>'.$data['codproducto'].'</td>
                      <td colspan="2">'.$data['descripcion'].'</td>
                      <td class="textcenter">'.$data['cantidad'].'</td>
                      <th class="textright">'.$data['precio_venta'].'</th>
                      <th class="textright">'.$precioTotal.'</th>
                      <td class="">
                          <a href="#" class="link_delete" onclick="event.preventDefault(); del_product_detalle('.$data['correlativo'].');"><i class="far fa-trash-alt icon_delete"></i></a>
                      </td>
                  </tr>';

                   }
                   $impuesto = round($sub_total * ($iva / 100), 2);
                   $tl_sniva = round($sub_total - $impuesto, 2);
                   $total = round($tl_sniva + $impuesto);

                   $detalleTotales = '<tr>
                                        <td colspan="5" class=" textright">SUBTOTAL Q.</td>
                                        <td class="textright">'.$tl_sniva.'</td>
                                    </tr>
                                    <tr>
                                        <td colspan="5" class=" textright">IVA ('.$iva.')</td>
                                        <td class="textright">'.$impuesto.'</td>
                                    </tr>
                                    <tr>
                                         <td colspan="5" class=" textright">TOTAL Q.</td>
                                        <td class="textright">'.$total.'</td>
                                     </tr>';
                    $arrayData['detalle'] = $detalleTabla;
                    $arrayData['totales'] = $detalleTotales;
                   echo json_encode($arrayData, JSON_UNESCAPED_UNICODE);
               }else{
                  echo 'error';
               }
               mysqli_close($conection);
           }
           exit;
    }

    //EXTRAER DATOS DELDETALLE VENTA
     elseif($_POST['action'] == 'serchForDetalle'){
           if (empty($_POST['user']))
           {
               echo 'error';
           }else{

               $token = md5($_SESSION['idUser']);

               $query = mysqli_query($conection,"SELECT tmp.correlativo,tmp.token_user,tmp.cantidad,tmp.precio_venta,p.codproducto,p.descripcion FROM detalle_temp tmp INNER JOIN producto p ON tmp.codproducto = p.codproducto WHERE token_user = '$token' ");

               $result = mysqli_num_rows($query);

               $query_iva = mysqli_query($conection,"SELECT iva FROM configuración");
               $result_iva = mysqli_num_rows($query_iva);

               $detalleTabla = '';
               $sub_total = 0;
               $iva = 0;
               $total = 0;
               $arrayData = array();

               if ($result > 0) {
                   if ($result_iva > 0) {
                       $info_va = mysqli_fetch_assoc($query_iva);
                       $iva = $info_va['iva'];
                   }

                   while ($data = mysqli_fetch_assoc($query)){
                        $precioTotal = round($data['cantidad'] * $data['precio_venta'], 2);
                        $sub_total = round($sub_total + $precioTotal, 2);
                        $total = round($total + $precioTotal, 2);

                        $detalleTabla .= ' <tr>
                                            <td>'.$data['codproducto'].'</td>
                                              <td colspan="2">'.$data['descripcion'].'</td>
                                              <td class="textcenter">'.$data['cantidad'].'</td>
                                              <th class="textright">'.$data['precio_venta'].'</th>
                                              <th class="textright">'.$precioTotal.'</th>
                                              <td class="">
                          <a href="#" onclick="event.preventDefault(); del_product_detalle('.$data['correlativo'].');"><i class="far fa-trash-alt btn_delete"></i></a>
                      </td>
                                          </tr> ';
                   }
                   $impuesto = round($sub_total * ($iva / 100), 2);
                   $tl_sniva = round($sub_total - $impuesto, 2);
                   $total = round($tl_sniva + $impuesto);

                   $detalleTotales = '<tr>
                                        <td colspan="5" class=" textright">SUBTOTAL Q.</td>
                                        <td class="textright">'.$tl_sniva.'</td>
                                    </tr>
                                    <tr>
                                        <td colspan="5" class=" textright">IVA ('.$iva.')</td>
                                        <td class="textright">'.$impuesto.'</td>
                                    </tr>
                                    <tr>
                                         <td colspan="5" class=" textright">TOTAL Q.</td>
                                        <td class="textright">'.$total.'</td>
                                     </tr>';
                    $arrayData['detalle'] = $detalleTabla;
                    $arrayData['totales'] = $detalleTotales;
                   echo json_encode($arrayData, JSON_UNESCAPED_UNICODE);
               }else{
                  echo 'error';
               }
               mysqli_close($conection);
           }
           exit;
    }
     elseif($_POST['action'] == 'delProductoDetalle'){
             if (empty($_POST['id_detalle']))
           {
               echo 'error';
           }else{

               $id_detalle = $_POST['id_detalle'];
               $token = md5($_SESSION['idUser']);

               $query_iva = mysqli_query($conection,"SELECT iva FROM configuracion");
               $result_iva = mysqli_num_rows($query_iva);

               $query_detalle_temp = mysqli_query($conection,"CALL del_detalle_temp($id_detalle,'$token')");
               $result = mysqli_num_rows($query_detalle_temp);

               $detalleTabla = '';
               $sub_total = 0;
               $iva = 0;
               $total = 0;
               $arrayData = array();

               if ($result > 0) {
                   if ($result_iva > 0) {
                       $info_va = mysqli_fetch_assoc($query_iva);
                       $iva = $info_va['iva'];
                   }

                   while ($data = mysqli_fetch_assoc($query_detalle_temp)){
                        $precioTotal = round($data['cantidad'] * $data['precio_venta'], 2);
                        $sub_total = round($sub_total + $precioTotal, 2);
                        $total = round($total + $precioTotal, 2);

                        $detalleTabla .= ' <tr>
                                            <td>'.$data['codproducto'].'</td>
                                              <td colspan="2">'.$data['descripcion'].'</td>
                                              <td class="textcenter">'.$data['cantidad'].'</td>
                                              <th class="textright">'.$data['precio_venta'].'</th>
                                              <th class="textright">'.$precioTotal.'</th>
                                              <td class="">
                          <a href="#" onclick="event.preventDefault(); del_product_detalle('.$data['correlativo'].');"><i class="far fa-trash-alt btn_delete"></i></a>
                      </td>
                                          </tr> ';
                   }
                   $impuesto = round($sub_total * ($iva / 100), 2);
                   $tl_sniva = round($sub_total - $impuesto, 2);
                   $total = round($tl_sniva + $impuesto);

                   $detalleTotales = '<tr>
                                        <td colspan="5" class=" textright">SUBTOTAL Q.</td>
                                        <td class="textright">'.$tl_sniva.'</td>
                                    </tr>
                                    <tr>
                                        <td colspan="5" class=" textright">IVA ('.$iva.')</td>
                                        <td class="textright">'.$impuesto.'</td>
                                    </tr>
                                    <tr>
                                         <td colspan="5" class=" textright">TOTAL Q.</td>
                                        <td class="textright">'.$total.'</td>
                                     </tr>';
                    $arrayData['detalle'] = $detalleTabla;
                    $arrayData['totales'] = $detalleTotales;
                   echo json_encode($arrayData, JSON_UNESCAPED_UNICODE);
               }else{
                  echo 'error';
               }
               mysqli_close($conection);
           }
           exit;
     }
     //ANULAR VENTA
     elseif($_POST['action'] == 'anularVenta'){

        $token = md5($_SESSION['idUser']);
        $query_del = mysqli_query($conection,"DELETE FROM detalle_temp WHERE token_user = '$token' ");
        mysqli_close($conection);
        if ($query_del) {
            echo 'ok';
        }else{
            echo 'error';
        }
        exit;

     }
//PROCESAR VENTA
     elseif($_POST['action'] == 'procesarVenta'){
            if (empty($_POST['codcliente'])) {
                $codcliente = 1;
            }else{
                $codcliente = $_POST['codcliente'];
            }
            $token = md5($_SESSION['idUser']);
            $usuario = $_SESSION['idUser'];

           $query = mysqli_query($conection,"SELECT * FROM detalle_temp WHERE token_user = '$token' ");
           $result = mysqli_num_rows($query);

           if ($result > 0 )
            {
               $query_procesar = mysqli_query($conection,"CALL procesar_venta($usuario,$codcliente,'$token')");
               $result_detalle = mysqli_num_rows($query_procesar);

               if ($result_detalle > 0) {
                   $data = mysqli_fetch_assoc($query_procesar);
                   echo json_encode($data,JSON_UNESCAPED_UNICODE);
               }else{
                   echo "error";
               }
           }else{
               echo "error";
           }
           mysqli_close($conection);
           exit;
     }
// Info Factura
     elseif ($_POST['action'] == 'infoFactura') {
         if (!empty($_POST['nofactura'])) {
             $nofactura =$_POST['nofactura'];
             $query = mysqli_query($conection,"SELECT * FROM factura WHERE nofactura = '$nofactura' AND estatus = 1");
             mysqli_close($conection);

             $result = mysqli_num_rows($query);
             if ($result > 0) {

                 $data = mysqli_fetch_assoc($query);
                 echo json_encode($data,JSON_UNESCAPED_UNICODE);
                 exit;
             }
         }
         echo "Error";
         exit;
     }

//Anular Factura
     elseif($_POST['action'] =='anularFactura'){

        if(!empty($_POST['noFactura']))
     {
        $noFactura = $_POST['noFactura'];

        $query_anular = mysqli_query($conection,"CALL anular_factura($noFactura)");
        mysqli_close($conection);
        $result = mysqli_num_rows($query_anular);
        if ($result > 0) {
            $data = mysqli_fetch_assoc($query_anular);
            echo json_encode($data,JSON_UNESCAPED_UNICODE);
            exit;
        }
    }
    echo "error";
    exit;
        }

//CAMBIAR CONTRASEÑA
elseif ($_POST['action'] == 'changePassword') {
    if (!empty($_POST['passActual']) && !empty($_POST['passNuevo'])) {
        $password = md5($_POST['passActual']);
        $newPass = md5($_POST['passNuevo']);
        $idUser = $_SESSION['idUser'];

        $code = '';
        $msg = '';
        $arrData = array();

        $query_user = mysqli_query($conection, "SELECT * FROM usuario WHERE clave = '$password' AND idusuario = $idUser");
        $result = mysqli_num_rows($query_user);
        if ($result > 0) {
            // Contraseña actual encontrada, proceder con la actualización
            $query_update = mysqli_query($conection, "UPDATE usuario SET clave = '$newPass' WHERE idusuario = $idUser");
            mysqli_close($conection);
            if ($query_update) {
                $code = '00';
                $msg = "Su contraseña ha sido actualizada con éxito.";
            } else {
                $code = '2';
                $msg = "No es posible cambiar su contraseña en este momento.";
            }
        } else {
            // Contraseña actual no encontrada
            $code = '1';
            $msg = "La contraseña actual es incorrecta.";
        }
        $arrData = array('cod' => $code, 'msg' => $msg);
        echo json_encode($arrData, JSON_UNESCAPED_UNICODE);
    } else {
        echo "error";
    }
     exit;
}
//ACTUALIZAR DATOS DE LA EMPRESA
if ($_POST['action'] == 'updateDataEmpresa') {
    if (empty($_POST['txtNit']) || empty($_POST['txtNombre']) || empty($_POST['txtRSocial']) || empty($_POST['txtTelEmpresa']) || empty($_POST['txtEmailEmpresa']) || empty($_POST['txtDirEmpresa']) || empty($_POST['txtIva'])) {
        $code = '1';
        $msg = "Todos los campos son obligatorios.";
    } else {
        $intNit = intval($_POST['txtNit']);
        $strNombreEmp = $_POST['txtNombre'];
        $strRSocialEmp = $_POST['txtRSocial'];
        $intTelEmp = intval($_POST['txtTelEmpresa']);
        $strEmailEmp = $_POST['txtEmailEmpresa'];
        $strDirEmp = $_POST['txtDirEmpresa'];
        $intIva = floatval($_POST['txtIva']); // Cambio realizado aquí si IVA es un número decimal

        // Asegúrate de que las variables en tu consulta coincidan con las definidas arriba
        $queryUdp = mysqli_query($conection, "UPDATE configuración SET nit = '$intNit', nombre = '$strNombreEmp', razon_social = '$strRSocialEmp', telefono = '$intTelEmp', email = '$strEmailEmp', direccion = '$strDirEmp', iva = '$intIva' WHERE id = 1");

        if ($queryUdp) {
            $code = '00';
            $msg = "Datos actualizados correctamente.";
        } else {
            $code = '2';
            $msg = "Error al actualizar los datos.";
        }
    }
    $arrData = array('cod' => $code, 'msg' => $msg);
    echo json_encode($arrData, JSON_UNESCAPED_UNICODE);
    exit;
}
}
exit;
?>