# group107
# GROUP107 — DevOps Engineer (OCI)

Демонстраційний проєкт розгортання вебзастосунку в Oracle Cloud Infrastructure (OCI) з використанням Terraform, Kubernetes, Helm та Jenkins. Інфраструктура розділена на DEV і PROD; локальний кластер kind дозволяє перевірити доставку застосунку без витрат на OKE.

Застосунок — непривілейований NGINX, який відображає поточне середовище (DEV — зеленим, PROD — червоним) та локальний час Києва (`Europe/Kyiv`). База даних є окремим інфраструктурним компонентом; демонстраційний застосунок не виконує SQL-запитів.

## 1. Архітектура

```mermaid
flowchart TD
    Git[GitHub] --> J[Jenkins Controller]
    J --> A[Jenkins Agent]
    A --> V[Terraform / Helm / Security checks]
    A --> R[OCIR: AMD64 + ARM64]
    A --> K[kind: локальна перевірка]
    A -. Helm через приватний API .-> API
    U[Користувач] --> LB
    subgraph OCI[OCI — окремий VCN для кожного середовища]
        subgraph Public[Public subnet]
            LB[Public Load Balancer]
        end
        subgraph Private[Private subnets]
            API[OKE API endpoint]
            W[OKE private workers]
            T[Traefik Ingress]
            S[ClusterIP Service]
            P[NGINX Pods]
            DB[Autonomous Database private endpoint]
            API <--> W
            W --- T
            T --> S --> P
            W -. Дозволений мережевий доступ .-> DB
        end
        IGW[Internet Gateway]
        NAT[NAT Gateway]
        SGW[Service Gateway]
        LB --> T
        LB --- IGW
        W --> NAT
        W --> SGW
    end
    R --> W
    SGW --> OS[OCI Object Storage]
    TF[Terraform] --> STATE[Object Storage: remote state]
    P -. Workload Identity, PROD .-> OS
    ESO[External Secrets Operator, PROD] -. Workload Identity .-> Vault[OCI Vault]
    ESO --> Secret[Kubernetes Secret]
    Secret --> P
```

Схема логічна: доступ Jenkins до приватного API потребує окремого мережевого маршруту. Компоненти Vault, ESO та Object Storage для застосунку передбачені лише для PROD. Зв'язки з ними не підтверджені реальним розгортанням в OCI.

## 2. Технології

| Компонент | Технологія / версія |
|---|---|
| IaC | Terraform 1.17.2, OCI Provider 7.x (lock-файли в Git) |
| Cloud | OCI, регіон eu-frankfurt-1 |
| Kubernetes | OKE 1.36.4; kind 0.30.0 / Kubernetes 1.34.0 |
| Пакування | Helm 4.3.2, Docker / Buildx |
| Ingress | Traefik, chart 43.0.0 |
| TLS | cert-manager v1.21.3 |
| CI/CD | Jenkins LTS, JDK 21, окремий inbound agent |
| Секрети | Jenkins Credentials, OCI Vault, ESO 2.15.0 |
| Перевірки | TFLint 0.66.0, Checkov 3.4.12, Trivy 0.76.2, pre-commit, Gitleaks |
| OCI CLI | 3.97.1 в Jenkins Agent |

## 3. Структура репозиторію

```text
.
├── app/                         # NGINX, HTML, Dockerfile
├── terraform/
│   ├── bootstrap/
│   │   ├── state/               # Bucket для remote state
│   │   └── iam/                 # Compartments, групи, policies
│   ├── environments/
│   │   ├── dev/
│   │   └── prod/
│   └── modules/
│       ├── iam/
│       ├── network/
│       ├── oke/
│       ├── database/
│       ├── registry/
│       ├── vault/
│       └── object-storage/
├── helm/group107-app/           # Helm chart та overlays
├── cloud/                       # Traefik, RBAC, ESO, Workload Identity
├── local/                       # kind, Traefik, Jenkins Compose
├── scripts/                     # Bootstrap OKE та конфігурація секретів
├── Jenkinsfile
├── .pre-commit-config.yaml
└── .tflint.hcl
```

## 4. Інфраструктура OCI

Ієрархія compartments: `GROUP107` → `DEV`, `PROD`. Кожне середовище має незалежний Terraform state, VCN, OKE, ADB та приватний OCIR repository.

