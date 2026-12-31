# Pont « Labs DevOps / NetOps » (Muse) ↔ « env-maker » (Claude) — v2, 31 décembre 2026

## Ce qu'est env-maker (d'après Kalvin)

- Skill Claude en un seul fichier d'instructions (`SKILL.md`) : ni script, ni hook, ni API.
- Entrée : demande en langage naturel ou énoncé de lab (skill compagnon « lab-forge »).
- Sortie : un dossier par lab, déployé et vérifié, accès documentés.
- Hôte : PC Windows 16 Go, VirtualBox + Vagrant. Cible : VM Ubuntu Server « lab-host »
  (~10 Go) avec Docker, containerlab, kind, Terraform, Ansible. Labs dans `~/labs/` sur la VM.
- Arborescence d'un lab : `lab.yaml`, `topology.clab.yml` (réseau), `docker-compose.yml`
  (services), `Vagrantfile` (VM), `kind-config.yaml` (K8s), `terraform/`, scripts
  `up/down/destroy/status/snapshot/restore.sh`, `.env` (jamais partagé), `ACCESS.md`
  (contient des identifiants), `inventory.yml`.
- Global : `~/labs/_host/registry.yaml` (état up/down, RAM, dernière utilisation),
  `~/labs/_host/inventory.md`.
- Contraintes : un seul lab lourd à la fois, confirmation avant suppression,
  ne jamais lire ni exporter `.env`.
- Le skill ne fige pas le schéma de `lab.yaml` : le schéma strict ci-dessous est proposé
  pour être ajouté au skill.

## Rôles

- **Muse / espace Labs** : idées, objectif pédagogique, étapes, journal, progression.
  Génère la demande : `lab-request.md` (énoncé type lab-forge) + `lab.yaml` (schéma strict).
- **Dépôt GitHub `ImoungaKalvin/Labs`** : file d'attente et historique. Muse y pousse les
  demandes ; la VM les récupère par `git pull`. Aucun secret n'y entre jamais.
- **env-maker (Claude, sur la VM ou via zip de scripts)** : déploie, vérifie, documente.
  Écrit un export assaini `env-status.json` que Muse relit pour mettre à jour l'espace.

## Flux

1. Idée choisie dans l'espace Muse → Muse génère `labs/<slug>/lab-request.md` +
   `labs/<slug>/lab.yaml` (status: requested) et les pousse dans le dépôt Labs.
2. Sur la VM lab-host : `git pull`, puis demande à Claude/env-maker :
   « Monte le lab décrit dans labs/<slug>/lab-request.md en respectant lab.yaml ».
   (Niveau 2 plus tard : un watcher sur la VM détecte les nouveaux `lab.yaml` requested.)
3. env-maker déploie dans `~/labs/<slug>/`, vérifie, écrit `ACCESS.md` et `.env` en local
   uniquement, puis exporte `env-status.json` assaini dans le dossier du dépôt.
4. `git push` depuis la VM → Muse relit `env-status.json`, met à jour la carte du lab
   dans l'espace (statut, services, ports, commandes) et coche l'étape « environnement prêt ».
5. Arrêt/destruction : demande symétrique (status: destroy-requested), confirmation de
   Kalvin obligatoire avant toute suppression, comme l'exige déjà le skill.

## Schéma strict proposé pour lab.yaml

```yaml
schema_version: 1
id: ansible-semaphore            # slug, = nom du dossier
title: "Lab Ansible + Semaphore"
status: requested                # requested | building | ready | failed | stopped | destroy-requested | destroyed
spec_version: 1                  # incrémenté à chaque régénération demandée par Muse
requested_by: muse               # muse | manual
objective: >
  Automatiser des sauvegardes de configs avec Ansible, pilotées depuis Semaphore.
level: intermédiaire             # débutant | intermédiaire | avancé
weight: light                    # light | heavy (un seul heavy up à la fois)
host:
  target: lab-host               # VM Ubuntu
  path: ~/labs/ansible-semaphore
resources:
  ram_mb: 2048
  cpu: 2
components:
  - name: semaphore
    type: service                # service | network-device | vm | k8s | terraform
    image: semaphoreui/semaphore:latest
    ports: ["3000:3000"]
    depends_on: [postgres]
  - name: postgres
    type: service
    image: postgres:16
    ports: []                    # interne uniquement
networks:
  - name: lab-net
    subnet: 172.30.0.0/24
artifacts:                       # fichiers attendus dans le dossier du lab
  - docker-compose.yml
  - up.sh
  - down.sh
  - status.sh
  - ACCESS.md
  - inventory.yml
constraints:
  - "Secrets de lab uniquement, générés dans .env, jamais commités"
  - "ACCESS.md reste local, jamais commité"
  - "Démarrage en une commande : ./up.sh"
steps:                           # pédagogie, côté Muse, env-maker n'y touche pas
  - "Démarrer la stack et se connecter à Semaphore"
  - "Créer le projet et l'inventaire"
  - "Lancer un premier playbook de sauvegarde"
```

Règles du schéma : clés en anglais snake_case, `status` et `weight` énumérés,
ports toujours en `"hôte:conteneur"`, aucun secret dans le fichier, `spec_version`
incrémenté par Muse à chaque nouvelle demande sur le même lab.

## Export assaini : env-status.json (env-maker → Muse)

À ajouter comme étape finale du skill. Ne contient **aucun identifiant** :

```json
{
  "id": "ansible-semaphore",
  "status": "ready",
  "spec_version": 1,
  "state": "up",
  "services": [{"name": "semaphore", "url": "http://lab-host:3000", "health": "ok"}],
  "resources_used": {"ram_mb": 1536},
  "commands": {"start": "./up.sh", "stop": "./down.sh", "status": "./status.sh"},
  "notes": ["Premier démarrage ~1 min."],
  "built_at": "2026-12-31T00:30:00+01:00"
}
```

Le `registry.yaml` de la VM peut alimenter cet export, mais ne part jamais tel quel
dans Git s'il contient des accès : seul l'export assaini est commité.

## .gitignore obligatoire dans le dépôt Labs

```gitignore
.env
**/.env
ACCESS.md
**/ACCESS.md
*.tfstate
*.tfstate.*
.terraform/
.vagrant/
```

## Niveaux d'automatisation

1. **Manuel assisté** (maintenant) : Muse pousse la demande, Kalvin pull sur la VM et
   lance env-maker, puis push le statut. Zéro infra, valide le contrat.
2. **Watcher VM** : un petit service sur lab-host surveille le dépôt (pull périodique),
   détecte `status: requested`, lance Claude Code en headless avec le prompt généré,
   commit `env-status.json`. C'est le niveau « automatique » visé.
3. **Export intégré au skill** : env-maker écrit lui-même `env-status.json` et propose
   le commit en fin de déploiement, quel que soit le niveau de déclenchement.

## Garde-fous

- `.env` et `ACCESS.md` ne quittent jamais la VM : ni Git, ni Muse, ni l'espace Labs.
- Un seul lab `heavy` up à la fois ; le watcher refuse de démarrer un second heavy.
- Destruction uniquement sur demande explicite de Kalvin, jamais par le watcher seul.
- Échec = `status: failed` + raison dans env-status.json, remonté tel quel dans l'espace.
