# DevOps Bootcamp 2026 Project

**Trust Me, I'm a DevOps Engineer** — final project for the Infratify DevOps Bootcamp 2026.

The [Ship](https://github.com/Infratify/ship) web app runs on AWS. Terraform builds the infrastructure, Ansible configures the servers from a private controller, GitHub Actions builds the image into ECR, Prometheus + Grafana monitor the web server, and Cloudflare gives both public names.

## Live URLs

| What | URL |
|---|---|
| Web app | https://web.rygx.my |
| Monitoring (Grafana) | https://monitoring.rygx.my |
| GitHub repo | https://github.com/rusydiyusof/devops-bootcamp-project |
| This page (GitHub Pages) | https://rusydiyusof.github.io/devops-bootcamp-project/ |

Grafana login is submitted separately on Infratify (not stored in this repo).

![Ship app at web.rygx.my](images/app/web-app.png)

## Architecture

```
                         Internet
                            │
              ┌─────────────┴──────────────┐
              │        Cloudflare          │
              │  web.rygx.my   (A, proxied)│
              │  monitoring.rygx.my (Tunnel)│
              └──────┬───────────────▲─────┘
                     │ :80           │ outbound only
AWS ap-southeast-1   │               │
┌─ devops-vpc 10.0.0.0/24 ───────────┼──────────────────────────────┐
│                    ▼               │                              │
│ ┌─ devops-public-subnet 10.0.0.0/25 ┐                             │
│ │  Web server 10.0.0.5 (EIP)        │◄── devops-igw               │
│ │  - app container :80              │                             │
│ │  - node_exporter :9100            │                             │
│ └───────────────▲───────────────────┘                             │
│                 │ scrape :9100 (only from .136)                   │
│ ┌─ devops-private-subnet 10.0.0.128/25 ───────────────┐           │
│ │  Controller 10.0.0.135   Monitoring 10.0.0.136      │──► devops-ngw
│ │  - Ansible, playbooks    - Prometheus :9090         │  (outbound)│
│ │  - SSH to .5 and .136    - Grafana :3000            │           │
│ │                          - cloudflared ─────────────┼── tunnel ─┘
│ └─────────────────────────────────────────────────────┘           │
└───────────────────────────────────────────────────────────────────┘
  All 3 servers: SSM instance profile (Session Manager is the only way in)

GitHub Actions ──(OIDC role)──► ECR devops-bootcamp/final-project-rusydiyusof ──► web server pulls
```

![VPC resource map](images/terraform/vpc-resource-map.png)

### Network

| Resource | Name | Value |
|---|---|---|
| VPC | `devops-vpc` | 10.0.0.0/24 |
| Public subnet | `devops-public-subnet` | 10.0.0.0/25 → `devops-public-route` → `devops-igw` |
| Private subnet | `devops-private-subnet` | 10.0.0.128/25 → `devops-private-route` → `devops-ngw` |

### Servers

| Server | Private IP | Subnet | Runs |
|---|---|---|---|
| Web server | 10.0.0.5 (+ Elastic IP) | public | app container on :80, node_exporter on :9100 |
| Ansible controller | 10.0.0.135 | private | Ansible, playbooks, inventory |
| Monitoring server | 10.0.0.136 | private | Prometheus, Grafana, cloudflared (compose) |

### Security groups

| Group | Inbound |
|---|---|
| `devops-public-sg` | 80 from anywhere · 9100 from 10.0.0.136/32 only · 22 from the VPC |
| `devops-private-sg` | 22 from the VPC |

Grafana (3000) and Prometheus (9090) have **no inbound rule**. They are reached only through the Cloudflare Tunnel, which connects **out** from the monitoring server.

## Repo layout

```
.
├── app/                      # Ship app source + my multi-stage Dockerfile
├── terraform/
│   ├── bootstrap/            # long-lived: S3 state bucket, ECR, web EIP, GitHub OIDC role
│   ├── network.tf            # VPC, subnets, IGW, NAT, route tables
│   ├── security.tf           # security groups
│   ├── iam.tf                # one SSM role per server (least privilege)
│   ├── ec2.tf                # 3 servers with fixed private IPs
│   ├── inventory.tf          # writes ansible/inventory.ini
│   └── outputs.tf            # IPs + SSM commands
├── ansible/
│   ├── inventory.ini         # [web] 10.0.0.5, [monitoring] 10.0.0.136
│   ├── requirements.yaml     # geerlingguy.docker, community.docker, prometheus.prometheus
│   ├── playbook-docker.yaml  # Docker on web + monitoring
│   ├── playbook-app.yaml     # pull image from ECR, run on :80
│   ├── playbook-exporter.yaml# node_exporter on web
│   ├── playbook-stack.yaml   # Prometheus + Grafana + cloudflared on monitoring
│   ├── compose.yaml
│   ├── prometheus/           # prometheus.yaml (bind mount)
│   └── grafana/              # provisioned datasource + dashboard JSON
├── .github/workflows/
│   ├── app_ecr.yaml          # build image → push to ECR
│   └── readme_pages.yaml     # publish this README to GitHub Pages
├── docs/index.html           # renders README.md on Pages
└── images/                   # screenshots
```

## Step-by-step guide

### Prerequisites
- AWS CLI logged in (region `ap-southeast-1`), Terraform ≥ 1.15, Session Manager plugin
- A Cloudflare account with the domain `rygx.my`
- An SSH key pair on the laptop (`~/.ssh/id_ed25519`, public key copied to `terraform/ssh_key.pub`)

### 1. Bootstrap (run once, kept long-lived)
Creates the S3 state bucket, the ECR repo, the web server Elastic IP and the GitHub OIDC role.
```bash
cd terraform/bootstrap
terraform init
terraform apply
```

### 2. Main infrastructure
State is stored in `s3://devops-bootcamp-terraform-rusydiyusof` (`use_lockfile = true`).
```bash
cd terraform
terraform init
terraform plan
terraform apply
terraform output        # IPs + SSM commands
```
Creates the VPC, subnets, IGW, NAT, route tables, security groups, IAM roles and the 3 servers. A second `terraform plan` shows **No changes**.

### 3. Secrets in Parameter Store (from the laptop, never in git)
```bash
# private key Ansible uses to reach the servers
aws ssm put-parameter --name /devops-bootcamp/controller-ssh-key \
  --type SecureString --value file://~/.ssh/id_ed25519

# Cloudflare Tunnel token (read -s keeps it out of shell history)
read -s "TOKEN?Paste token: "
aws ssm put-parameter --name /devops-bootcamp/tunnel-token \
  --type SecureString --value "$TOKEN"
unset TOKEN
```
The controller's IAM role can read only these two parameters.

### 4. Build and push the image (GitHub Actions)
On every push to `main` that changes `app/**`, `app_ecr.yaml`:
1. logs in to AWS with **OIDC** (no AWS keys in GitHub),
2. builds the multi-stage Dockerfile (`node:20-alpine` build → `nginx:alpine` serve, ~29 MB),
3. pushes two tags to ECR: the commit SHA and `latest`.

It can also be started by hand (`workflow_dispatch`).

### 5. Prepare the controller (over SSM)
```bash
aws ssm start-session --target <controller-instance-id>   # from terraform output
```
On the controller (as `ssm-user`):
```bash
sudo apt update && sudo apt install -y ansible git
aws ssm get-parameter --name /devops-bootcamp/controller-ssh-key \
  --with-decryption --query Parameter.Value --output text | cat > ~/.ssh/controller_key
chmod 600 ~/.ssh/controller_key

git clone https://github.com/rusydiyusof/devops-bootcamp-project.git
cd devops-bootcamp-project/ansible
ansible-galaxy install -r requirements.yaml
ansible all -m ping        # pong from 10.0.0.5 and 10.0.0.136
```
All Ansible runs **from the controller**, not the laptop.

### 6. Run the playbooks (from the controller)
```bash
ansible-playbook playbook-docker.yaml     # Docker via geerlingguy.docker
ansible-playbook playbook-app.yaml        # ECR login helper, pull :latest, run on :80
ansible-playbook playbook-exporter.yaml   # node_exporter on 10.0.0.5:9100
ansible-playbook playbook-stack.yaml      # Prometheus + Grafana + cloudflared
```
Every playbook is **idempotent**: the second run shows `changed=0`.

How the web server gets the image without stored passwords: the web server's IAM role has ECR read access, and `amazon-ecr-credential-helper` uses that role for `docker pull`.

### 7. Cloudflare
1. **DNS:** A record `web` → `47.130.236.215`, Proxied. SSL/TLS mode **Flexible**.
2. **Tunnel:** Zero Trust → Networks → Tunnels → create a Cloudflared tunnel. Copy only the token (step 3).
3. **Public hostname:** `monitoring.rygx.my` → service `http://grafana:3000`.

`playbook-stack.yaml` reads the token on the controller and writes it to `/opt/monitoring/.env` (mode 0600, `no_log`). The `cloudflared` container uses it to open the tunnel. The tunnel shows **Healthy** in Cloudflare.

### 8. Check it works
| Check | Expected |
|---|---|
| https://web.rygx.my | Ship app loads |
| https://monitoring.rygx.my | Grafana login |
| Grafana → Node Exporter Full | CPU, memory, disk for 10.0.0.5 |
| Prometheus targets | `node_exporter` (10.0.0.5:9100) **UP** |

## Monitoring

- **node_exporter** on the web server exposes host metrics on :9100 (only 10.0.0.136 may connect).
- **Prometheus** (container, config bind-mounted from `ansible/prometheus/prometheus.yaml`) scrapes it every 15 s.
- **Grafana** (container, named volume `grafana-data`) is **provisioned from files in the repo**: the Prometheus datasource and the Node Exporter Full dashboard (grafana.com 1860, exported JSON). No clicks needed after a fresh deploy.

![Grafana dashboard](images/monitoring/grafana-dashboard.png)

## CI/CD (GitHub Actions)

| Workflow | Trigger | What it does |
|---|---|---|
| `app_ecr.yaml` | push to `main` on `app/**` · manual | OIDC → build image → push `:<sha>` + `:latest` to ECR |
| `readme_pages.yaml` | push to `main` on `README.md`, `docs/**`, `images/**` · manual | publish this README to GitHub Pages |

**The loop in action:** my ship (`RYGX Voyager`, orange, interceptor, phoenix emblem) is set in `app/ship.config.json`. Changing that file and merging to `main` → `app_ecr.yaml` builds and pushes a new image → `ansible-playbook playbook-app.yaml` on the controller pulls `:latest` and recreates the container → the new ship is live at https://web.rygx.my.

## Security notes

- Private servers have no public IP. Access is through **SSM Session Manager** only.
- Monitoring is **not public**: no inbound 3000/9090; Cloudflare Tunnel connects outbound.
- **No secrets in git:** SSH key and tunnel token live in SSM Parameter Store (SecureString). GitHub Actions uses OIDC, not access keys.
- **Least privilege:** one IAM role per server (web = SSM + ECR read; controller = SSM + read 2 parameters; monitoring = SSM). The GitHub role can push to one ECR repo only.

## Clean up

```bash
cd terraform && terraform destroy
aws ssm delete-parameter --name /devops-bootcamp/controller-ssh-key
aws ssm delete-parameter --name /devops-bootcamp/tunnel-token
```
Then delete the tunnel in Cloudflare Zero Trust. `terraform/bootstrap/` (state bucket, ECR, EIP, OIDC) is kept unless the project is fully retired.

## Credits

App: [Infratify/ship](https://github.com/Infratify/ship) (see `app/CREDITS.md`).
