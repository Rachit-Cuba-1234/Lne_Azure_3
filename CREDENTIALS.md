# Credentials generated during the exercise (template)

> Copy to `CREDENTIALS.filled.md` (ignored by git) and fill in there. **Never commit real secrets: this repo is public.**
> Secrets are stored in Key Vault **lnerb1212-kv** (Portal → Key Vault → Secrets).

| Item | Where to find it | Value |
|---|---|---|
| Azure account / subscription | Portal, top right | |
| Azure DevOps org / project | dev.azure.com | |
| Service connection | Project settings → Service connections → `azure-sc` (workload identity, no secret) | |
| Service principal (App) ID | Service connection → "Manage App registration" | |
| PostgreSQL server | Secret `pg-host` | lnerb1212-pg.postgres.database.azure.com |
| PostgreSQL admin user | Secret `pg-admin-user` | pgadmin |
| PostgreSQL admin password | Secret `pg-admin-password` | |
| PostgreSQL app database | Secret `pg-database` | store |
| ACR login server | ACR → Overview | lnerb1212acr.azurecr.io |
| ACR admin user | Secret `acr-admin-user` | |
| ACR admin password | Secret `acr-admin-password` | |
| Terraform state storage | Storage account `lnerb1212tfstate`, container `tfstate` → Access keys | |
| Kubernetes DB secret | Namespace `apps`, secret `order-db` (copied from Key Vault) | same as PostgreSQL rows |
| Store Front | End of pipeline 04 log | http://&lt;IP&gt;/store/ |
| Store Admin (no login) | End of pipeline 04 log | http://&lt;IP&gt;/admin/ |
