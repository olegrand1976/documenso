# 🔍 Analyse Détaillée des Problèmes de Démarrage

## Date d'analyse : 2025-10-30

---

## ❌ Problèmes Identifiés

### 1. 🚨 CRITIQUE : Version de Node.js Incompatible

**Problème** :
- **Requis** : Node.js >= 22.0.0 (voir `package.json`)
- **Actuel** : Node.js v20.18.3
- **Impact** : Le projet ne fonctionnera PAS correctement avec Node v20

**Preuve** :
```json
// package.json
"engines": {
  "npm": ">=10.7.0",
  "node": ">=22.0.0"
},
```

**Pourquoi c'est critique** :
- Node.js 22 introduit de nouvelles fonctionnalités ES2024
- Certains packages peuvent ne pas fonctionner correctement avec Node v20
- Le projet utilise des fonctionnalités modernes de Node.js

### 2. 🚨 MAJEUR : Port 3000 Toujours Utilisé Malgré la Configuration

**Problème** :
- Le fichier `.env` contient `PORT=3001`
- Mais l'application essaie toujours d'utiliser le port 3000
- Erreur : `Error: Port 3000 is already in use`

**Cause** :
Le fichier `apps/remix/vite.config.ts` lit la variable d'environnement :
```typescript
server: {
  port: parseInt(process.env.PORT || '3000', 10),
  strictPort: true,
},
```

**Pourquoi ça ne fonctionne pas** :
- Le `.env` est chargé par `dotenv` mais PAS par Vite directement
- Vite démarre AVANT que dotenv ne charge les variables
- Le script utilise `npm run with:env -- react-router dev` mais Vite n'a pas accès à la variable PORT

### 3. ⚠️ Secondaire : Le Script ne Gère Pas les Erreurs de Version Node

**Problème** :
Le script `deploy-local.sh` détecte que Node < 22 mais continue quand même avec un simple warning :
```bash
print_warning "Node.js version < 22 détectée. Version 22+ recommandée."
```

**Impact** : L'utilisateur peut continuer et rencontrer des erreurs cryptiques plus tard.

---

## ✅ Solutions Proposées

### Solution 1 : Mettre à Jour Node.js (RECOMMANDÉ)

#### Option A : Avec NVM (Node Version Manager) - MEILLEUR

```bash
# Installer NVM si ce n'est pas déjà fait
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.0/install.sh | bash

# Recharger le shell
source ~/.bashrc

# Installer Node.js 22
nvm install 22

# Définir Node 22 comme version par défaut
nvm use 22
nvm alias default 22

# Vérifier
node -v  # Doit afficher v22.x.x
```

#### Option B : Installation Système (Alternative)

```bash
# Via NodeSource
curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash -
sudo apt-get install -y nodejs

# Vérifier
node -v
```

### Solution 2 : Forcer Vite à Utiliser le Port 3001

#### Option A : Modifier vite.config.ts (TEMPORAIRE)

```typescript
// apps/remix/vite.config.ts
server: {
  port: 3001,  // En dur au lieu de parseInt(process.env.PORT || '3000', 10)
  strictPort: true,
},
```

⚠️ **Inconvénient** : Hard-codé, pas flexible

#### Option B : Variable d'Environnement au Lancement (MIEUX)

```bash
# Au lieu de npm run dev
PORT=3001 npm run dev
```

#### Option C : Script de Lancement Personnalisé (MEILLEUR)

Créer un fichier `.env.local` :
```env
PORT=3001
NEXT_PUBLIC_WEBAPP_URL=http://localhost:3001
```

Et s'assurer que ce fichier est chargé correctement.

### Solution 3 : Améliorer le Script de Déploiement

Ajouter une vérification stricte de la version Node.js :

```bash
check_node_version() {
    NODE_VERSION=$(node -v | cut -d'v' -f2 | cut -d'.' -f1)
    if [ "$NODE_VERSION" -lt 22 ]; then
        print_error "Node.js version $NODE_VERSION détectée. Version 22+ REQUISE."
        echo ""
        echo "Le projet ne fonctionnera PAS avec Node.js < 22."
        echo ""
        echo "Pour installer Node.js 22 :"
        echo "  1. Avec NVM (recommandé) :"
        echo "     nvm install 22"
        echo "     nvm use 22"
        echo ""
        echo "  2. Ou visitez : https://nodejs.org/"
        exit 1
    fi
}
```

---

## 🔧 Plan d'Action Immédiat

### Étape 1 : Mettre à Jour Node.js ⭐ PRIORITÉ ABSOLUE

```bash
# Si NVM est installé
nvm install 22
nvm use 22

# Vérifier
node -v
```

### Étape 2 : Créer le fichier .env.local

