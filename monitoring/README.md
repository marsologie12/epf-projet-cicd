# Stack de monitoring (Prometheus + Grafana + Alertmanager)

```bash
cp alertmanager/alertmanager.example.yml alertmanager/alertmanager.yml   # renseigner le webhook Discord
docker compose up -d --build
```

Le `build.context` du service `app` vaut `..` : le kit est prévu pour être copié dans `monitoring/` d'un dépôt dont l'application est à la racine (c'est le cas du dépôt template du projet). Adaptez-le si l'application est ailleurs.

| Service | URL |
|---|---|
| Application | http://localhost:3000 (`/health`, `/metrics`, `/slow?ms=1500`, `/boom`) |
| Prometheus | http://localhost:9090 |
| Alertmanager | http://localhost:9093 |
| Grafana | http://localhost:3001 (admin / admin) — dashboard « EPF App » provisionné |
| node-exporter | http://localhost:9100/metrics |

Recharger la configuration Prometheus après modification de `prometheus/*.yml` :

```bash
curl -X POST localhost:9090/-/reload
```

Arrêter : `docker compose down` (`-v` pour effacer les données).
