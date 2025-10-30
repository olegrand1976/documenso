# Guide Docker pour Documenso

Ce guide explique comment lancer Documenso localement avec Docker de différentes manières.

## 📋 Prérequis

- Docker >= 20.10
- Docker Compose >= 2.0
- 4 GB RAM minimum
- 10 GB d'espace disque

## 🚀 Méthodes de déploiement

### Option 1 : Développement avec sources locales (Recommandé pour le développement)

Cette méthode lance uniquement les services (PostgreSQL, Mail, MinIO) dans Docker, tandis que l'application Node.js tourne directement sur votre machine pour un rechargement à chaud.

#### Étape 1 : Configuration

```bash
# Copier le fichier d'environnement
cp .env.example .env

# Ou utiliser les valeurs par défaut
```

#### Étape 2 : Lancer les services Docker

```bash
# Lancer uniquement les services (DB, Mail, S3)
docker-compose -f docker-compose.dev.yml up -d

# Vérifier que les services sont démarrés
docker-compose -f docker-compose.dev.yml ps
```

#### Étape 3 : Lancer l'application en développement

```bash
# Installation et démarrage complet (tout-en-un)
npm run d

# OU en étapes séparées :
npm install                         # Installer les dépendances
npm run prisma:migrate-dev          # Migrations de la DB
npm run prisma:seed                 # Seed la base de données
npm run translate:compile           # Compiler les traductions
npm run dev                         # Lancer l'app en mode dev
```

#### Points d'accès

| Service | URL | Credentials |
|---------|-----|-------------|
| 🌐 Application | http://localhost:3000 | - |
| 📧 Mailserver (Inbucket) | http://localhost:9000 | - |
| 🗄️ MinIO Console | http://localhost:9001 | documenso / password |
| 💾 PostgreSQL | localhost:54320 | documenso / password |

#### Arrêt des services

```bash
# Arrêter les services
docker-compose -f docker-compose.dev.yml down

# Arrêter et supprimer les volumes (⚠️ efface les données)
docker-compose -f docker-compose.dev.yml down -v
```

---

### Option 2 : Production locale complète avec Docker

Cette méthode lance TOUT dans Docker, y compris l'application compilée. Idéal pour tester la version production ou déployer rapidement.

#### Étape 1 : Configuration

```bash
# Copier le fichier d'environnement pour Docker
cp .env.docker .env

# Éditer les variables importantes
nano .env
```

Variables importantes à configurer :
```env
NEXTAUTH_SECRET=<générez-un-secret-aléatoire>
NEXT_PRIVATE_ENCRYPTION_KEY=<32-caractères-minimum>
NEXT_PRIVATE_ENCRYPTION_SECONDARY_KEY=<32-caractères-minimum>
NEXT_PUBLIC_WEBAPP_URL=http://localhost:3000
```

Générer des secrets sécurisés :
```bash
openssl rand -hex 32
```

#### Étape 2 : Build et lancement

```bash
# Build l'image Docker (première fois ou après modifications)
docker-compose build

# Lancer tous les services
docker-compose up -d

# Voir les logs en temps réel
docker-compose logs -f documenso
```

#### Étape 3 : Générer le certificat de signature

Le certificat est nécessaire pour signer les documents. Deux options :

**Option A : Génération automatique dans le container**

```bash
# Créer le dossier pour les certificats
mkdir -p certs

# Générer un certificat auto-signé
docker exec -it documenso-app sh -c "
  openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /tmp/private.key \
    -out /tmp/certificate.crt \
    -subj '/C=FR/ST=State/L=City/O=Organization/CN=localhost' && \
  openssl pkcs12 -export -out /opt/documenso/cert.p12 \
    -inkey /tmp/private.key -in /tmp/certificate.crt \
    -passout pass: && \
  rm /tmp/private.key /tmp/certificate.crt
"

# Redémarrer l'application
docker-compose restart documenso
```

**Option B : Utiliser un certificat existant**

```bash
# Copier votre certificat .p12 dans le dossier certs
cp /chemin/vers/votre/cert.p12 ./certs/cert.p12

# Définir le mot de passe dans .env
echo "NEXT_PRIVATE_SIGNING_PASSPHRASE=votre_mot_de_passe" >> .env

# Redémarrer
docker-compose restart documenso
```

#### Étape 4 : Accéder à l'application

Ouvrez http://localhost:3001 dans votre navigateur et créez un compte.

#### Points d'accès

| Service | URL | Credentials |
|---------|-----|-------------|
| 🌐 Application | http://localhost:3001 | - |
| 📧 Mailserver | http://localhost:9000 | - |
| 🗄️ MinIO Console | http://localhost:9001 | documenso / password |
| 💾 PostgreSQL | localhost:54320 | documenso / password |

#### Commandes utiles

```bash
# Voir les logs
docker-compose logs -f documenso

# Redémarrer l'application
docker-compose restart documenso

# Arrêter tous les services
docker-compose down

# Rebuild après modifications du code
docker-compose build --no-cache
docker-compose up -d

# Exécuter les migrations
docker-compose exec documenso npm run prisma:migrate-deploy

# Accéder au shell du container
docker-compose exec documenso sh
```

#### Gestion des données

