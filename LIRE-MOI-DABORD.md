# ⚠️ LIRE EN PREMIER - Problèmes Identifiés

## 🔍 Analyse Effectuée

J'ai analysé en détail votre projet Documenso et identifié **pourquoi il ne démarre pas**.

---

## ❌ Problèmes Trouvés

### 1. 🔴 **CRITIQUE** : Node.js Version Incompatible

```
Votre version : Node.js v20.18.3
Requis       : Node.js >= 22.0.0
```

**Pourquoi ça ne marche pas ?**
- Le projet utilise des fonctionnalités exclusives à Node.js 22+
- Certains packages ne fonctionnent pas avec Node.js 20
- C'est la cause principale des erreurs au démarrage

### 2. 🟠 **MAJEUR** : Conflit de Port

```
Erreur : "Port 3000 is already in use"
```

**Pourquoi ça arrive ?**
- Vous utilisez déjà le port 3000 pour une autre application
- Même si nous avons modifié `.env` avec `PORT=3001`, Vite ne le lit pas correctement
- Il faut créer un fichier `.env.local` spécifique

---

## ✅ Solution Automatique (RECOMMANDÉ)

### Un Seul Script pour Tout Réparer

```bash
cd /home/olivier/projets/documentso/documenso
./fix-setup.sh
```

**Ce script va :**
1. ✅ Vérifier votre version de Node.js
2. ✅ Proposer d'installer Node.js 22 (via NVM)
3. ✅ Créer le fichier `.env.local` avec le bon port (3001)
4. ✅ Nettoyer et réinstaller les dépendances
5. ✅ Configurer Prisma et la base de données
6. ✅ Tout préparer pour le démarrage

**Durée estimée : 5-10 minutes**

---

## 🛠️ Solution Manuelle (Si vous préférez)

### Étape 1 : Installer Node.js 22

```bash
# Si NVM est installé
nvm install 22
nvm use 22
nvm alias default 22

# Vérifier
node -v  # Doit afficher v22.x.x
```

### Étape 2 : Configurer le Port

```bash
cd /home/olivier/projets/documentso/documenso

cat > .env.local << 'EOF'
PORT=3001
NEXT_PUBLIC_WEBAPP_URL=http://localhost:3001
EOF
```

### Étape 3 : Réinstaller

```bash
rm -rf node_modules package-lock.json
npm install
npm run prisma:generate
```

### Étape 4 : Démarrer

```bash
./deploy-local.sh start:dev
sleep 15  # Attendre PostgreSQL
npm run prisma:migrate-dev
npm run prisma:seed
npm run translate:compile
npm run dev
```

---

## 📚 Documentation Créée

J'ai créé plusieurs fichiers pour vous aider :

| Fichier | Description |
|---------|-------------|
| **DEMARRAGE-RAPIDE.md** | Guide pas-à-pas complet |
| **ANALYSE-PROBLEMES.md** | Analyse technique détaillée |
| **fix-setup.sh** | Script de correction automatique |
| **deploy-local.sh** | Script de gestion (amélioré) |
| **Claude.md** | Documentation complète du projet |
| **DOCKER.md** | Guide Docker |
| **PORT-CONFIG.md** | Configuration du port |

---

## 🎯 Que Faire Maintenant ?

### Option 1 : Script Automatique (5 min)

```bash
./fix-setup.sh
```

### Option 2 : Lire la Documentation (10 min)

```bash
# Ouvrez ce fichier pour comprendre en détail
cat DEMARRAGE-RAPIDE.md
```

### Option 3 : Analyser les Problèmes (15 min)

```bash
# Pour une analyse technique approfondie
cat ANALYSE-PROBLEMES.md
```

---

## 🌐 Après la Correction

Une fois tout configuré, vous pourrez accéder à :

- **Application** : http://localhost:3001
- **Emails** : http://localhost:9000
- **MinIO (S3)** : http://localhost:9001
- **PostgreSQL** : localhost:54320

---

## 🆘 Besoin d'Aide ?

### Vérifier les Prérequis

```bash
# Version Node.js (doit être >= 22)
node -v

# Docker installé
docker --version

# Services Docker démarrés
./deploy-local.sh status
```

### Logs en Cas de Problème

```bash
# Voir tous les logs
./deploy-local.sh logs

# Logs d'un service spécifique
./deploy-local.sh logs database
```

---

## 📝 Résumé Technique

**Pourquoi ça ne marchait pas :**
1. Node.js v20 incompatible avec le code qui nécessite v22+
2. Variable d'environnement `PORT` pas correctement propagée à Vite
3. Le `.env` seul ne suffit pas, il faut `.env.local` pour Vite

**Ce qui a été corrigé :**
1. ✅ Script de vérification stricte de la version Node.js
2. ✅ Création automatique de `.env.local` avec le bon port
3. ✅ Script de correction automatique complet
4. ✅ Documentation exhaustive avec solutions
5. ✅ Amélioration du script `deploy-local.sh`

---

## ⚡ Démarrage Ultra-Rapide

Si vous êtes pressé et voulez juste que ça marche :

```bash
# 1. Installer Node.js 22 (si pas déjà fait)
nvm install 22 && nvm use 22

# 2. Tout corriger automatiquement
./fix-setup.sh

# 3. Démarrer
./deploy-local.sh start:dev && npm run dev
```

**Temps total : ~10 minutes**

---

**🎉 Bon développement !**

Si vous avez d'autres questions, consultez `DEMARRAGE-RAPIDE.md` ou `ANALYSE-PROBLEMES.md`.

