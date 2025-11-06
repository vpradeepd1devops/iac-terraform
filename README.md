# Infrastructure as Code Challenge (Azure) — Terraform Solution (No-Deploy Edition)

This repository is designed for **review only** (no deployment required). It provides a **secure, modular, least-privilege** Azure baseline to host a small external web application with **one frontend** and **one backend** service, plus an **Azure SQL** database and **Blob Storage** for static assets. It supports **two environments** out of the box: `cde` and `prod`.

> **Key principles**: secure by default, least-privilege access, environment isolation, and clear separation of concerns using Terraform modules. Public data-plane access is disabled; private endpoints and Private DNS are used for SQL/Blob.

---

## TL;DR for reviewers / vendor

- **Compute**: Two **Linux App Services** (frontend, backend) on a single App Service Plan → managed PaaS, autoscale-friendly, patched OS, native managed identity.
- **Network**: One **VNet** with three subnets (`app`, `data`, `management`). App Services use **regional VNet integration** to reach internal resources.
- **Data**: **Azure SQL** and **Blob Storage** have **no public access**; reachable only via **Private Endpoints** in the `data` subnet + **Private DNS**.
- **Secrets**: **Key Vault** stores SQL admin password. Apps use **Key Vault references** via **system-assigned managed identity** with `secrets/get` only.
- **RBAC**: App identities receive only the roles they need (e.g., **Storage Blob Data Contributor** for backend writing static assets). Tight scoping to resource level.
- **Multi-env**: `envs/cde` and `envs/prod` call the same modules with different prefixes/parameters → consistency + isolation.
- **No WAF/CDN** included per requirement; simple **IP restrictions** optional at app layer until WAF/CDN is added later.

---

## Repository layout

```
.
├── envs/
│   ├── cde/        # environment-specific wiring and variables
│   └── prod/
├── modules/        # reusable building blocks
│   ├── network/    # VNet, subnets, NSGs, Private DNS, VNet links
│   ├── keyvault/   # KV, access policies for app identities, SQL password secret
│   ├── storage/    # Storage Account (Blob), private endpoint, DNS record, RBAC
│   ├── sql/        # SQL Server+DB, private endpoint, DNS record
│   └── appservice/ # App Service Plan + two Linux Web Apps + VNet integration + IP rules
└── README.md
```

All modules are **single‑purpose** and **composable**. Environments are thin wrappers that pass parameters into modules.

---

## Architecture (at a glance)

```
Internet  ──(HTTPS)──>  App Service (Frontend) ──\
                             |                    \
                             | (private via VNet)  >  App Service (Backend)
                             v                     
                       VNet (snet-app) ── regional VNet integration
                             |
                             v
                    VNet (snet-data) ── Private Endpoints:
                         ├─ Storage (Blob)  [privatelink.blob.core.windows.net]
                         └─ SQL Server      [privatelink.database.windows.net]

Private DNS Zones linked to VNet:
  - privatelink.blob.core.windows.net
  - privatelink.database.windows.net

Key Vault:
  - Holds SQL admin password (secret: sql-admin-password)
  - App identities: secrets/get (+ list) only
```

**Rationale**
- **App Service (PaaS)** keeps operational overhead low vs. VMs (patching, OS hardening, HA).
- **Private Endpoints** + **Private DNS** eliminate public data plane and ensure traffic stays on Microsoft backbone.
- **Managed Identity** + **Key Vault references** remove secrets from code and from Terraform state (beyond initial set, which is stored in KV).

---

## Detailed design decisions & trade-offs

### Compute (App Service)
- Chosen over AKS/VMs due to faster time-to-market, simpler ops, built-in features (TLS, scaling, identity).
- **TLS**: HTTPS-only, min TLS 1.2 enforced.
- **Runtime**: Example stacks set for Node (frontend) and Python (backend); change as needed.

### Networking
- One **single-purpose VNet** for this app, as required.
- **Subnets**: `app` (delegated to App Service), `data` (Private Endpoints), `management` (reserved for jump/admin/monitoring if added later).
- **NSG** on `data` subnet denies outbound Internet to minimize exfil risks; Private Link remains functional.

### Data layer
- **SQL**: `public_network_access_enabled = false`, accessed only over Private Endpoint. Sufficient SKU for small workloads; can be tuned by env.
- **Blob**: `public_network_access_enabled = false`, Private Endpoint created for `blob` subresource.
- **RBAC**: Scoped to the storage account; default role set to `Storage Blob Data Contributor` for backend write needs. Swap to Reader for read-only scenarios.

### Secrets & identity
- **Key Vault** stores the `sql-admin-password` secret.
- App Services have **system-assigned managed identities**.
- KV **access policies** grant only `get` (and `list`) secret permissions to these identities.
- App config uses **Key Vault references**, keeping secrets out of app settings and code.

### Multi-environment pattern
- `envs/*` set different `name_prefix`, `location`, SKUs, and address spaces.
- Same modules ensure security parity across environments.

---

## Where to edit IDs / org-specific values

