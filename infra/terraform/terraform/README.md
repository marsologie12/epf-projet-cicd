# Lab Terraform (provider Docker)

Infrastructure simulée : réseau + PostgreSQL + N serveurs web (application) + load balancer Nginx.

```bash
terraform init
terraform plan -out=plan.tfplan
terraform apply plan.tfplan
terraform output
curl -i localhost:8080/health          # en-tête X-Upstream = instance qui a répondu
terraform apply -var web_count=3
terraform destroy
```

Variables principales : `web_count`, `app_env`, `app_image` (vide = build depuis `app_context`), `app_context` (par défaut `../..` : le kit est prévu pour vivre dans `infra/terraform/` d'un dépôt dont l'application est à la racine ; utiliser `-var app_context=../epf-app` pour le lancer en place dans `starter/`), `lb_port`.

Le state est local (`terraform.tfstate`, ignoré par Git). En équipe, utilisez un backend distant.