| Параметр | DEV | PROD |
|---|---|---|
| VCN | 10.10.0.0/16 | 10.20.0.0/16 |
| Public LB subnet | 10.10.1.0/24 | 10.20.1.0/24 |
| Private API subnet | 10.10.2.0/24 | 10.20.2.0/24 |
| Private workers subnet | 10.10.10.0/24 | 10.20.10.0/24 |
| Private database subnet | 10.10.20.0/24 | 10.20.20.0/24 |
| OKE | Basic | Enhanced |
| Worker nodes | 1 | 3 |
| Shape | VM.Standard.A1.Flex | VM.Standard.A1.Flex |
| На одну ноду | 1 OCPU, 6 GB RAM, 50 GB boot volume | Так само |
| ADB | 2 ECPU, 20 GB | 2 ECPU, 20 GB |
| Репліки застосунку | 1 | 3 |
| OCIR repository | group107/dev/app | group107/prod/app |
| Vault / app bucket | — | Передбачено |

### Мережа

Public subnet використовує Internet Gateway; приватні API та worker subnets — NAT Gateway для вихідного інтернет-трафіку та Service Gateway для Oracle Services Network. Database subnet має маршрут до Oracle Services Network без прямого маршруту в інтернет. API endpoint та worker nodes не мають публічних IP. Використовується Flannel Overlay (pods CIDR `10.244.0.0/16`, services CIDR `10.96.0.0/16` у кожному незалежному кластері).

Окремі NSG для LB, API, workers та database. Security list порожній; правила задаються NSG. Публічний LB приймає TCP 80/443, доступ до API TCP 6443 обмежується `api_allowed_cidrs`, доступ workers до ADB — TCP 1521–1522. Перед реальним запуском необхідно перевірити повний набір правил за актуальними вимогами OKE, включно з ICMP, DNS, health checks та взаємодією control plane і workers.

### База даних

Autonomous Database Serverless, OLTP, private endpoint, mTLS, Oracle license included. Автоматичне збільшення compute/storage та Data Guard вимкнені для демонстрації. Це не Always Free конфігурація; реальне створення може спричинити витрати.

### Remote state

Приватний versioned bucket `group107-terraform-state`, native OCI backend Terraform, окремі ключі `iam/terraform.tfstate`, `dev/terraform.tfstate`, `prod/terraform.tfstate`. Bootstrap самого bucket використовує локальний state та `prevent_destroy`. State і plan можуть містити секрети навіть за наявності `sensitive = true`; їх не можна публікувати.

## 5. Terraform: підготовка та запуск

Команди виконуються з кореня репозиторію в Bash. Потрібні Terraform, OCI CLI, jq, OpenSSL та OCI API key profile `TERRAFORM` у `~/.oci/config`. Приватний ключ зберігається поза Git. Для іншої tenancy необхідно замінити namespace, OCID, регіон і назви/адреси OCIR у конфігураціях та Jenkinsfile.

```bash
git clone https://github.com/santersa/group107.git
cd group107
oci os ns get --profile TERRAFORM
terraform fmt -check -recursive terraform/
```

### Перевірка без створення ресурсів

```bash
for dir in terraform/bootstrap/{state,iam} terraform/environments/{dev,prod}; do
  terraform -chdir="$dir" init -backend=false -input=false
  terraform -chdir="$dir" validate
done
```

### Bootstrap state та IAM

Наступні `apply` створюють реальні ресурси. Спочатку перевірте tenancy, права, квоти та вартість. Не запускайте повторний bootstrap поверх наявного state без перевірки.

```bash
cp terraform/bootstrap/state/terraform.tfvars.example terraform/bootstrap/state/terraform.tfvars
# Заповніть локальний terraform.tfvars за прикладом.
terraform -chdir=terraform/bootstrap/state init
terraform -chdir=terraform/bootstrap/state plan
terraform -chdir=terraform/bootstrap/state apply
```

```bash
cp terraform/bootstrap/iam/backend.hcl.example terraform/bootstrap/iam/backend.hcl
cp terraform/bootstrap/iam/terraform.tfvars.example terraform/bootstrap/iam/terraform.tfvars
# Заповніть namespace, tenancy OCID та інші поля за прикладами.
terraform -chdir=terraform/bootstrap/iam init -backend-config=backend.hcl
terraform -chdir=terraform/bootstrap/iam plan
terraform -chdir=terraform/bootstrap/iam apply
terraform -chdir=terraform/bootstrap/iam output -json environment_compartment_ids
```

