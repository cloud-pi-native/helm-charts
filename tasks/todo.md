# Helm-docs — ticket #328

- [ ] Valider l’approche et l’espace de travail isolé `../helm-charts.328-helm-docs`, branche `fix/helm-docs-version` depuis `origin/main`.
- [ ] Faire appeler le même script de génération par `update-chart` et par la CI ; conserver la vérification `git diff --exit-code` uniquement dans la CI et limiter `update-chart` au chart demandé.
- [ ] Vérifier la syntaxe shell et les workflows ; comparer la génération avant/après, puis vérifier que le contrôle échoue sur un README altéré.
- [ ] Publier la MR en brouillon liée à #328, relire les métadonnées et vérifier que `cloud-pi-native/socle` est le seul reviewer demandé.

## Revue

À renseigner après validation. Ce fichier de suivi local ne sera pas inclus dans la MR.
