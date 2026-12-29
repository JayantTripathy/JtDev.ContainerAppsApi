# JtDev.ContainerAppsApi

Deploy a **.NET 10 minimal API** to **Azure Container Apps** with **GitHub Actions**, step by step.
Every push to `main` builds a Docker image, pushes it to Azure Container Registry and rolls out a new revision. GitHub signs in to Azure with **OpenID Connect**, so no Azure password or key is stored anywhere in GitHub.

📖 **Full step-by-step guide:** [Deploy a .NET 10 API to Azure Container Apps with GitHub Actions](https://jayanttripathy.com/deploy-dotnet-10-api-azure-container-apps-github-actions/)

---

## What's inside

| Path | What it is |
|---|---|
| `src/JtDev.ContainerAppsApi/` | The API: `/`, `/api/products`, `/api/products/{id}`, `/health` |
| `Dockerfile` | Multi-stage build: .NET 10 SDK to build, ASP.NET 10 runtime to run, port 8080, non-root user |
| `.dockerignore` | Keeps `bin`, `obj` and `.git` out of the image |
| `setup/azure-setup.sh` | One-time Azure setup: resource group, registry, Container Apps environment, identities and roles |
| `.github/workflows/deploy.yml` | Build, push and deploy on every push to `main` |

The `/` endpoint shows which version and which Container Apps revision answered:

```json
{"app":"JtDev.ContainerAppsApi","version":"8c2f9fb","dotnet":"10.0.16","containerApp":"jtdev-api","revision":"jtdev-api--9bh5dsx","replica":"jtdev-api--9bh5dsx-65bd8b8b88-2zvvv"}
```

## Folder layout

The outer folder is the repo root. Run `docker`, `git` and the setup script from here.

```
JtDev.ContainerAppsApi/              ← repo root
├── Dockerfile
├── .dockerignore
├── setup/azure-setup.sh
├── .github/workflows/deploy.yml
└── src/
    └── JtDev.ContainerAppsApi/      ← the C# project
        ├── JtDev.ContainerAppsApi.csproj
        └── Program.cs
```

## Prerequisites

- An Azure subscription (a free account works)
- A GitHub account
- [.NET 10 SDK](https://dotnet.microsoft.com/download/dotnet/10.0)
- [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli), or use Azure Cloud Shell
- Git (on Windows: Git for Windows, which includes Git Bash)
- Docker Desktop is **optional**: GitHub Actions builds the image for you

## Quick start

### 1. Run it locally

```bash
dotnet run --project src/JtDev.ContainerAppsApi
```

Optional, with Docker (from the repo root):

```bash
docker build -t jtdev-api .
docker run --rm -p 8080:8080 jtdev-api
```

Then open http://localhost:8080/.

### 2. Use your own copy

Fork this repo, or create an **empty, public** repo and push this code to it.
The setup script reads the repo's ID numbers from GitHub, so the repo must exist (and be public) before step 3.

### 3. Create the Azure resources (once)

Open `setup/azure-setup.sh` and set `GITHUB_REPO` to `YOUR-USER/YOUR-REPO`. Then sign in and run it:

| Where | Commands |
|---|---|
| Azure Cloud Shell (Bash) | upload the script, then `bash azure-setup.sh` |
| Windows PowerShell | `az login`<br>`$env:MSYS_NO_PATHCONV = "1"`<br>`& "C:\Program Files\Git\bin\bash.exe" setup/azure-setup.sh` |
| Windows Git Bash | `az login`<br>`MSYS_NO_PATHCONV=1 bash setup/azure-setup.sh` |
| macOS / Linux | `az login`<br>`bash setup/azure-setup.sh` |

It takes about 5 minutes and ends by printing four values.

### 4. Add them to GitHub

In your repo: **Settings → Secrets and variables → Actions**

| Tab | Name | Value |
|---|---|---|
| Secrets | `AZURE_CLIENT_ID` | printed by the script |
| Secrets | `AZURE_TENANT_ID` | printed by the script |
| Secrets | `AZURE_SUBSCRIPTION_ID` | printed by the script |
| **Variables** | `ACR_NAME` | printed by the script (a variable, **not** a secret) |

### 5. Push to `main`

Open the **Actions** tab and watch *Build and deploy to Azure Container Apps*.
The first run takes about 3 minutes; later runs about 2 minutes. The run summary shows your live `https://…azurecontainerapps.io` address.

## Common problems

| Error | Fix |
|---|---|
| `failed to compute cache key … .csproj: not found` | Run `docker build` from the repo root, not from inside `src` |
| `open Dockerfile: no such file or directory` | The `Dockerfile` must be in the repo root (and not named `Dockerfile.txt`) |
| `MissingSubscriptionRegistration` | `az provider register --namespace <name from the error> --wait`, then run the script again |
| `AADSTS700213: No matching federated identity record` | Add a federated credential for the exact subject in the error (GitHub may send `repo:OWNER@ID/REPO@ID:…`) |
| `The ACR_NAME variable is empty` | Add `ACR_NAME` on the **Variables** tab, not Secrets |

The blog post explains each one with screenshots: [Problems I hit when I ran this](https://jayanttripathy.com/deploy-dotnet-10-api-azure-container-apps-github-actions/#problems-i-hit).

## Cost and clean-up

Container Apps has a free monthly allowance, and this app scales to zero when idle. The **Basic container registry costs about US$5 a month** while it exists.
When you are done, delete everything:

```bash
az group delete -n rg-jtdev-aca --yes --no-wait
az ad app delete --id <AZURE_CLIENT_ID>
```

## Using .NET 11?

Change `net10.0` to `net11.0` in the project file, and `10.0` to `11.0` in the two `FROM` lines of the `Dockerfile`.

---

Made by [Jayant Tripathy](https://jayanttripathy.com) · JT Dev · *Simplifying .NET, AI and Cloud*
