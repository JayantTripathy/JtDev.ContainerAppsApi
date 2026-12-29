#!/usr/bin/env bash
# One-time Azure setup for JtDev.ContainerAppsApi.
# Run it in Azure Cloud Shell (Bash) or any terminal with the Azure CLI, after `az login`.
# Change GITHUB_REPO to your own repo, and ACR_NAME to a name nobody else uses.
set -euo pipefail

GITHUB_REPO="JayantTripathy/JtDev.ContainerAppsApi"
LOCATION="centralindia"
RESOURCE_GROUP="rg-jtdev-aca"
ACR_NAME="jtdevaca$RANDOM"          # must be globally unique, lowercase letters and digits
CONTAINER_ENV="cae-jtdev"
IDENTITY="id-jtdev-api"
GITHUB_APP_NAME="gh-jtdev-containerapps"

echo "1/7 Register the resource providers (safe to run again)"
az extension add --name containerapp --upgrade --only-show-errors
az provider register --namespace Microsoft.App --wait
az provider register --namespace Microsoft.OperationalInsights --wait
az provider register --namespace Microsoft.ContainerRegistry --wait
az provider register --namespace Microsoft.ManagedIdentity --wait

echo "2/7 Resource group"
az group create -n "$RESOURCE_GROUP" -l "$LOCATION" -o none

echo "3/7 Container registry (Basic)"
az acr create -n "$ACR_NAME" -g "$RESOURCE_GROUP" --sku Basic -o none

echo "4/7 Container Apps environment"
az containerapp env create -n "$CONTAINER_ENV" -g "$RESOURCE_GROUP" -l "$LOCATION" -o none

echo "5/7 Identity the app uses to pull images (AcrPull)"
az identity create -n "$IDENTITY" -g "$RESOURCE_GROUP" -o none
IDENTITY_PRINCIPAL=$(az identity show -n "$IDENTITY" -g "$RESOURCE_GROUP" --query principalId -o tsv)
ACR_ID=$(az acr show -n "$ACR_NAME" --query id -o tsv)
az role assignment create --assignee-object-id "$IDENTITY_PRINCIPAL" \
  --assignee-principal-type ServicePrincipal --role AcrPull --scope "$ACR_ID" -o none

echo "6/7 Identity GitHub Actions signs in with (OIDC, no password)"
APP_ID=$(az ad app create --display-name "$GITHUB_APP_NAME" --query appId -o tsv)
az ad sp create --id "$APP_ID" -o none
# GitHub can send the repo name in two forms, so trust both:
#   repo:OWNER/REPO:ref:refs/heads/main
#   repo:OWNER@OWNER_ID/REPO@REPO_ID:ref:refs/heads/main   (newer form, with ID numbers)
add_credential() {
  az ad app federated-credential create --id "$APP_ID" --parameters "{
    \"name\": \"$1\",
    \"issuer\": \"https://token.actions.githubusercontent.com\",
    \"subject\": \"$2\",
    \"audiences\": [\"api://AzureADTokenExchange\"]
  }" -o none
}
add_credential "github-main" "repo:${GITHUB_REPO}:ref:refs/heads/main"
REPO_JSON=$(curl -fsSL "https://api.github.com/repos/${GITHUB_REPO}" || true)
REPO_ID=$(echo "$REPO_JSON" | grep -m1 '"id":' | tr -dc '0-9')
OWNER_ID=$(echo "$REPO_JSON" | sed -n '/"owner"/,/}/p' | grep -m1 '"id":' | tr -dc '0-9')
if [ -n "$REPO_ID" ] && [ -n "$OWNER_ID" ]; then
  OWNER=${GITHUB_REPO%%/*}; REPO=${GITHUB_REPO##*/}
  add_credential "github-main-ids" "repo:${OWNER}@${OWNER_ID}/${REPO}@${REPO_ID}:ref:refs/heads/main"
else
  echo "  Note: could not read the repo IDs from GitHub (create the repo first)."
  echo "  If sign-in fails with AADSTS700213, add a credential for the subject shown in the error."
fi

echo "7/7 Let GitHub Actions deploy to this resource group and push images"
RG_ID=$(az group show -n "$RESOURCE_GROUP" --query id -o tsv)
az role assignment create --assignee "$APP_ID" --role Contributor --scope "$RG_ID" -o none
az role assignment create --assignee "$APP_ID" --role AcrPush --scope "$ACR_ID" -o none

echo
echo "Done. Add these in GitHub: Settings > Secrets and variables > Actions"
echo "  Secret   AZURE_CLIENT_ID       = $APP_ID"
echo "  Secret   AZURE_TENANT_ID       = $(az account show --query tenantId -o tsv)"
echo "  Secret   AZURE_SUBSCRIPTION_ID = $(az account show --query id -o tsv)"
echo "  Variable ACR_NAME              = $ACR_NAME"
