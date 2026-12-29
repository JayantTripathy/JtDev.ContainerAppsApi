# Stage 1: build and publish with the full .NET 10 SDK
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src

# Restore first, so this layer is cached when only code changes
COPY src/JtDev.ContainerAppsApi/JtDev.ContainerAppsApi.csproj src/JtDev.ContainerAppsApi/
RUN dotnet restore src/JtDev.ContainerAppsApi/JtDev.ContainerAppsApi.csproj

COPY . .
RUN dotnet publish src/JtDev.ContainerAppsApi/JtDev.ContainerAppsApi.csproj \
    -c Release -o /app/publish --no-restore

# Stage 2: small runtime image, no SDK inside
FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS final
WORKDIR /app

# The commit SHA from GitHub Actions, shown by the "/" endpoint
ARG APP_VERSION=local
ENV APP_VERSION=$APP_VERSION

COPY --from=build /app/publish .

# .NET 8+ images listen on port 8080 and run as the non-root "app" user
EXPOSE 8080
USER $APP_UID
ENTRYPOINT ["dotnet", "JtDev.ContainerAppsApi.dll"]