Bootstrap IAM потребує адміністративних повноважень. Створені групи не надають права автоматично користувачу: членство потрібно налаштувати окремо.

### DEV / PROD

```bash
for env in dev prod; do
  dir="terraform/environments/$env"
  cp "$dir/backend.hcl.example" "$dir/backend.hcl"
  cp "$dir/terraform.tfvars.example" "$dir/terraform.tfvars"
done
```

У локальних `backend.hcl` вкажіть namespace bucket; у `terraform.tfvars` — OCID відповідного compartment та дозволені CIDR для API. Не відкривайте API для `0.0.0.0/0`. Для кожного середовища використовуйте окремий пароль ADB.

```bash
ENV=dev  # повторити окремо для prod
terraform -chdir="terraform/environments/$ENV" init -backend-config=backend.hcl
read -rsp 'ADB admin password: ' TF_VAR_db_admin_password; echo
export TF_VAR_db_admin_password
terraform -chdir="terraform/environments/$ENV" plan
unset TF_VAR_db_admin_password
```

Для демонстрації достатньо plan. Повний `apply` не виконувався; для реального розгортання повторно надайте пароль через захищене джерело, перевірте plan і лише тоді виконайте `terraform apply` у відповідному root module. Збережені plan-файли не додавайте в Git.

## 6. Локальний запуск Kubernetes

Потрібні Docker, kind, kubectl, Helm та вільні порти 8080/8443. Не використовуйте kubeconfig робочого кластера.

```bash
docker build -t group107-app:local app/
kind create cluster --name group107 --config local/kind/cluster.yaml \
  --kubeconfig local/kind/kubeconfig --wait 5m
export KUBECONFIG="$PWD/local/kind/kubeconfig"
kubectl --context kind-group107 get nodes
kind load docker-image group107-app:local --name group107
helm repo add traefik https://traefik.github.io/charts
helm repo add jetstack https://charts.jetstack.io
helm repo update
helm upgrade --install traefik traefik/traefik --version 43.0.0 \
  --kube-context kind-group107 -n traefik --create-namespace \
  -f local/traefik/values.yaml --wait --timeout 5m
helm upgrade --install cert-manager jetstack/cert-manager --version v1.21.3 \
  --kube-context kind-group107 -n cert-manager --create-namespace \
  --set crds.enabled=true --wait --timeout 5m
for env in dev prod; do
  kubectl --context kind-group107 create namespace "$env"
  kubectl --context kind-group107 label namespace "$env" \
    pod-security.kubernetes.io/enforce=restricted \
    pod-security.kubernetes.io/audit=restricted \
    pod-security.kubernetes.io/warn=restricted --overwrite
  helm upgrade --install "$env" helm/group107-app \
    --kube-context kind-group107 -n "$env" \
    -f "helm/group107-app/values-$env.yaml" \
    -f helm/group107-app/values-local.yaml --wait --timeout 5m
done
kubectl --context kind-group107 get pods,ingress,certificate -A
```

Додайте до `/etc/hosts` рядок `127.0.0.1 dev.group107.test prod.group107.test`.

- DEV: https://dev.group107.test:8443
- PROD: https://prod.group107.test:8443

```bash
curl -k --resolve dev.group107.test:8443:127.0.0.1 https://dev.group107.test:8443/
curl -k --resolve prod.group107.test:8443:127.0.0.1 https://prod.group107.test:8443/
```

Self-signed TLS є очікуваним для локальної демонстрації; `-k` використовується лише для неї. Traefik працює через NodePort 30080/30443 з мапінгом на localhost. Helm chart містить requests/limits, liveness/readiness probes, RollingUpdate, ClusterIP, Ingress, Certificate та Issuer. Контейнери запускаються без root, з відключеним privilege escalation та Linux capabilities, seccomp RuntimeDefault.

## 7. Jenkins CI/CD

