# Labs

Repo pour les labs, principalement générés avec Muse / Claude.

## Comment ça marche

- **Muse** (espace « Labs DevOps / NetOps ») dépose les demandes de labs dans
  `labs/<id>/` : `lab-request.md` (énoncé) + `lab.yaml` (schéma strict, `status: requested`).
- **env-maker** (skill Claude, voir `skills/env-maker/SKILL.md`) construit
  l'environnement sur la VM `lab-host`, le vérifie, puis exporte un statut assaini
  `labs/<id>/env-status.json` — aucun identifiant.
- **Muse** relit `env-status.json` et met à jour le suivi du lab.

Le détail du pont est dans `PONT-MUSE.md`.

## Règles

- `.env` et `ACCESS.md` ne sont **jamais** commités (voir `.gitignore`) : les
  identifiants de lab restent sur la machine qui héberge le lab.
- Un seul lab lourd (`weight: heavy`) actif à la fois.
- Destruction d'un lab uniquement sur demande explicite.
