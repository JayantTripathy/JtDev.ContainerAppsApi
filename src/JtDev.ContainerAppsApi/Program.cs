var builder = WebApplication.CreateBuilder(args);

builder.Services.AddHealthChecks();

var app = builder.Build();

// A tiny in-memory list, so the API has something real to return.
Product[] products =
[
    new(1, "Mechanical keyboard", 4999m),
    new(2, "USB-D dock", 7499m),
    new(3, "27-inch-1 monitor", 18999m)
];

// Home: shows which version and which Container Apps revision answered.
// Azure Container Apps sets CONTAINER_APP_NAME, CONTAINER_APP_REVISION and
// CONTAINER_APP_REPLICA_NAME inside every container, so after each deploy
// you can see the new revision here.
app.MapGet("/", (IConfiguration config) => new
{
    app = "JtDev.ContainerAppsApi",
    version = config["APP_VERSION"] ?? "local",
    dotnet = Environment.Version.ToString(),
    containerApp = Environment.GetEnvironmentVariable("CONTAINER_APP_NAME") ?? "not running in Azure",
    revision = Environment.GetEnvironmentVariable("CONTAINER_APP_REVISION") ?? "-",
    replica = Environment.GetEnvironmentVariable("CONTAINER_APP_REPLICA_NAME") ?? Environment.MachineName
});

app.MapGet("/api/products", () => products);

app.MapGet("/api/products/{id:int}", (int id) =>
    products.FirstOrDefault(p => p.Id == id) is { } product
        ? Results.Ok(product)
        : Results.NotFound(new { message = $"Product {id} not found" }));

// Health endpoint for the Container Apps health probes.
app.MapHealthChecks("/health");

app.Run();

record Product(int Id, string Name, decimal Price);