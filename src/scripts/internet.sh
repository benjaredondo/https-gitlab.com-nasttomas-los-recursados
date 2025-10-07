#!/bin/bash

# Detecta si hay conexion a internet 
# -c 1: Envía solo 1 paquete.
# -W 2: Espera un máximo de 2 segundos por respuesta.
# > /dev/null 2>&1: Redirige la salida estándar  y la de error
# al "vacío" para que el usuario no vea los resultados del ping.

ping -c 1 -W 2 8.8.8.8 > /dev/null 2>&1

# 2. Verificar el código de salida del comando 'ping'
# El comando '$?' almacena el código de salida del comando ejecutado justo antes.

if [ $? -eq 0 ]; then
    echo "Conexión a Internet detectada correctamente"
    exit 0 
else
    echo "  No se pudo detectar la conexión a Internet."
    exit 1 
fi
