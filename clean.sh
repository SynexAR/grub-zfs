#!/bin/bash

echo "=== REVISANDO ARCHIVOS BASURA Y TEMPORALES ==="
echo ""

# 1. Buscar archivos temporales y backups
echo "--- Backups y temporales encontrados ---"
find . \( -name "*.bak*" -o -name "*~" -o -name "*.orig" -o -name "*.rej" \) -print
echo ""

# 2. Buscar directorios __pycache__
echo "--- Directorios __pycache__ encontrados ---"
find . -type d -name "__pycache__" -print
echo ""

# 3. Buscar compilados Python sueltos
echo "--- Compilados Python (.pyc/.pyo) encontrados ---"
find . \( -name "*.pyc" -o -name "*.pyo" \) -print
echo ""

# Preguntar al usuario
echo "============================================="
read -p "¿Deseas eliminar estos archivos? (sí/no): " RESPUESTA

# Convertir respuesta a minúsculas para evitar errores
RESPUESTA=$(echo "$RESPUESTA" | tr '[:upper:]' '[:lower:]')

if [ "$RESPUESTA" = "sí" ] || [ "$RESPUESTA" = "si" ] || [ "$RESPUESTA" = "s" ]; then
    echo ""
    echo "Limpiando..."

    # Ejecutar eliminación
    find . \( -name "*.bak*" -o -name "*~" -o -name "*.orig" -o -name "*.rej" \) -delete
    find . -type d -name "__pycache__" -prune -exec rm -rf {} +
    find . \( -name "*.pyc" -o -name "*.pyo" \) -delete

    echo "¡Limpieza completada con éxito!"
else
    echo ""
    echo "Operación cancelada. No se borró ningún archivo."
fi