```mermaid
flowchart LR
    C[Checkout] --> F[Terraform fmt / validate]
    F --> L[TFLint / Checkov]
    L --> H[Helm lint / template]
    H --> B[Docker build]
    B --> T[Trivy report]
    T --> D{DEPLOY_TARGET}
    D -->|LOCAL| K[kind load image]
    K --> DEV[Helm DEV]
    D -->|OCIR / OKE| R[OCI auth / Multiarch push]
    R --> O{OKE?}
    O -->|Так| DEV
    O -->|Ні| END[Завершення]
    DEV --> P{DEPLOY_PROD?}
    P -->|Так| A[Manual approval]
    A --> PROD[Helm PROD]
    P -->|Ні| END
```

### Налаштування локального Jenkins

```bash
cd local/jenkins
# Створіть controller без agent, щоб отримати його inbound secret.
docker compose up -d jenkins
```

Якщо Compose вимагає `JENKINS_AGENT_SECRET` навіть для запуску controller, задайте тимчасове непорожнє значення в локальному `.env`, а після створення node замініть його справжнім secret. Відкрийте http://127.0.0.1:8090, завершіть initial setup (Pipeline, Git, Credentials Binding, SSH Credentials, Timestamper), встановіть controller executors = 0. Створіть permanent inbound node `group107-agent`, labels `group107 docker terraform helm`, один executor, remote root `/home/jenkins/agent`, WebSocket.

У `local/jenkins/.env` задайте `JENKINS_AGENT_SECRET` та `DOCKER_GID` (значення `stat -c '%g' /var/run/docker.sock`). Встановіть права 600. Для ARM64 build на AMD64 демонстраційний host використовує QEMU/binfmt; наступна команда привілейована та змінює host:

```bash
docker run --privileged --rm tonistiigi/binfmt --install arm64
docker compose up -d --build agent
docker logs --tail 30 group107-jenkins-agent
cd ../..
kind get kubeconfig --name group107 --internal > local/kind/kubeconfig-internal
chmod 600 local/kind/kubeconfig-internal
```

Agent підключається до Docker network `kind` та використовує внутрішній kubeconfig. Docker socket надає фактично root-equivalent доступ до host; це компроміс локального стенда, а не рекомендована production-ізоляція.

### Credentials

| ID | Тип | Призначення |
|---|---|---|
| github-ssh | SSH private key | Read-only deploy key для GitHub |
| kind-kubeconfig | Secret file | Внутрішній kubeconfig kind |
| ocir-credentials | Username/password | OCI username та Auth Token |
| oci-config | Secret file | OCI CLI profile JENKINS |
| oci-api-key | Secret file | Приватний API key сервісного користувача |
| oke-dev-kubeconfig | Secret file | Kubeconfig приватного DEV OKE |
| oke-prod-kubeconfig | Secret file | Kubeconfig приватного PROD OKE |

Створіть Pipeline job `GROUP107-CICD`, Pipeline script from SCM, Git URL `git@github.com:santersa/group107.git`, branch `*/main`, Script Path `Jenkinsfile`, credential `github-ssh`. Налаштуйте перевірку SSH host keys за офіційними ключами GitHub. Перший запуск може бути потрібний для появи параметрів.

| Параметр | Поведінка |
|---|---|
| DEPLOY_TARGET=LOCAL | Збірка, перевірки, kind load, Helm DEV |
| DEPLOY_TARGET=OCIR | OCI authentication та push AMD64/ARM64 до OCIR |
| DEPLOY_TARGET=OKE | Push до OCIR та Helm deploy до OKE |
| DEPLOY_PROD=true | Додатковий PROD deploy після ручного підтвердження (LOCAL/OKE) |

Тег образу — короткий SHA Git (12 символів). Для OCIR використовуються окремі приватні repositories. Паролі та API keys передаються через Jenkins Credentials; тимчасові файли автентифікації видаляються після використання. Trivy наразі інформаційний (`--exit-code 0`), TFLint та Checkov блокують Pipeline при помилках.

## 8. Реальне розгортання OKE (після Terraform apply)

Цей сценарій підготовлений, але не перевірений end-to-end в OCI. Потрібні мережевий доступ до приватного API (VPN або agent у VCN), дозволений CIDR, адміністративний kubeconfig для bootstrap, Helm, jq, envsubst та `kubectl-oke` версії 1.36.4 у PATH. На host його можна встановити окремо від локального kubectl:

```bash
curl -fsSL https://dl.k8s.io/release/v1.36.4/bin/linux/amd64/kubectl -o /tmp/kubectl-oke
sudo install -m 0755 /tmp/kubectl-oke /usr/local/bin/kubectl-oke
```