```bash
cd /home/olivier/projets/documentso/documenso

cat > .env.local << 'EOF'
# Configuration locale - surcharge .env
PORT=3001
NEXT_PUBLIC_WEBAPP_URL=http://localhost:3001
EOF
```

### Étape 3 : Nettoyer et Réinstaller

```bash
# Nettoyer les dépendances (important après changement de version Node)
rm -rf node_modules package-lock.json

# Réinstaller avec la bonne version de Node
npm install

# Régénérer Prisma
npm run prisma:generate
```

### Étape 4 : Relancer

```bash
# Démarrer les services Docker
./deploy-local.sh start:dev

# Attendre 10 secondes pour que PostgreSQL soit prêt
sleep 10

# Migrations
npm run prisma:migrate-dev

# Seed
npm run prisma:seed

# Compiler les traductions
npm run translate:compile

# Lancer l'app
npm run dev
```

---

## 📊 Tableau Récapitulatif des Problèmes

| Problème | Gravité | Impact | Solution |
|----------|---------|--------|----------|
| Node.js v20 au lieu de v22 | 🔴 CRITIQUE | Application ne démarre pas correctement | Installer Node.js 22 |
| Port 3000 utilisé | 🟠 MAJEUR | Conflit de port | Créer .env.local avec PORT=3001 |
| Script ne bloque pas si Node < 22 | 🟡 MINEUR | Confusion utilisateur | Améliorer la validation |

---

## 🎯 Solution Complète (Copier-Coller)

```bash
#!/bin/bash

echo "🔧 Correction des problèmes Documenso..."
echo ""

# 1. Vérifier NVM
if ! command -v nvm &> /dev/null; then
    echo "❌ NVM non installé. Installation..."
    curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.0/install.sh | bash
    export NVM_DIR="$HOME/.nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
fi

# 2. Installer Node 22
echo "📦 Installation de Node.js 22..."
nvm install 22
nvm use 22
nvm alias default 22

# 3. Vérifier la version
NODE_VERSION=$(node -v)
echo "✅ Node.js version : $NODE_VERSION"

# 4. Se placer dans le projet
cd /home/olivier/projets/documentso/documenso

# 5. Créer .env.local
echo "📝 Création de .env.local..."
cat > .env.local << 'EOF'
PORT=3001
NEXT_PUBLIC_WEBAPP_URL=http://localhost:3001
EOF

# 6. Nettoyer
echo "🧹 Nettoyage..."
rm -rf node_modules package-lock.json

# 7. Réinstaller
echo "📦 Installation des dépendances..."
npm install

# 8. Prisma
echo "🗄️ Configuration Prisma..."
npm run prisma:generate

echo ""
echo "✅ Configuration terminée !"
echo ""
echo "Pour démarrer :"
echo "  ./deploy-local.sh start:dev"
echo "  npm run prisma:migrate-dev"
echo "  npm run prisma:seed"
echo "  npm run translate:compile"
echo "  npm run dev"
echo ""
echo "L'application sera accessible sur http://localhost:3001"
```

---

## 📚 Ressources Utiles

- [Node.js 22 Release Notes](https://nodejs.org/en/blog/release/v22.0.0)
- [NVM Documentation](https://github.com/nvm-sh/nvm)
- [Vite Environment Variables](https://vitejs.dev/guide/env-and-mode.html)
- [Documenso Documentation](https://docs.documenso.com)

---

## 🐛 Logs d'Erreur Complets

```
Error: Port 3000 is already in use
    at Server.onError (file:///home/olivier/projets/documentso/documenso/node_modules/vite/dist/node/chunks/dep-DBxKXgDP.js:25023:18)
    at Server.emit (node:events:518:28)
    at emitErrorNT (node:net:1944:8)
    at processTicksAndRejections (node:internal/process/task_queues:82:21)
```

**Analyse** : 
- Vite essaie de démarrer sur le port 3000
- Ce port est déjà utilisé (probablement par l'autre application mentionnée)
- La variable `PORT` du `.env` n'est pas correctement propagée à Vite

---

## ✨ Améliorations Futures

1. **Script de déploiement amélioré** :
   - Vérification stricte de la version Node.js
   - Création automatique de `.env.local`
   - Détection automatique de ports libres

2. **Configuration** :
   - Utiliser un fichier de config centralisé
   - Meilleure gestion des variables d'environnement

3. **Documentation** :
   - Ajouter section troubleshooting détaillée
   - Vidéos de démarrage

---

**⚠️ IMPORTANT** : La priorité #1 est de mettre à jour Node.js vers la version 22. Sans cela, même si vous résolvez le problème de port, vous rencontrerez d'autres problèmes.

