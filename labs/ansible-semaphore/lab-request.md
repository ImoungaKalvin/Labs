# Lab Ansible + Semaphore — demande Muse

Premier test du pont Muse ↔ env-maker (voir `PONT-MUSE.md` à la racine du dépôt).

## Objectif

Monter, sur la VM `lab-host`, une stack **Ansible + Semaphore UI** comparable à la
chaîne de sauvegarde de configurations réseau que Kalvin opère chez Thales
(Ansible, Semaphore, inventaire, versionnement), en version lab légère.

## Ce qu'env-maker doit construire

- Dossier du lab : `~/labs/ansible-semaphore/` sur la VM.
- `docker-compose.yml` : Semaphore (`semaphoreui/semaphore:latest`, port hôte 3000)
  + PostgreSQL 16 (interne uniquement, aucun port exposé).
- Réseau dédié `lab-net`, sous-réseau `172.30.0.0/24`.
- Scripts `up.sh`, `down.sh`, `status.sh` ; démarrage en une commande : `./up.sh`.
- `inventory.yml` de départ, prêt à être branché dans Semaphore.
- `.env` avec des secrets de lab générés aléatoirement (jamais de mot de passe réel),
  `ACCESS.md` avec les accès — **les deux restent locaux à la VM, jamais commités**.
- Vérification de santé avant de déclarer le lab prêt : conteneurs up, Semaphore
  répond sur le port 3000.
- Semaphore joignable depuis Windows via `http://192.168.56.10:3000`.

## Export de statut (obligatoire)

À la fin, écrire `labs/ansible-semaphore/env-status.json` **dans le dépôt**
(`~/Labs/labs/ansible-semaphore/env-status.json`), au format décrit dans
`PONT-MUSE.md` : statut, services et URLs, ressources utilisées, commandes,
notes, horodatage. **Aucun identifiant dans cet export.**
Mettre aussi `status:` à jour dans `lab.yaml` (`ready` ou `failed` + raison),
puis proposer le commit et le push.

## Contraintes

- Lab `light` : budget RAM 2 Go maximum, 2 vCPU.
- Images officielles uniquement.
- Aucune suppression sans confirmation de Kalvin.
- En cas d'échec : étape, erreur exacte, cause probable, correction proposée,
  2 tentatives maximum par étape puis demander.

## Étapes pédagogiques (côté Muse, env-maker n'y touche pas)

1. Démarrer la stack et se connecter à Semaphore.
2. Créer le projet et l'inventaire.
3. Lancer un premier playbook de sauvegarde.