> **No deployment is required**, but if you want the files to reflect your org before submitting, update only these:

- `envs/*/terraform.tfvars`:
  - `subscription_id` → your Subscription ID
  - `tenant_id` → your Entra tenant ID
  - `location` → preferred region per env
  - `name_prefix` → naming convention (e.g., `cde`, `prod`)
  - `sql_admin_login`, `sql_admin_password` → initial values (KV secret name: `sql-admin-password`)
  - `allowed_ip_cidrs` → optional IPs for temporary app restrictions

> You **do not** need to paste object IDs for managed identities; Terraform binds them automatically across modules (app → KV → storage roles).

If your organization uses **RBAC for Key Vault** instead of access policies, you can adapt `modules/keyvault/main.tf` (comment lines include guidance to switch to the RBAC model).

---

## Module-by-module walkthrough (talk track)

- **`modules/network`**
  - Creates VNet + three subnets
  - Binds **Private DNS** zones for Blob/SQL to the VNet
  - Applies NSG to `data` subnet to deny outbound internet
- **`modules/appservice`**
  - App Service Plan + two Linux Web Apps (frontend/backend) with **system-assigned MI**
  - HTTPS-only, TLS 1.2, `always_on`
  - **VNet Integration** against the `app` subnet
  - Optional **IP restrictions** for ingress
  - Exposes Key Vault **secret reference** parameter for SQL password
- **`modules/keyvault`**
  - Creates KV, sets secret `sql-admin-password`
  - Adds **access policies** for the two app identities → `secrets/get` (+ list)
- **`modules/sql`**
  - Creates SQL Server + DB
  - Disables public network access
  - Adds Private Endpoint on `data` subnet + DNS record in `privatelink.database.windows.net`
- **`modules/storage`**
  - Creates Storage Account (no public access), `static-assets` container
  - Adds Private Endpoint + DNS record in `privatelink.blob.core.windows.net`
  - Assigns **Storage Blob Data Contributor** to app identities (change to Reader for read-only)

---

## Security posture summary

- **Data plane locked down**: No public connections to SQL/Blob.
- **Segmentation**: App and data tiers live in different subnets; `data` subnet outbound blocked.
- **Identity-first**: System-assigned MIs + least-privilege RBAC and KV access.
- **Transport**: HTTPS-only, TLS 1.2 for web apps; private links for data.
- **Secrets**: Centralized in Key Vault; apps fetch via KV references.

---

## Non-goals (kept out intentionally)

- **WAF/CDN** (explicitly excluded). In a real deployment, front door/WAF would handle global edge, caching, and L7 protections.
- CI/CD pipelines and remote state — trivially addable, but omitted to keep the ZIP minimal per instructions.
- Observability suite (App Insights/Log Analytics) — can be added as a module later.

---

## If you were to deploy (optional, not required)

This section is informational only (you don’t need to run these).

```bash
az login
az account set --subscription "<SUBSCRIPTION_ID>"

cd envs/cde
terraform init
terraform plan -out tfplan
# terraform apply tfplan  # OPTIONAL
# terraform destroy       # OPTIONAL
```

---

## Known considerations / questions (seed for feedback loop)

1. **App → Private DNS resolution**: App Service uses VNet DNS when regional VNet integration is enabled. The Private DNS zone link ensures name resolution to private endpoints.
2. **RBAC propagation delay**: Storage role assignments can take ~1–5 minutes to be effective; initial app calls might 403 if you deploy for real.
3. **Key Vault references timing**: First app start may need a restart once identity/permissions fully propagate.
4. **SQL management**: With public network disabled, DBA access should be through Private Endpoint (SSMS from a peered VNet or jumpbox/Bastion).
5. **Cost profile**: Default SKUs are modest but not free-tier. Downsize per env if needed (`P1v3` plan may be `B1` or `S1` for CDE to save cost).

---

## How multi-environment isolation is achieved

- Distinct resource groups and name prefixes per env
- Independent VNet CIDRs per env (adjust in `terraform.tfvars` if needed)
- Ability to tune SKUs per env while keeping policy and topology consistent

---

## Talking points for the vendor interview

- Start with **principles** (secure by default, least privilege, private data plane).
- Walk module-by-module; emphasize how **modules** enforce **consistency across envs**.
- Explain **why App Service** over VMs/AKS for a small external app (speed, ops, identity, TLS).
- Show **where IDs would change** (`terraform.tfvars`) without touching code.
- Note how **WAF/CDN** would slot in later without changing the private data-plane setup.
- Close with **operational readiness**: rotate secrets in KV, scale plan per load, add App Insights/alerts as next step.

---

## Appendix: What to edit for org alignment

- `envs/*/terraform.tfvars`
  - `subscription_id` (GUID)
  - `tenant_id` (GUID)
  - (Optional) `location`, `name_prefix`, address space, SKUs
  - `sql_admin_login`, `sql_admin_password` (temporary, then rotate in KV)
  - `allowed_ip_cidrs` if you want ingress limited pre-WAF

**No other files need changes** for review purposes.
