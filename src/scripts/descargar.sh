#!/bin/bash

# Descripción: Descarga una imagen desde una URL y la nombra de forma única basándose en su suma de verificación (SHA256).
# Se requiere la URL. La clase es opcional.

if [ $# -lt 1 ]; then
    echo " se debe ingresar: $0  <URL_IMAGEN> [CLASE_OPCIONAL]"
    exit 1 
fi

URL_IMAGEN="$1"
CLASE="$2" #opcional
directorio_imagenes=~/tpci2025/los-recursados/src/scripts/imagenes_descargadas

# 
# Se usa -O para guardar el archivo con un nombre diferente al original.
# Se usa -q para modo silencioso.
NOMBRE_TEMPORAL="descarga_temporal.jpg"

	wget -q -O   "$NOMBRE_TEMPORAL" "$URL_IMAGEN" 


if [ $? -eq 0 ]; then
    echo "imagen descargada correctamente  (código de salida: $?)."
    exit 0
else
	rm -r "$NOMBRE_TEMPORAL"
	

fi


# Ejecutamos 'sha256sum'  y usamos comillas invertidas (`)  para capturar su salida.
# Luego usamos 'cut' para obtener solo la suma (el primer campo).
Hash=$( sha256sum "$NOMBRE_TEMPORAL" | cut -d ' ' -f 1 )


if [ -z "$CLASE" ]; then
    # Si la clase está vacía el nombre es solo el hash.
    NOMBRE_FINAL="${Hash}.jpg"
else
    # Si la clase no está vacía, se concatena.
    # El comando 'tr' puede usarse para reemplazar caracteres.
    CLASE_SANITIZADA=$(echo "$CLASE" | tr -d '[:punct:]' | tr '[:upper:]' '[:lower:]')
    NOMBRE_FINAL="${Hash}_${CLASE_SANITIZADA}.jpg"	# (ejemplo: qehdeufb2eueb3ueu3_foto_perro.jpg)
fi

if [ -e "$NOMBRE_FINAL" ]; then
    echo " La imagen ya existe localmente con este hash: $NOMBRE_FINAL"
    rm "$NOMBRE_TEMPORAL"
    exit 0 
fi


mv "$NOMBRE_TEMPORAL" "$NOMBRE_FINAL"
mv "$NOMBRE_FINAL"  "$directorio_imagenes"

echo " Imagen descargada y guardada como: $NOMBRE_FINAL, en $directorio_imagenes "
exit 0
