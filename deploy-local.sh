#!/bin/bash

###############################################################################
# Script de déploiement local Documenso
# Auteur: Documenso Team
# Description: Script pour gérer facilement Documenso en local
###############################################################################

set -e

# Couleurs pour les messages
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Variables
COMPOSE_FILE_DEV="docker-compose.dev.yml"
COMPOSE_FILE_PROD="docker-compose.yml"
ENV_FILE=".env"
ENV_EXAMPLE=".env.example"
ENV_DOCKER=".env.docker"
CERT_DIR="./certs"
CERT_FILE="$CERT_DIR/cert.p12"

###############################################################################
# Fonctions utilitaires
###############################################################################

print_header() {
    echo -e "${BLUE}"
    echo "╔═══════════════════════════════════════════════════════════════╗"
    echo "║        🚀 Documenso - Script de déploiement local 🚀         ║"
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

check_dependencies() {
    print_info "Vérification des dépendances..."
    
    local missing_deps=()
    
    if ! command -v docker &> /dev/null; then
        missing_deps+=("docker")
    fi
    
    if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
        missing_deps+=("docker-compose")
    fi
    
    if ! command -v node &> /dev/null; then
        missing_deps+=("node")
    fi
    
    if ! command -v npm &> /dev/null; then
        missing_deps+=("npm")
    fi
    
    if [ ${#missing_deps[@]} -ne 0 ]; then
        print_error "Dépendances manquantes: ${missing_deps[*]}"
        echo ""
        echo "Installez les dépendances manquantes avant de continuer:"
        echo "  - Docker: https://docs.docker.com/get-docker/"
        echo "  - Node.js (v22+): https://nodejs.org/"
        exit 1
    fi
    
    # Vérifier les versions
    NODE_VERSION=$(node -v | cut -d'v' -f2 | cut -d'.' -f1)
    if [ "$NODE_VERSION" -lt 22 ]; then
        print_error "Node.js v$NODE_VERSION détectée. Version 22+ REQUISE."
        echo ""
        echo "Documenso nécessite Node.js version 22 ou supérieure pour fonctionner."
        echo ""
        echo "Pour installer Node.js 22 :"
        echo "  1. Avec NVM (recommandé) :"
        echo "     ${GREEN}nvm install 22${NC}"
        echo "     ${GREEN}nvm use 22${NC}"
        echo "     ${GREEN}nvm alias default 22${NC}"
        echo ""
        echo "  2. Ou utilisez le script de correction automatique :"
        echo "     ${GREEN}./fix-setup.sh${NC}"
        echo ""
        echo "  3. Ou téléchargez depuis : https://nodejs.org/"
        echo ""
        exit 1
    fi
    
    print_success "Toutes les dépendances sont installées"
}

generate_env_file() {
    if [ -f "$ENV_FILE" ]; then
        print_warning "Le fichier .env existe déjà"
        read -p "Voulez-vous le régénérer? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            print_info "Conservation du fichier .env existant"
            return
        fi
    fi
    
    print_info "Génération du fichier .env..."
    
    if [ -f "$ENV_EXAMPLE" ]; then
        cp "$ENV_EXAMPLE" "$ENV_FILE"
        print_success "Fichier .env créé depuis .env.example"
    else
        print_error "Fichier .env.example introuvable"
        exit 1
    fi
}

generate_secrets() {
    print_info "Génération des secrets sécurisés..."
    
    if ! command -v openssl &> /dev/null; then
        print_warning "openssl non disponible, utilisation de valeurs par défaut"
        return
    fi
    
    NEXTAUTH_SECRET=$(openssl rand -hex 32)
    ENCRYPTION_KEY=$(openssl rand -hex 32)
    ENCRYPTION_SECONDARY_KEY=$(openssl rand -hex 32)
    
    # Remplacer dans le fichier .env si les valeurs par défaut sont présentes
    if grep -q "NEXTAUTH_SECRET=\"secret\"" "$ENV_FILE" 2>/dev/null; then
        sed -i.bak "s/NEXTAUTH_SECRET=\"secret\"/NEXTAUTH_SECRET=\"$NEXTAUTH_SECRET\"/" "$ENV_FILE"
    fi
    
    if grep -q "NEXT_PRIVATE_ENCRYPTION_KEY=\"CAFEBABE\"" "$ENV_FILE" 2>/dev/null; then
        sed -i.bak "s/NEXT_PRIVATE_ENCRYPTION_KEY=\"CAFEBABE\"/NEXT_PRIVATE_ENCRYPTION_KEY=\"$ENCRYPTION_KEY\"/" "$ENV_FILE"
    fi
    
    if grep -q "NEXT_PRIVATE_ENCRYPTION_SECONDARY_KEY=\"DEADBEEF\"" "$ENV_FILE" 2>/dev/null; then
        sed -i.bak "s/NEXT_PRIVATE_ENCRYPTION_SECONDARY_KEY=\"DEADBEEF\"/NEXT_PRIVATE_ENCRYPTION_SECONDARY_KEY=\"$ENCRYPTION_SECONDARY_KEY\"/" "$ENV_FILE"
    fi
    
    rm -f "$ENV_FILE.bak" 2>/dev/null
    
    print_success "Secrets générés et ajoutés à .env"
}

generate_certificate() {
    print_info "Génération du certificat de signature..."
    
    mkdir -p "$CERT_DIR"
    
    if [ -f "$CERT_FILE" ]; then
        print_warning "Un certificat existe déjà"
        read -p "Voulez-vous le régénérer? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            print_info "Conservation du certificat existant"
            return
        fi
    fi
    
    if ! command -v openssl &> /dev/null; then
        print_error "openssl est requis pour générer un certificat"
        exit 1
    fi
    
    # Générer le certificat auto-signé
    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
        -keyout "$CERT_DIR/private.key" \
        -out "$CERT_DIR/certificate.crt" \
        -subj "/C=FR/ST=France/L=Paris/O=Documenso/CN=localhost" 2>/dev/null
    
    # Convertir en format PKCS12
    openssl pkcs12 -export -out "$CERT_FILE" \
        -inkey "$CERT_DIR/private.key" \
        -in "$CERT_DIR/certificate.crt" \
        -passout pass: 2>/dev/null
    
    # Nettoyer les fichiers temporaires
    rm -f "$CERT_DIR/private.key" "$CERT_DIR/certificate.crt"
    
    print_success "Certificat généré: $CERT_FILE"
}

install_dependencies() {
    print_info "Installation des dépendances npm..."
    npm install
    print_success "Dépendances installées"
}

setup_database() {
    print_info "Configuration de la base de données..."
    
    print_info "Exécution des migrations..."
    npm run prisma:migrate-dev
    
    print_info "Seed de la base de données..."
    npm run prisma:seed
    
    print_success "Base de données configurée"
}

compile_translations() {
    print_info "Compilation des traductions..."
    npm run translate:compile
    print_success "Traductions compilées"
}

start_services_dev() {
    print_info "Démarrage des services de développement (DB, Mail, S3)..."
    docker compose -f "$COMPOSE_FILE_DEV" up -d
    print_success "Services de développement démarrés"
}

stop_services_dev() {
    print_info "Arrêt des services de développement..."
    docker compose -f "$COMPOSE_FILE_DEV" down
    print_success "Services de développement arrêtés"
}

start_services_prod() {
    print_info "Démarrage de tous les services (mode production)..."
    docker compose -f "$COMPOSE_FILE_PROD" up -d
    print_success "Services de production démarrés"
}

stop_services_prod() {
    print_info "Arrêt des services de production..."
    docker compose -f "$COMPOSE_FILE_PROD" down
    print_success "Services de production arrêtés"
}

build_app() {
    print_info "Build de l'application..."
    npm run build
    print_success "Application compilée"
}

show_access_points() {
    echo ""
    echo -e "${GREEN}╔═══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║              Points d'accès de l'application                  ║${NC}"
    echo -e "${GREEN}╚═══════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "  🌐 Application:       ${BLUE}http://localhost:3001${NC}"
    echo -e "  📧 Mailserver (Web):  ${BLUE}http://localhost:9000${NC}"
    echo -e "  🗄️  MinIO Console:     ${BLUE}http://localhost:9001${NC}"
    echo -e "  💾 PostgreSQL:        ${BLUE}localhost:54320${NC}"
    echo ""
    echo -e "  Credentials MinIO:    ${YELLOW}documenso / password${NC}"
    echo -e "  Credentials PostgreSQL: ${YELLOW}documenso / password${NC}"
    echo ""
}

show_logs() {
    local service=$1
    if [ -z "$service" ]; then
        docker compose -f "$COMPOSE_FILE_DEV" logs -f
    else
        docker compose -f "$COMPOSE_FILE_DEV" logs -f "$service"
    fi
}

show_status() {
    print_info "État des services de développement:"
    docker compose -f "$COMPOSE_FILE_DEV" ps
    echo ""
    print_info "État des services de production:"
    docker compose -f "$COMPOSE_FILE_PROD" ps
}

clean_all() {
    print_warning "Cette action va supprimer tous les containers, volumes et données"
    read -p "Êtes-vous sûr? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "Annulation"
        return
    fi
    
    print_info "Arrêt et suppression des services de développement..."
    docker compose -f "$COMPOSE_FILE_DEV" down -v 2>/dev/null || true
    
    print_info "Arrêt et suppression des services de production..."
    docker compose -f "$COMPOSE_FILE_PROD" down -v 2>/dev/null || true
    
    print_info "Nettoyage des node_modules..."
    rm -rf node_modules
    
    print_success "Nettoyage terminé"
}

###############################################################################
# Commandes principales
###############################################################################

cmd_setup_dev() {
    print_header
    print_info "Configuration de l'environnement de développement..."
    echo ""
    
    check_dependencies
    generate_env_file
    install_dependencies
    start_services_dev
    
    print_info "Attente du démarrage des services..."
    sleep 10
    
    setup_database
    compile_translations
    
    print_success "Configuration terminée!"
    show_access_points
    
    echo -e "${GREEN}Pour démarrer l'application:${NC}"
    echo -e "  ${BLUE}npm run dev${NC}"
    echo ""
}

cmd_setup_prod() {
    print_header
    print_info "Configuration de l'environnement de production..."
    echo ""
    
    check_dependencies
    
    if [ ! -f "$ENV_DOCKER" ]; then
        print_error "Fichier $ENV_DOCKER introuvable"
        exit 1
    fi
    
    cp "$ENV_DOCKER" "$ENV_FILE"
    generate_secrets
    generate_certificate
    
    print_info "Build de l'image Docker..."
    docker compose -f "$COMPOSE_FILE_PROD" build
    
    start_services_prod
    
    print_info "Attente du démarrage des services..."
    sleep 15
    
    print_success "Configuration terminée!"
    show_access_points
}

cmd_start_dev() {
    print_header
    start_services_dev
    show_access_points
    echo -e "${GREEN}Pour démarrer l'application:${NC}"
    echo -e "  ${BLUE}npm run dev${NC}"
    echo ""
}

cmd_start_prod() {
    print_header
    start_services_prod
    show_access_points
}

cmd_stop() {
    print_header
    stop_services_dev
    stop_services_prod
}

cmd_restart() {
    print_header
    cmd_stop
    sleep 2
    cmd_start_dev
}

cmd_logs() {
    show_logs "$1"
}

cmd_status() {
    print_header
    show_status
}

cmd_cert() {
    print_header
    generate_certificate
}

cmd_clean() {
    print_header
    clean_all
}

cmd_db_reset() {
    print_header
    print_warning "Cette action va réinitialiser la base de données"
    read -p "Êtes-vous sûr? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "Annulation"
        return
    fi
    
    print_info "Réinitialisation de la base de données..."
    npm run prisma:migrate-reset
    print_success "Base de données réinitialisée"
}

cmd_db_backup() {
    print_header
    local backup_file="backup_$(date +%Y%m%d_%H%M%S).sql"
    print_info "Sauvegarde de la base de données..."
    docker compose -f "$COMPOSE_FILE_DEV" exec -T database pg_dump -U documenso documenso > "$backup_file"
    print_success "Backup créé: $backup_file"
}

cmd_db_studio() {
    print_header
    print_info "Ouverture de Prisma Studio..."
    npm run prisma:studio
}

cmd_help() {
    print_header
    echo "Usage: $0 [COMMAND]"
    echo ""
    echo "Commandes disponibles:"
    echo ""
    echo "  ${GREEN}setup:dev${NC}          Configuration complète pour le développement"
    echo "  ${GREEN}setup:prod${NC}         Configuration complète pour la production"
    echo ""
    echo "  ${GREEN}start:dev${NC}          Démarrer les services de développement (DB, Mail, S3)"
    echo "  ${GREEN}start:prod${NC}         Démarrer tous les services (mode production)"
    echo "  ${GREEN}stop${NC}               Arrêter tous les services"
    echo "  ${GREEN}restart${NC}            Redémarrer les services"
    echo ""
    echo "  ${GREEN}logs${NC} [service]     Afficher les logs (optionnel: service spécifique)"
    echo "  ${GREEN}status${NC}             Afficher l'état des services"
    echo ""
    echo "  ${GREEN}cert${NC}               Générer un certificat de signature"
    echo ""
    echo "  ${GREEN}db:reset${NC}           Réinitialiser la base de données"
    echo "  ${GREEN}db:backup${NC}          Sauvegarder la base de données"
    echo "  ${GREEN}db:studio${NC}          Ouvrir Prisma Studio"
    echo ""
    echo "  ${GREEN}clean${NC}              Supprimer tous les containers et données"
    echo "  ${GREEN}help${NC}               Afficher cette aide"
    echo ""
    echo "Exemples:"
    echo "  $0 setup:dev           # Configuration initiale pour le développement"
    echo "  $0 start:dev           # Démarrer uniquement les services Docker"
    echo "  $0 logs                # Voir tous les logs"
    echo "  $0 logs database       # Voir les logs de PostgreSQL"
    echo ""
}

###############################################################################
# Point d'entrée principal
###############################################################################

main() {
    case "${1:-help}" in
        setup:dev)
            cmd_setup_dev
            ;;
        setup:prod)
            cmd_setup_prod
            ;;
        start:dev)
            cmd_start_dev
            ;;
        start:prod)
            cmd_start_prod
            ;;
        stop)
            cmd_stop
            ;;
        restart)
            cmd_restart
            ;;
        logs)
            cmd_logs "$2"
            ;;
        status)
            cmd_status
            ;;
        cert)
            cmd_cert
            ;;
        db:reset)
            cmd_db_reset
            ;;
        db:backup)
            cmd_db_backup
            ;;
        db:studio)
            cmd_db_studio
            ;;
        clean)
            cmd_clean
            ;;
        help|--help|-h)
            cmd_help
            ;;
        *)
            print_error "Commande inconnue: $1"
            echo ""
            cmd_help
            exit 1
            ;;
    esac
}

main "$@"

