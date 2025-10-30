#!/bin/bash

# Script pour démarrer un worker qui traite automatiquement les jobs PENDING
# Ce worker surveille la base de données et traite les jobs d'envoi d'emails

echo "🚀 Démarrage du Job Worker pour Documenso..."
echo ""

# Couleurs
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

while true; do
    echo -e "${YELLOW}⏳ Recherche de jobs PENDING...${NC}"
    
    # Exécuter le script de traitement des jobs
    docker exec documenso-validation-app node /app/process-pending-jobs.js 2>&1 | while IFS= read -r line; do
        if [[ $line == *"✅"* ]]; then
            echo -e "${GREEN}$line${NC}"
        elif [[ $line == *"❌"* ]]; then
            echo -e "${RED}$line${NC}"
        else
            echo "$line"
        fi
    done
    
    # Attendre 10 secondes avant la prochaine vérification
    sleep 10
done

