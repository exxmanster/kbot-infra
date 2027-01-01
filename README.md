# kbot-infra

Terraform для [kbot](https://github.com/exxmanster/kbot): кластер Kubernetes і [Flux](https://fluxcd.io/), який сам розгортає й оновлює бота з Git.

## Структура

```text
gke/                   робоче середовище: GKE у Google Cloud, стан у GCS, Flux → flux-gitops/clusters/gke
kind/                  тестове середовище: локальний kind, репозиторій flux-gitops, Flux → flux-gitops/clusters/kind
modules/kind-cluster/  власний модуль kind
```

| Модуль | Джерело | Що робить |
|---|---|---|
| `gke_cluster` | [exxmanster/tf-google-gke-cluster](https://github.com/exxmanster/tf-google-gke-cluster) | кластер GKE з окремим пулом вузлів |
| `kind_cluster` | [`modules/kind-cluster`](modules/kind-cluster) | кластер kind у Docker |
| `tls_private_key` | [den-vasyliev/tf-hashicorp-tls-keys](https://github.com/den-vasyliev/tf-hashicorp-tls-keys) | ключ ECDSA для deploy key Flux |
| `github_repository` | [den-vasyliev/tf-github-repository](https://github.com/den-vasyliev/tf-github-repository) | репозиторій [flux-gitops](https://github.com/exxmanster/flux-gitops) і deploy key із правом запису |
| `flux_bootstrap_git` | провайдер [fluxcd/flux](https://registry.terraform.io/providers/fluxcd/flux/latest) | ставить Flux у кластер і комітить його маніфести в `clusters/<кластер>` |

Чому свій модуль kind, а не [den-vasyliev/tf-kind-cluster](https://github.com/den-vasyliev/tf-kind-cluster): той пише kubeconfig у `~/.kube/config` і перемикає поточний контекст, а цей пише його в `kind/kubeconfig` і фіксує образ вузла (`kindest/node:v1.37.0`).

Flux ходить у репозиторій по SSH з власним deploy key. GitHub-токен потрібен лише Terraform, щоб створити репозиторій і ключ, і в кластер він не потрапляє. Тому замість модуля `tf-fluxcd-flux-bootstrap`, який передає Flux токен по HTTPS, провайдер `flux` налаштовано прямо в середовищах, як в [офіційному прикладі github-via-ssh](https://github.com/fluxcd/terraform-provider-flux/tree/main/examples/github-via-ssh).

## Як зміна доходить до кластера

```mermaid
flowchart LR
  dev[push у kbot/develop] --> ci[GitHub Actions: тести, образ у ghcr.io]
  ci --> cd[GitHub Actions: новий тег у helm/values.yaml]
  cd --> src[Flux GitRepository kbot бачить коміт]
  src --> hr[HelmRelease kbot оновлює реліз]
  hr --> pod[новий под kbot]
```

Маніфести kbot лежать у [flux-gitops/apps/kbot](https://github.com/exxmanster/flux-gitops/tree/main/apps/kbot). `HelmRelease` бере чарт `./helm` прямо з репозиторію kbot з `reconcileStrategy: Revision`, тож Flux оновлює реліз на кожен новий коміт у `develop`, і для цього не треба міняти версію чарту.

## Тестове середовище: kind

Потрібні Docker, Terraform ≥ 1.6, [flux](https://fluxcd.io/flux/installation/) і `gh`, в якому ви вже ввійшли.

```bash
cd kind
export TF_VAR_GITHUB_TOKEN=$(gh auth token)   # токен лише в змінній оточення
terraform init
terraform apply

export KUBECONFIG=$PWD/kubeconfig
kubectl -n kbot create secret generic kbot --from-literal=token=<токен від @BotFather>
flux get all -A
```

Токен бота не зберігається ні в Git, ні в стані Terraform: секрет `kbot` створюється окремою командою.

### Результат тесту (1 січня 2027)

`terraform apply` у `kind/`: `Apply complete! Resources: 5 added` (кластер, ключ, репозиторій, deploy key, Flux). Flux сам закомітив свої маніфести в [flux-gitops/clusters/kind/flux-system](https://github.com/exxmanster/flux-gitops/tree/main/clusters/kind/flux-system). Потім у flux-gitops додано [apps/kbot](https://github.com/exxmanster/flux-gitops/tree/main/apps/kbot), і за 75 секунд після push kbot уже працював у кластері.

Повний цикл на зміні коду: у kbot додано команду `/uptime` ([58e78b3](https://github.com/exxmanster/kbot/commit/58e78b3)).

| Час | Що сталося |
|---|---|
| 18:49:27 | push `58e78b3` у `kbot/develop` |
| 18:50:33 | GitHub Actions: тести, образ `ghcr.io/exxmanster/kbot:v1.1.0-58e78b3-linux-amd64`, коміт тегу [`ce38af9 Deploy v1.1.0-58e78b3`](https://github.com/exxmanster/kbot/commit/ce38af9) |
| 18:50:53 | Flux GitRepository `kbot` отримав `develop@sha1:ce38af9d` |
| 18:50:58 | `Helm upgrade succeeded for release kbot/kbot.v3 with chart kbot@0.2.0+ce38af9d21be` |
| 18:50:59 | новий под готовий: `kbot v1.1.0-58e78b3 started as @dtkbotedu_bot` |

Від push до нового пода пройшло близько півтори хвилини, і вручну нічого не запускалося.

```text
$ flux get all -A
flux-system  gitrepository/flux-system  main@sha1:0d4d0495     True  stored artifact for revision 'main@sha1:0d4d0495'
kbot         gitrepository/kbot         develop@sha1:ce38af9d  True  stored artifact for revision 'develop@sha1:ce38af9d'
kbot         helmchart/kbot-kbot        0.2.0+ce38af9d21be     True  packaged 'kbot' chart with version '0.2.0+ce38af9d21be'
kbot         helmrelease/kbot           0.2.0+ce38af9d21be     True  Helm upgrade succeeded for release kbot/kbot.v3 with chart kbot@0.2.0+ce38af9d21be
flux-system  kustomization/flux-system  main@sha1:0d4d0495     True  Applied revision: main@sha1:0d4d0495
flux-system  kustomization/kbot         main@sha1:0d4d0495     True  Applied revision: main@sha1:0d4d0495
```

Прибрати кластер і лишити репозиторій із маніфестами:

```bash
terraform state rm module.github_repository   # інакше destroy видалить і flux-gitops
terraform destroy
```

## Робоче середовище: GKE

```bash
gcloud storage buckets create gs://kbot-tfstate-exxmanster --location=us-central1 --uniform-bucket-level-access
gcloud storage buckets update gs://kbot-tfstate-exxmanster --versioning

cd gke
cp vars.tfvars.example vars.tfvars              # ваш GOOGLE_PROJECT
export TF_VAR_GITHUB_TOKEN=$(gh auth token)
terraform init                                  # бекенд GCS з backend.tf
terraform fmt -check && terraform validate
terraform plan -var-file=vars.tfvars
infracost scan .
terraform apply -var-file=vars.tfvars
terraform show
terraform destroy -var-file=vars.tfvars
```

Кошторис Infracost для `gke/` з типовими значеннями: $130 на місяць (керування кластером $73 і 2 × `e2-medium` $57). Безкоштовний рівень GKE покриває плату за керування одним зональним кластером, тож на практиці лишається вартість вузлів.

Чесна примітка: у мене немає проєкту GCP з білінгом, тому `gke/` перевірено лише `terraform init -backend=false`, `terraform validate` та Infracost. `plan` і `apply` для GKE не запускались. Повністю, з `apply`, перевірено середовище `kind/`.

## Що не потрапляє в репозиторій

- `*.tfstate` і `.terraform/`: стан містить ключі кластера й приватний deploy key. Для GKE стан лежить у GCS, для kind — локально.
- `vars.tfvars`: справжні значення змінних. У репозиторії є лише `vars.tfvars.example`.
- `kind/kubeconfig`.
- Токени: GitHub-токен передається через `TF_VAR_GITHUB_TOKEN`, токен бота — у секреті Kubernetes.