Перед використанням у production перевірте контрольну суму binary. Для кожного середовища окремо:

```bash
ENV=dev
CLUSTER_ID=$(terraform -chdir="terraform/environments/$ENV" output -raw oke_cluster_id)
mkdir -p "$HOME/.kube"
export KUBECONFIG="$HOME/.kube/group107-oke-$ENV"
oci ce cluster create-kubeconfig --cluster-id "$CLUSTER_ID" \
  --file "$KUBECONFIG" --region eu-frankfurt-1 \
  --token-version 2.0.0 --kube-endpoint PRIVATE_ENDPOINT --profile TERRAFORM
export OCI_CLI_PROFILE=TERRAFORM
kubectl-oke config current-context
kubectl-oke cluster-info
# Вкажіть OCID сервісного користувача group107-jenkins.
JENKINS_USER_OCID='<user-ocid>'
bash scripts/bootstrap-oke.sh "$ENV" "$JENKINS_USER_OCID"
```

Bootstrap встановлює cert-manager, Traefik з OCI public Load Balancer та NSG, namespace і namespace-scoped RBAC. Для демонстрації LB має flexible bandwidth 10/10 Mbps. Перевірте контекст перед кожним запуском скрипта: скрипти використовують поточний kubeconfig. Створіть kubeconfig для Jenkins з OCI CLI exec authentication, перевірте його з профілем JENKINS та додайте до Credentials. Для доступу з інтернету налаштуйте DNS на адресу LB та змініть тестові `.test` hosts і TLS issuer на реальні домени й довірений CA. Self-signed issuer у поточних values — демонстраційний.

## 9. IAM, RBAC та секрети

IAM розділяє Terraform та Jenkins. Групи `GROUP107-Terraform`, `GROUP107-Jenkins-DEV`, `GROUP107-Jenkins-PROD` обмежені проєктом/середовищами; state policy обмежена конкретним bucket. Сервісний користувач Jenkins не потребує адміністративної групи. У демонстрації один користувач входить до обох Jenkins-груп; для production рекомендовані окремі ідентичності. Bootstrap виконується адміністративним профілем, повний набір прав Terraform-групи не перевірений практично. Дозвіл `manage policies` є широким і потребує перегляду; краще залишити створення IAM policies окремому bootstrap identity.

Kubernetes Role/RoleBinding обмежують Jenkins namespace відповідного середовища; cluster-wide права не надаються. Локально перевірено `kubectl auth can-i` з impersonation: дозволені необхідні namespaced ресурси, заборонені nodes, namespaces, cluster roles та секрети `kube-system`. Це не підтверджує реальну OCI authentication. Helm потребує доступу до secrets у своєму namespace. PSA `restricted` застосовується до DEV/PROD, не до всього кластера.

OCIR Auth Token використовується для push та створення `ocir-secret` типу `kubernetes.io/dockerconfigjson` через `scripts/create-ocir-secret.sh`. Локальний overlay вимикає imagePullSecrets. Реальні ключі, паролі, kubeconfig, tfvars, backend config та state виключені з Git.

### OCI Vault + External Secrets Operator (PROD)

Terraform описує Vault типу DEFAULT та AES-256 software-protected key. ESO використовує OKE Workload Identity через ServiceAccount `external-secrets` у namespace `external-secrets`. ClusterSecretStore обмежено namespace `prod`. ExternalSecret `group107-app-secret` читає однойменний секрет Vault і створює Kubernetes Secret з ключем `APP_SECRET`. Helm overlay `values-oke-prod.yaml` підключає його через `envFrom`. Застосунок демонструє ін'єкцію, але не використовує значення секрету у своїй бізнес-логіці.

Після bootstrap PROD та створення секрету `group107-app-secret` у Vault через захищений адміністративний процес (не через Git або Terraform plaintext):

```bash
# KUBECONFIG має вказувати на PROD OKE.
bash scripts/install-oke-external-secrets.sh
bash scripts/configure-oke-external-secrets.sh
kubectl-oke get clustersecretstore
kubectl-oke -n prod get externalsecret
```

Локально встановлено ESO та перевірено схеми manifests через server-side dry-run. Реальна синхронізація не виконувалась. Перед запуском необхідно перевірити IAM permissions для secret-bundles та підтримку умови `target.vault.id`.

