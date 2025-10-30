# Guide de Déploiement Local Rapide

Ce guide vous permet de démarrer Documenso rapidement en utilisant le script de déploiement automatisé.

## 🚀 Démarrage Rapide (Développement)

### Option 1 : Configuration initiale complète

```bash
./deploy-local.sh setup:dev
```

Cette commande va :
- ✅ Vérifier les dépendances (Docker, Node.js, npm)
- ✅ Créer le fichier `.env` depuis `.env.example`
- ✅ Installer les dépendances npm
- ✅ Démarrer PostgreSQL, Inbucket (mail), MinIO (S3)
- ✅ Exécuter les migrations de base de données
- ✅ Seed la base de données avec des données de test
- ✅ Compiler les traductions

Ensuite, lancez l'application :
```bash
npm run dev
```

### Option 2 : Démarrage des services uniquement

Si vous avez déjà configuré l'environnement :

```bash
./deploy-local.sh start:dev
npm run dev
```

## 🐳 Déploiement Production (Docker complet)

```bash
./deploy-local.sh setup:prod
```

Cette commande va :
- ✅ Construire l'image Docker de l'application
- ✅ Démarrer tous les services (app + DB + mail + S3)
- ✅ Générer un certificat de signature automatiquement

L'application sera accessible sur http://localhost:3001

## 📝 Commandes Disponibles

### Gestion des services

```bash
./deploy-local.sh start:dev      # Démarrer services développement
./deploy-local.sh start:prod     # Démarrer services production
./deploy-local.sh stop           # Arrêter tous les services
./deploy-local.sh restart        # Redémarrer les services
./deploy-local.sh status         # Voir l'état des services
```

### Logs et débogage

```bash
./deploy-local.sh logs           # Voir tous les logs
./deploy-local.sh logs database  # Voir logs d'un service spécifique
./deploy-local.sh logs mailserver
./deploy-local.sh logs minio
```

### Certificat de signature

```bash
./deploy-local.sh cert           # Générer un nouveau certificat
```

### Base de données

```bash
./deploy-local.sh db:studio      # Ouvrir Prisma Studio (interface web)
./deploy-local.sh db:backup      # Sauvegarder la base de données
./deploy-local.sh db:reset       # Réinitialiser la base de données
```

### Nettoyage

```bash
./deploy-local.sh clean          # Supprimer tous les containers et données
```

## 🌐 Points d'Accès

Une fois les services démarrés :

| Service | URL | Credentials |
|---------|-----|-------------|
| 🌐 Application | http://localhost:3001 | - |
| 📧 Mailserver | http://localhost:9000 | - |
| 🗄️ MinIO Console | http://localhost:9001 | documenso / password |
| 💾 PostgreSQL | localhost:54320 | documenso / password |

## 💡 Workflows Courants

### Développement quotidien

```bash
# 1. Démarrer les services
./deploy-local.sh start:dev

# 2. Lancer l'app en mode dev
npm run dev

# 3. Quand vous avez fini
./deploy-local.sh stop
```

### Voir les emails envoyés

1. Démarrez les services : `./deploy-local.sh start:dev`
2. Ouvrez http://localhost:9000 dans votre navigateur
3. Tous les emails envoyés par l'application apparaîtront ici

### Inspecter la base de données

```bash
./deploy-local.sh db:studio
```

Cela ouvrira Prisma Studio sur http://localhost:5555

### Tester en mode production

```bash
# Build et démarrer tout en production
./deploy-local.sh setup:prod

# L'app est accessible sur http://localhost:3001
```

### Réinitialiser complètement

```bash
# Supprimer tout et repartir de zéro
./deploy-local.sh clean

# Reconfigurer
./deploy-local.sh setup:dev
```

## 🔧 Dépendances Requises

- Docker >= 20.10
- Docker Compose >= 2.0
- Node.js >= 22
- npm >= 10.7.0

## 📚 Documentation Complète

Pour plus de détails :
- [Claude.md](./Claude.md) - Vue d'ensemble du projet
- [DOCKER.md](./DOCKER.md) - Guide Docker complet
- [README.md](./README.md) - Documentation officielle

## ❓ Problèmes Courants

### Port déjà utilisé

Si le port 3001 est déjà utilisé, vous pouvez :
1. Arrêter l'application utilisant le port 3001
2. Ou modifier le port dans `.env` : `PORT=3002` et `NEXT_PUBLIC_WEBAPP_URL=http://localhost:3002`

### Les services ne démarrent pas

```bash
# Vérifier les logs
./deploy-local.sh logs

# Redémarrer les services
./deploy-local.sh restart
```

### Erreur de base de données

```bash
# Réinitialiser la base de données
./deploy-local.sh db:reset
```

## 🆘 Aide

Pour afficher toutes les commandes disponibles :

```bash
./deploy-local.sh help
```

