var app = WebApplication.CreateBuilder(args).Build();
app.MapGet("/health", () => Results.Ok(new { backend = "vm-docker-csharp", status = "ok" }));
app.Run();