### Object Storage Workload Identity (PROD)

Enhanced OKE потрібен для Workload Identity. ServiceAccount `group107-app` у namespace `prod` отримує право читання objects лише в `group107-prod-app-data` через IAM policy з умовами cluster ID, namespace, service account та bucket name. Статичні OCI keys у pod не передаються.

Після PROD deploy, створення bucket та застосування IAM policy:

```bash
kubectl-oke apply -f cloud/workload-identity/object-storage-test.yaml
kubectl-oke -n prod wait --for=condition=complete job/object-storage-test --timeout=120s
kubectl-oke -n prod logs job/object-storage-test
```

Job використовує OCI CLI з `--auth oke_workload_identity`, pinned image digest, непривілейований UID/GID 1000. Перевірено server-side dry-run у kind та запуск CLI від непривілейованого користувача; реальний доступ до bucket не перевірено.

## 10. Перевірки якості та безпеки

```bash
# Після встановлення pre-commit, TFLint, Checkov, Terraform та Helm:
tflint --init
pre-commit install
pre-commit run --all-files
terraform fmt -check -recursive terraform/
tflint --recursive --chdir=terraform --config="$PWD/.tflint.hcl"
checkov --directory terraform/ --framework terraform --compact
helm lint helm/group107-app -f helm/group107-app/values-dev.yaml
helm lint helm/group107-app -f helm/group107-app/values-prod.yaml
```

Для Gitleaks 8.16.0: `gitleaks detect --source . --log-opts="--all" --redact`. У новіших версіях синтаксис може відрізнятися. Перевірка не гарантує відсутність усіх можливих секретів.

| Перевірка | Фактичний результат |
|---|---|
| Terraform validate / plan | Успішно для DEV/PROD на етапах розробки; фінальний повний apply не виконувався |
| TFLint | Без попереджень |
| Checkov | 37 passed, 0 failed, 64 skipped; exit 0 |
| Pre-commit | Усі 4 hooks Passed |
| Jenkins LOCAL DEV + PROD | Finished: SUCCESS, включно з TFLint/Checkov |
| kind | DEV 1 pod, PROD 3 pods; Ready, HTTP/HTTPS перевірено |
| TLS | Certificate/Issuer Ready локально |
| OCIR | Приватні repositories створені, multiarch push перевірено |
| Gitleaks | 28 комітів та snapshot HEAD до додавання README: 0 findings |
| ESO / Workload Identity | Локальна перевірка manifests; cloud authentication не перевірена |

### Винятки Checkov

64 skipped — це не 64 успішні перевірки. Винятки задокументовані inline у Terraform та повторюються при аналізі модулів DEV/PROD:

| ID | Причина / залишковий ризик |
|---|---|
| CKV_OCI_21 | Stateful NSG rules для connection tracking; необхідний перегляд мережевих потоків |
| CKV2_OCI_2 | Правила NSG для внутрішніх потоків, ICMP та OCI services; частина винятків охоплює широкі діапазони, які слід звузити |
| CKV_OCI_19 / CKV_OCI_16 | Порожній security list, доступ регулюється NSG |
| CKV_OCI_9 | Oracle-managed encryption для buckets замість customer-managed keys |
| CKV2_OCI_6 | PSP видалено з Kubernetes 1.25; замість нього використано namespace PSA restricted |

Додатково налаштовано object events для buckets та encryption in transit для boot volumes OKE. Зміни Terraform, внесені після bootstrap, не обов'язково застосовані до вже створених ресурсів.

## 11. Вартість та очищення

Основний принцип — не створювати платні ресурси для перевірки завдання. A1.Flex обрано з урахуванням доступних shapes, але безкоштовність не гарантується: квоти, доступність ARM capacity, Enhanced OKE, ADB, LB, storage та NAT слід перевіряти окремо. DEV має одну ноду, PROD — три; autoscaling вимкнено. LB bandwidth мінімальний для демонстрації.

Фактично створені OCI ресурси: bootstrap state bucket, IAM compartments/groups/policies та два OCIR repositories. Повні VCN, OKE, ADB, Vault і application bucket не створювалися. Останні зміни IAM (buckets/policies) не були застосовані. Перед видаленням перевірте `terraform state list` у кожному root module та OCI Console.

