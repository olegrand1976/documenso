#!/bin/bash

###############################################################################
# Script de correction automatique pour Documenso
# Ce script corrige les problèmes identifiés lors de l'analyse
###############################################################################

set -e

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_header() {
    echo -e "${BLUE}"
    echo "╔═══════════════════════════════════════════════════════════════╗"
    echo "║           🔧 Script de Correction Documenso 🔧                ║"
    echo "╚═══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ Erreur: $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ Attention: $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

check_node_version() {
    print_info "Vérification de la version Node.js..."
    
    NODE_VERSION=$(node -v | cut -d'v' -f2 | cut -d'.' -f1)
    
    if [ "$NODE_VERSION" -lt 22 ]; then
        print_error "Node.js v$NODE_VERSION détectée. Version 22+ REQUISE."
        echo ""
        echo "Le projet Documenso nécessite Node.js version 22 ou supérieure."
        echo ""
        return 1
    fi
    
    print_success "Node.js v$(node -v) - Compatible ✓"
    return 0
}

install_node_22() {
    print_info "Installation de Node.js 22..."
    echo ""
    
    # Vérifier si NVM est installé
    if ! command -v nvm &> /dev/null; then
        # Essayer de charger NVM depuis les emplacements standards
        export NVM_DIR="$HOME/.nvm"
        [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
    fi
    
    # Vérifier à nouveau
    if ! command -v nvm &> /dev/null; then
        print_warning "NVM n'est pas installé."
        echo ""
        echo "Voulez-vous installer NVM pour gérer les versions de Node.js ? (recommandé)"
        read -p "Installer NVM ? (y/N): " -n 1 -r
        echo
        
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            print_info "Installation de NVM..."
            curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.0/install.sh | bash
            
            # Charger NVM
            export NVM_DIR="$HOME/.nvm"
            [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
            
            print_success "NVM installé"
        else
            print_error "NVM requis pour continuer"
            echo ""
            echo "Alternatives :"
            echo "  1. Installer NVM : curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.0/install.sh | bash"
            echo "  2. Installer Node.js 22 manuellement : https://nodejs.org/"
            exit 1
        fi
    fi
    
    # Installer Node.js 22
    print_info "Installation de Node.js 22 via NVM..."
    nvm install 22
    nvm use 22
    nvm alias default 22
    
    print_success "Node.js 22 installé et configuré comme version par défaut"
    
    # Vérifier
    NODE_VERSION=$(node -v)
    print_info "Version actuelle : $NODE_VERSION"
}

create_env_local() {
    print_info "Création du fichier .env.local..."
    
    if [ -f ".env.local" ]; then
        print_warning "Le fichier .env.local existe déjà"
        read -p "Voulez-vous le remplacer ? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            print_info "Conservation du fichier .env.local existant"
            return
        fi
    fi
    
    cat > .env.local << 'EOF'
# Configuration locale - surcharge .env
# Ce fichier est ignoré par git

# Port de l'application
PORT=3001

# URL publique de l'application
NEXT_PUBLIC_WEBAPP_URL=http://localhost:3001
EOF
    
    print_success "Fichier .env.local créé avec PORT=3001"
}

clean_install() {
    print_info "Nettoyage et réinstallation des dépendances..."
    echo ""
    
    print_warning "Cette opération va supprimer node_modules et package-lock.json"
    read -p "Continuer ? (y/N): " -n 1 -r
    echo
    
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "Installation annulée"
        return
    fi
    
    print_info "Suppression de node_modules..."
    rm -rf node_modules
    
    print_info "Suppression de package-lock.json..."
    rm -f package-lock.json
    
    print_info "Installation des dépendances (cela peut prendre plusieurs minutes)..."
    npm install
    
    print_success "Dépendances installées"
}

setup_prisma() {
    print_info "Configuration de Prisma..."
    
    if ! command -v docker &> /dev/null; then
        print_error "Docker n'est pas installé. Impossible de configurer la base de données."
        return 1
    fi
    
    # Vérifier si les services Docker sont démarrés
    if ! docker compose -f docker-compose.dev.yml ps | grep -q "Up"; then
        print_info "Démarrage des services Docker (PostgreSQL, Mail, MinIO)..."
        docker compose -f docker-compose.dev.yml up -d
        
        print_info "Attente du démarrage de PostgreSQL (15 secondes)..."
        sleep 15
    fi
    
    print_info "Génération du client Prisma..."
    npm run prisma:generate
    
    print_info "Exécution des migrations..."
    npm run prisma:migrate-dev || print_warning "Les migrations ont échoué, continuons..."
    
    print_info "Seed de la base de données..."
    npm run prisma:seed || print_warning "Le seed a échoué, continuons..."
    
    print_success "Prisma configuré"
}

compile_translations() {
    print_info "Compilation des traductions..."
    npm run translate:compile
    print_success "Traductions compilées"
}

show_summary() {
    echo ""
    echo -e "${GREEN}╔═══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║                  ✅ Configuration Terminée !                   ║${NC}"
    echo -e "${GREEN}╚═══════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "Pour démarrer l'application :"
    echo ""
    echo -e "  ${BLUE}npm run dev${NC}"
    echo ""
    echo -e "L'application sera accessible sur :"
    echo -e "  ${BLUE}http://localhost:3001${NC}"
    echo ""
    echo -e "Autres services :"
    echo -e "  📧 Emails (Inbucket):  ${BLUE}http://localhost:9000${NC}"
    echo -e "  🗄️  MinIO Console:      ${BLUE}http://localhost:9001${NC} (documenso/password)"
    echo -e "  💾 PostgreSQL:         ${BLUE}localhost:54320${NC} (documenso/password)"
    echo ""
    echo -e "Commandes utiles :"
    echo -e "  ${BLUE}./deploy-local.sh status${NC}      - Voir l'état des services"
    echo -e "  ${BLUE}./deploy-local.sh logs${NC}        - Voir les logs"
    echo -e "  ${BLUE}./deploy-local.sh db:studio${NC}   - Ouvrir Prisma Studio"
    echo ""
}

main() {
    print_header
    
    # Vérification de Node.js
    if ! check_node_version; then
        echo ""
        print_info "Node.js 22 est requis pour continuer."
        read -p "Voulez-vous installer Node.js 22 maintenant ? (y/N): " -n 1 -r
        echo
        
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            install_node_22
        else
            print_error "Installation annulée. Veuillez installer Node.js 22 manuellement."
            exit 1
        fi
    fi
    
    # Création de .env.local
    create_env_local
    
    # Demander si on veut réinstaller
    echo ""
    print_info "Voulez-vous nettoyer et réinstaller les dépendances ?"
    echo "  (Recommandé si vous venez de changer de version Node.js)"
    read -p "Réinstaller ? (y/N): " -n 1 -r
    echo
    
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        clean_install
    fi
    
    # Configuration Prisma
    echo ""
    print_info "Voulez-vous configurer la base de données (Prisma) ?"
    read -p "Configurer ? (y/N): " -n 1 -r
    echo
    
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        setup_prisma
        compile_translations
    fi
    
    # Résumé
    show_summary
}

main "$@"

