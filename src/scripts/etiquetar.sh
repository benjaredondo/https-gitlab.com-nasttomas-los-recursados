#!/bin/bash
 
 # ===================================================================
 # SCRIPT: etiquetar.sh
 # OBJETIVO: Recorrer el directorio de imágenes, obtener etiquetas (Yolo)
 # y descripciones (Moondream), y generar/actualizar los archivos JSON.
 # ===================================================================
 
 # El script recibe el directorio de imágenes como primer argumento.
 IMAGENES_DIR="${IMAGENESDIR:-$HOME/los_recursados/los-recursados/imagenes}"
 ETIQUETAS_FILE="etiquetas.json"
 IMAGENES_FILE="imagenes.json"
 

 
 # 1. Inicializar archivos JSON si no existen (o están vacíos)
 # jq '.' crea un objeto JSON vacío ({}) si la entrada está vacía (o si el archivo no existe).
 
 if [ ! -s "$ETIQUETAS_FILE" ]; then
 echo "{}" > "$ETIQUETAS_FILE"
 echo "Inicializado $ETIQUETAS_FILE."
 fi
 
 if [ ! -s "$IMAGENES_FILE" ]; then
 echo "{}" > "$IMAGENES_FILE"
 echo "Inicializado $IMAGENES_FILE."
 fi
 
 # 2. Procesar cada imagen en el directorio
 echo "Iniciando procesamiento y etiquetado de imágenes en: $IMAGENES_DIR"
 
 # Recorre solo archivos regulares (imágenes) en el directorio
 for RUTA_COMPLETA in "$IMAGENES_DIR"/*; do
 if [ -f "$RUTA_COMPLETA" ]; then
 # Obtener el nombre del archivo (ej. imagen1.jpg)
 FILENAME=$(basename "$RUTA_COMPLETA")
 # Ruta relativa al contenedor/raíz del proyecto (como en la salida esperada)
 RUTA_RELATIVA="$IMAGENES_DIR/$FILENAME"
 
 echo "--> Procesando: $FILENAME"
 
 # ===================================================================
 # 2A. OBTENER ETIQUETAS CON YOLO
 # ===================================================================
 
 # 1. Ejecuta yolo y captura solo las líneas de detección (la última línea de salida).
 # [cite_start]2. Utiliza 'rev' para facilitar la extracción del final de la línea. [cite: 1]
 # 3. Usa 'cut' o 'awk' para aislar el campo de las detecciones (ej: "2 persons, 1 potted plant, 1 laptop, 2 books").
 # - La línea de detección contiene: "...: 448x640 2 persons, 1 potted plant, 1 laptop, 2 books, 1008.0ms"
 
 YOLO_OUTPUT=$(yolo predict source="$RUTA_COMPLETA" 2>&1)
 
 # Extrae la línea de detección, luego revierte y extrae los campos antes de la coma.
 DETECTION_LINE=$(echo "$YOLO_OUTPUT" | grep -E 'image 1/1' | tail -n 1)
 
 # Lógica para obtener el bloque de detecciones: 
 # (ej: "2 persons, 1 potted plant, 1 laptop, 2 books")
 
 # Intenta extraer la parte de las detecciones:
 # Se asume que el bloque de detecciones está ANTES del tiempo de ejecución (ej: 1008.0ms)
 DETECTIONS=$(echo "$DETECTION_LINE" | rev | cut -d ',' -f 3- | rev | awk '{print $NF,$0}' | awk '{$1=""; $2=""; print $0}' | xargs)
 
 # Si no hay detecciones, usa la etiqueta predeterminada: no_detections
 if echo "$DETECTIONS" | grep -q "(no detections)"; then
 ETIQUETAS_RAW="no_detections"
 else
 # Elimina el conteo numérico y el tiempo de la cadena
 ETIQUETAS_RAW=$(echo "$DETECTIONS" | sed 's/[0-9]\s\+[^,]*\s*//g; s/, /,/g; s/.$//')
 fi
 
 # La etiqueta principal es la primera (ej: person o no_detections)
 ETIQUETA_PRINCIPAL=$(echo "$ETIQUETAS_RAW" | cut -d ',' -f 1)
 
 echo " [YOLO] Etiqueta principal: $ETIQUETA_PRINCIPAL"
 
 # ===================================================================
 # 2B. OBTENER DESCRIPCIÓN CON MOONDREAM
 # ===================================================================
 
 # Ejecuta Moondream y extrae la línea de descripción (última línea significativa)
 # Nota: La salida de ollama es ruidosa. Se usa 'tail' y 'grep -v' para limpiar.
 DESCRIPCION=$(ollama run moondream "{'content': 'Describe this image briefly', 'images': '$RUTA_COMPLETA'}" 2>&1 | grep -E -v 'time=|WARN|GET|POST|INFO|/' | tail -n 1 | xargs)
 
 echo " [MD] Descripción obtenida."
 
 # ===================================================================
 # 2C. ACTUALIZAR JSON
 # ===================================================================
 
 # A. Actualizar imagenes.json (añadir/reemplazar la descripción)
 # ".imagen1.jpg = "Descripcion..." "
 
 cat "$IMAGENES_FILE" | jq --arg key "$FILENAME" --arg desc "$DESCRIPCION" '.[$key] = $desc' > temp.json && mv temp.json "$IMAGENES_FILE"
 echo " [JSON] Descripción guardada."
 
 # B. Actualizar etiquetas.json (añadir la ruta a todas las etiquetas encontradas)
 
 # Recorrer todas las etiquetas encontradas (incluyendo la principal)
 # Usamos IFS=, para dividir por comas.
 IFS=',' read -r -a TAGS_ARRAY <<< "$ETIQUETAS_RAW"
 
 for TAG in "${TAGS_ARRAY[@]}"; do
 # jq '.tag += ["ruta"]'
 cat "$ETIQUETAS_FILE" | jq --arg tag "$TAG" --arg ruta "$RUTA_RELATIVA"'
 # Si la etiqueta existe, añade la ruta; si no, crea la etiqueta como una lista con la ruta
 if has($tag) then
 .[$tag] += [$ruta]
 else
 .[$tag] = [$ruta]
 end
 ' > temp.json && mv temp.json "$ETIQUETAS_FILE"
 echo " [JSON] Añadida ruta a la etiqueta: $TAG"
 done
 fi
done 

 
 echo "Proceso de etiquetado finalizado. Base de datos creada en: $ETIQUETAS_FILE y $IMAGENES_FILE."