Локальне очищення (видаляє лише демонстраційний кластер та контейнери):

```bash
cd local/jenkins
docker compose down
cd ../..
kind delete cluster --name group107
```

`docker compose down` без `-v` зберігає Jenkins volumes. Для OCI спочатку видаліть Kubernetes LoadBalancer services та інші створені контролерами ресурси, якщо вони існують; потім перевірте destroy plan для DEV/PROD. Не видаляйте remote state bucket до завершення очищення всіх залежних ресурсів. Bucket захищений `prevent_destroy`; compartments також мають обмеження видалення. Для повного очищення потрібна окрема усвідомлена процедура, включно з видаленням версій об'єктів та образів OCIR. Не запускайте destroy для сторонніх ресурсів.

## 12. Ключові рішення та обмеження

- Модулі Terraform та незалежні state спрощують повторне використання й ізоляцію середовищ.
- Private OKE API, workers і ADB зменшують публічну поверхню атаки; доступ Jenkins до API потребує окремої мережевої інфраструктури.
- Flannel Overlay зменшує складність мережі демонстраційного кластера.
- ARM64 A1.Flex та multiarch images дозволяють використовувати один застосунок локально на AMD64 та в OCI на ARM64.
- Helm overlays відокремлюють конфігурацію середовищ від шаблонів; ручне підтвердження PROD зменшує ризик випадкового deploy.
- Наявність валідного plan не гарантує успішний apply. OCI network, IAM, ESO, Workload Identity та cloud deployment потребують інтеграційної перевірки.
- Поточні `.test` домени, self-signed TLS, mutable image tags, локальний Docker socket та інформаційний Trivy є свідомими демонстраційними компромісами.
- Деякі конфігурації містять namespace/region конкретної tenancy; для перенесення їх необхідно параметризувати або замінити. OCI namespace не є паролем, але є ідентифікатором середовища.

## 13. Що додати для production

| Напрям | Рекомендації |
|---|---|
| Observability | Prometheus, Grafana, Alertmanager, OCI Monitoring, SLO/SLI та алерти |
| Logging | Централізовані логи через Fluent Bit / OpenTelemetry та OCI Logging або OpenSearch |
| Backup / DR | Перевірка відновлення ADB, політики retention, резервні копії Kubernetes та state, RPO/RTO |
| Security | Окремі identities DEV/PROD, мінімізація IAM/NSG, CMK, rotation, audit, NetworkPolicy із сумісним CNI, довірений TLS, WAF |
| Supply chain | Pin image digests, перевірка checksum/signature інструментів, SBOM, Cosign, immutable OCIR tags, обов'язковий vulnerability gate |
| CI/CD | Ізольовані ephemeral agents без host Docker socket, окремі build/deploy identities, promotion одного digest, GitOps або контрольований rollback |
| Availability | HPA, cluster autoscaler, PDB, topology spread, розподіл між AD/FD, перевірка capacity та навантаження |
| Terraform | Review plan у PR, контрольоване apply, перевірка locking/concurrency, drift detection, окремий IAM bootstrap |
| Secrets | Перевірка реальної ESO/Workload Identity, rotation, обмеження читання Kubernetes Secrets, аудит доступу |
| Cost | OCI Budgets, alerts, tagging, контроль LB/ADB/compute usage |

## 14. Відповідність тестовому завданню

| Вимога | Реалізація |
|---|---|
| Модульна OCI infrastructure | network, oke, database та додаткові модулі |
| Remote state / DEV / PROD | OCI Object Storage backend, незалежні root modules |
| Helm Deployment, Service, Ingress, TLS | helm/group107-app, cert-manager, локальний тест |
| CI/CD lint, build, OCIR, Helm | Jenkinsfile, перевірений LOCAL pipeline та OCIR push |
| Secrets поза Git | Jenkins Credentials, локальні ignored files, ESO/Vault configuration |
| Workload Identity | PROD IAM policies, ServiceAccount, тестовий Job |
| Security checks | pre-commit, TFLint, Checkov, Trivy, Gitleaks |

Проєкт демонструє повний локальний цикл доставки та підготовлену IaC-конфігурацію OCI без необхідності розгортати платну інфраструктуру. Реальний cloud deploy залишається наступним етапом інтеграційної перевірки.
