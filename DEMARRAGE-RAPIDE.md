# 🚀 Guide de Démarrage Rapide - Documenso

## ⚠️ Problèmes Identifiés et Solutions

Suite à l'analyse du projet, voici les problèmes rencontrés et comment les résoudre :

---

## 🔴 Problème #1 : Version de Node.js Incompatible

### Le Problème
- **Votre version** : Node.js v20.18.3
- **Requis** : Node.js >= 22.0.0
- **Impact** : L'application ne démarre pas

### ✅ Solution

#### Option 1 : Script Automatique (RECOMMANDÉ)

```bash
cd /home/olivier/projets/documentso/documenso
./fix-setup.sh
```

Ce script va :
- ✅ Vérifier votre version Node.js
- ✅ Proposer d'installer Node.js 22 via NVM
- ✅ Créer le fichier `.env.local` avec le bon port
- ✅ Réinstaller les dépendances
- ✅ Configurer Prisma et la base de données

#### Option 2 : Installation Manuelle de Node.js 22

**Avec NVM (recommandé)** :
```bash
# Si NVM n'est pas installé
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.0/install.sh | bash
source ~/.bashrc

# Installer Node 22
nvm install 22
nvm use 22
nvm alias default 22

# Vérifier
node -v  # Doit afficher v22.x.x
```

**Ou téléchargement direct** :
- Visitez https://nodejs.org/
- Téléchargez la version 22.x LTS
- Installez-la

---

## 🟠 Problème #2 : Port 3000 Déjà Utilisé

### Le Problème
- Le port 3000 est déjà occupé par une autre application
- Même avec `PORT=3001` dans `.env`, Vite utilise toujours le port 3000

### ✅ Solution

Créer un fichier `.env.local` :

```bash
cd /home/olivier/projets/documentso/documenso

cat > .env.local << 'EOF'
PORT=3001
NEXT_PUBLIC_WEBAPP_URL=http://localhost:3001
EOF
```

Ce fichier `.env.local` a la priorité sur `.env` et sera correctement lu par Vite.

---

## 📋 Procédure de Démarrage Complète

### Étape 1 : Corriger les Problèmes

```bash
cd /home/olivier/projets/documentso/documenso

# Utiliser le script de correction automatique
./fix-setup.sh
```

**OU** manuellement :

```bash
# 1. Installer Node.js 22
nvm install 22
nvm use 22

# 2. Créer .env.local
cat > .env.local << 'EOF'
PORT=3001
NEXT_PUBLIC_WEBAPP_URL=http://localhost:3001
EOF

# 3. Réinstaller les dépendances
rm -rf node_modules package-lock.json
npm install

# 4. Générer Prisma
npm run prisma:generate
```

### Étape 2 : Démarrer les Services Docker

```bash
# Démarrer PostgreSQL, Mail (Inbucket), et MinIO
./deploy-local.sh start:dev

# Vérifier que tout est démarré
./deploy-local.sh status
```

Attendez environ 15 secondes pour que PostgreSQL soit complètement démarré.

### Étape 3 : Configurer la Base de Données

```bash
# Exécuter les migrations
npm run prisma:migrate-dev

# Seed la base de données avec des données de test
npm run prisma:seed

# Compiler les traductions
npm run translate:compile
```

### Étape 4 : Lancer l'Application

```bash
npm run dev
```

L'application devrait démarrer et afficher :
```
  ➜  Local:   http://localhost:3001/
  ➜  Network: use --host to expose
```

---

## 🌐 Accès aux Services

Une fois tout démarré :

| Service | URL | Credentials |
|---------|-----|-------------|
| 🌐 **Application** | **http://localhost:3001** | - |
| 📧 Emails | http://localhost:9000 | - |
| 🗄️ MinIO (S3) | http://localhost:9001 | documenso / password |
| 💾 PostgreSQL | localhost:54320 | documenso / password |
| 🔍 Prisma Studio | `npm run prisma:studio` | - |

---

## 🆘 Dépannage

### Erreur : "Port 3001 is already in use"

```bash
# Trouver quel processus utilise le port
lsof -i :3001

# Arrêter ce processus ou changer de port
# Modifier .env.local avec PORT=3002
```

### Erreur : "Cannot find module @prisma/client"

```bash
# Régénérer le client Prisma
npm run prisma:generate
```

### Les services Docker ne démarrent pas

```bash
# Voir les logs
./deploy-local.sh logs

# Redémarrer
./deploy-local.sh stop
./deploy-local.sh start:dev
```

### L'application ne se connecte pas à la base de données

```bash
# Vérifier que PostgreSQL est démarré
docker ps | grep postgres

# Vérifier les logs PostgreSQL
./deploy-local.sh logs database

# Recréer la base
./deploy-local.sh db:reset
```

---

## 📁 Fichiers Importants

| Fichier | Description |
|---------|-------------|
| `.env` | Configuration principale (créé depuis .env.example) |
| `.env.local` | Configuration locale (surcharge .env, ignoré par git) |
| `deploy-local.sh` | Script de gestion des services |
| `fix-setup.sh` | Script de correction automatique |
| `ANALYSE-PROBLEMES.md` | Analyse détaillée des problèmes |

---

## 🎯 Workflow Quotidien

Une fois la configuration initiale faite :

```bash
# Matin - Démarrage
./deploy-local.sh start:dev    # Démarre les services Docker
npm run dev                     # Lance l'app

# Développement
# → L'app se recharge automatiquement
# → Les emails vont dans http://localhost:9000
# → Les logs s'affichent dans le terminal

# Soir - Arrêt
# Ctrl+C pour arrêter npm run dev
./deploy-local.sh stop          # Arrête les services Docker
```

---

## 📚 Documentation Complète

- **Claude.md** - Vue d'ensemble du projet
- **DOCKER.md** - Guide Docker détaillé
- **README.deployment.md** - Guide de déploiement
- **ANALYSE-PROBLEMES.md** - Analyse technique des problèmes
- **PORT-CONFIG.md** - Configuration du port

---

## ✅ Checklist de Vérification

Avant de signaler un problème, vérifiez :

- [ ] Node.js version >= 22 : `node -v`
- [ ] Le fichier `.env.local` existe avec `PORT=3001`
- [ ] Les services Docker sont démarrés : `./deploy-local.sh status`
- [ ] PostgreSQL est accessible : `psql -h localhost -p 54320 -U documenso -d documenso`
- [ ] Le port 3001 est libre : `lsof -i :3001`
- [ ] Les dépendances sont installées : `ls node_modules | wc -l` (doit être > 1000)
- [ ] Prisma est généré : `ls node_modules/.prisma/client`

---

## 🎉 Prêt à Démarrer !

Si vous avez suivi toutes les étapes, votre environnement est maintenant configuré.

Commande rapide pour tout démarrer :

```bash
./fix-setup.sh && ./deploy-local.sh start:dev && npm run dev
```

**Bon développement ! 🚀**

