# Configuration du Port 3001

## ✅ Configuration Effectuée

Votre installation Documenso a été configurée pour utiliser le **port 3001** au lieu du port 3000 par défaut.

### Fichiers Modifiés

1. **`.env`** - Créé et configuré avec :
   ```env
   PORT=3001
   NEXT_PUBLIC_WEBAPP_URL="http://localhost:3001"
   ```

2. **`docker-compose.yml`** - Modifié pour :
   - Port de l'application : `3001:3001`
   - URLs internes mises à jour
   - Healthcheck ajusté

3. **Documentation mise à jour** :
   - `Claude.md`
   - `DOCKER.md`
   - `README.deployment.md`
   - `deploy-local.sh`

## 🚀 Accès à l'Application

### En Mode Développement

```bash
# Démarrer les services (DB, Mail, S3)
./deploy-local.sh start:dev

# Lancer l'application
npm run dev
```

**➡️ Votre application sera accessible sur : http://localhost:3001**

### En Mode Production (Docker)

```bash
# Tout démarrer en production
./deploy-local.sh setup:prod
```

**➡️ L'application sera accessible sur : http://localhost:3001**

## 🌐 Tous les Points d'Accès

| Service | URL | Credentials |
|---------|-----|-------------|
| **🌐 Application Documenso** | **http://localhost:3001** | - |
| 📧 Mailserver (Inbucket) | http://localhost:9000 | - |
| 🗄️ MinIO Console (S3) | http://localhost:9001 | documenso / password |
| 💾 PostgreSQL | localhost:54320 | documenso / password |

## 🔧 Modifier le Port

Si vous souhaitez utiliser un autre port à l'avenir :

### Pour le Développement Local

Modifiez le fichier `.env` :
```env
PORT=3002
NEXT_PUBLIC_WEBAPP_URL="http://localhost:3002"
```

### Pour Docker (Production)

1. Modifiez `.env` :
   ```env
   PORT=3002
   NEXT_PUBLIC_WEBAPP_URL="http://localhost:3002"
   ```

2. Modifiez `docker-compose.yml` :
   ```yaml
   ports:
     - "3002:3002"  # Au lieu de 3001:3001
   ```

3. Redémarrez :
   ```bash
   ./deploy-local.sh stop
   ./deploy-local.sh start:prod
   ```

## 💡 Notes Importantes

- ⚠️ **Port 3000** : Évité car déjà utilisé par une autre application
- ✅ **Port 3001** : Configuré comme nouveau port par défaut
- 🔄 Après tout changement de port, redémarrez l'application
- 📧 Le serveur mail reste sur le port 9000 (pas de conflit)
- 🗄️ MinIO reste sur les ports 9001/9002 (pas de conflit)
- 💾 PostgreSQL reste sur le port 54320 (pas de conflit)

## 🆘 Problèmes ?

Si l'application ne démarre pas :

```bash
# Vérifier si le port est bien libre
netstat -tuln | grep 3001

# Voir les logs
./deploy-local.sh logs

# Redémarrer tout
./deploy-local.sh restart
```

---

**Date de configuration** : 2025-10-29 21:05:16
**Port configuré** : 3001

