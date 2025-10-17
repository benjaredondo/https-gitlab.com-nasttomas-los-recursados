#!/bin/bash

URL_BASE="https://tuia-edp.org/random-image"

# Define la carpeta de destino
CARPETA_DESTINO="${IMAGESDIR:-$HOME/los_recursados/los-recursados/imagenes}"

# Construye la URL para la descarga.
# Si se proporciona una categoría como parámetro, la añade a la URL.
if [ -n "$*" ]; then # Usamos "$*" para comprobar si se recibió CUALQUIER argumento
    # Guardamos todos los argumentos en una sola variable
    CATEGORIA_ORIGINAL="$*"
    # Ahora reemplazamos los espacios en la frase completa
    CATEGORIA="${CATEGORIA_ORIGINAL// /%20}"
    
    URL_DESCARGA="${URL_BASE}?category=${CATEGORIA}"
   
    echo "Descargando imagen de la categoría: \"$CATEGORIA_ORIGINAL\""
else
    URL_DESCARGA="${URL_BASE}"
    echo "Descargando imagen aleatoria sin categoría específica."
fi

# Genera la marca de tiempo actual para el nombre del archivo.
NOMBRE_BASE=$(date +"%Y%m%d_%H%M%S")

# Define la extensión del archivo.
EXTENSION=".jpg"

# Construye el nombre final del archivo con marca de tiempo.
NOMBRE_FINAL="${NOMBRE_BASE}${EXTENSION}"

# Ruta completa del archivo de destino.
RUTA_DESTINO="$CARPETA_DESTINO/$NOMBRE_FINAL"

# Descarga la imagen directamente a la carpeta de destino con el nombre final.
wget -q -O "$RUTA_DESTINO" "$URL_DESCARGA"

# Verifica si la descarga fue exitosa.
if [ $? -ne 0 ]; then
    echo "Error al descargar la imagen desde $URL_DESCARGA."
    # Si la descarga falló, el archivo pudo haberse creado parcialmente. Lo borramos.
    if [ -f "$RUTA_DESTINO" ]; then
        rm "$RUTA_DESTINO"
    fi
    exit 1
else
    echo "----------"
    echo "Imagen descargada correctamente con nombre: ${NOMBRE_FINAL}"
    echo "Ubicación: ${RUTA_DESTINO}"
    exit 0
fi