```bash
# Backup de la base de données
docker-compose exec database pg_dump -U documenso documenso > backup.sql

# Restaurer la base de données
cat backup.sql | docker-compose exec -T database psql -U documenso documenso

# Supprimer toutes les données (⚠️ irréversible)
docker-compose down -v
```

---

### Option 3 : Utiliser l'image Docker officielle

Si vous ne voulez pas builder localement, vous pouvez utiliser l'image pré-construite :

```bash
# Modifier docker-compose.yml
# Remplacer la section build par :
# image: documenso/documenso:latest
# ou
# image: ghcr.io/documenso/documenso:latest

# Puis lancer
docker-compose up -d
```

---

## 🔧 Configuration avancée

### Variables d'environnement importantes

Voir le fichier `.env.example` pour la liste complète. Voici les plus importantes :

#### Authentification OAuth (optionnel)
```env
NEXT_PRIVATE_GOOGLE_CLIENT_ID=
NEXT_PRIVATE_GOOGLE_CLIENT_SECRET=
```

#### Stockage S3 externe (optionnel)
```env
NEXT_PUBLIC_UPLOAD_TRANSPORT=s3
NEXT_PRIVATE_UPLOAD_ENDPOINT=https://s3.amazonaws.com
NEXT_PRIVATE_UPLOAD_REGION=us-east-1
NEXT_PRIVATE_UPLOAD_BUCKET=mon-bucket
NEXT_PRIVATE_UPLOAD_ACCESS_KEY_ID=
NEXT_PRIVATE_UPLOAD_SECRET_ACCESS_KEY=
```

#### SMTP externe (optionnel)
```env
NEXT_PRIVATE_SMTP_TRANSPORT=smtp-auth
NEXT_PRIVATE_SMTP_HOST=smtp.gmail.com
NEXT_PRIVATE_SMTP_PORT=587
NEXT_PRIVATE_SMTP_USERNAME=
NEXT_PRIVATE_SMTP_PASSWORD=
NEXT_PRIVATE_SMTP_SECURE=true
```

#### Désactiver les inscriptions
```env
NEXT_PUBLIC_DISABLE_SIGNUP=1
```

---

## 🐛 Dépannage

### Le container ne démarre pas

```bash
# Vérifier les logs
docker-compose logs documenso

# Vérifier l'état des services
docker-compose ps

# Reconstruire l'image
docker-compose build --no-cache
```

### Erreur de connexion à la base de données

```bash
# Vérifier que PostgreSQL est bien démarré
docker-compose ps database

# Vérifier les logs
docker-compose logs database

# Redémarrer le service
docker-compose restart database
```

### L'application ne répond pas

```bash
# Vérifier le healthcheck
docker-compose ps

# Vérifier les logs
docker-compose logs -f documenso

# Redémarrer
docker-compose restart documenso
```

### Problème de certificat de signature

```bash
# Vérifier que le certificat existe
docker-compose exec documenso ls -la /opt/documenso/

# Regénérer le certificat (voir Étape 3 ci-dessus)

# Vérifier les logs pour plus de détails
docker-compose logs documenso | grep -i cert
```

### Port déjà utilisé

Si le port 3001 est déjà utilisé, modifiez dans `docker-compose.yml` et `.env` :
```yaml
# docker-compose.yml
ports:
  - "3002:3001"  # Utilisera le port 3002 au lieu de 3001
```

```env
# .env
PORT=3001
NEXT_PUBLIC_WEBAPP_URL=http://localhost:3002
```

### Réinitialisation complète

```bash
# Arrêter et supprimer tous les containers, volumes et images
docker-compose down -v
docker system prune -a

# Relancer depuis zéro
docker-compose build --no-cache
docker-compose up -d
```

---

## 📊 Monitoring

### Vérifier la santé de l'application

```bash
# API de santé
curl http://localhost:3001/api/health

# Vérifier tous les services
docker-compose ps
```

### Métriques des containers

```bash
# Stats en temps réel
docker stats

# Utilisation disque
docker system df
```

---

## 🔐 Sécurité

### Pour la production réelle

1. **Changez TOUS les secrets** dans `.env`
2. **Utilisez un certificat SSL/TLS** valide (Let's Encrypt)
3. **Configurez un reverse proxy** (Nginx, Traefik)
4. **Sauvegardez régulièrement** la base de données
5. **Utilisez des volumes externes** pour les données critiques
6. **Limitez l'accès réseau** avec des règles firewall
7. **Activez les logs** et monitoring

### Exemple avec reverse proxy Nginx

```nginx
server {
    listen 80;
    server_name documenso.votredomaine.com;
    
    location / {
        proxy_pass http://localhost:3001;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

---

## 📚 Ressources

- [Documentation officielle](https://docs.documenso.com)
- [Docker Hub](https://hub.docker.com/r/documenso/documenso)
- [GitHub](https://github.com/documenso/documenso)
- [Discord](https://documen.so/discord)

---

## 🆘 Support

Si vous rencontrez des problèmes :

1. Consultez les logs : `docker-compose logs -f`
2. Vérifiez la [documentation officielle](https://docs.documenso.com)
3. Recherchez dans les [issues GitHub](https://github.com/documenso/documenso/issues)
4. Demandez de l'aide sur [Discord](https://documen.so/discord)

