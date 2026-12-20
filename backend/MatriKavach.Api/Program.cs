using MatriKavach.Api.Data;
using MatriKavach.Api.Helpers;
using MatriKavach.Api.Hubs;
using MatriKavach.Api.Services;
using Microsoft.EntityFrameworkCore;
using Npgsql;

var builder = WebApplication.CreateBuilder(args);
var config = builder.Configuration;

// Neon drops idle connections and suspends the database when quiet: recycle pooled connections before Neon kills them,
// keep live ones alive, and retry a query that hits a dropped connection instead of failing the request
var dbConnection = new NpgsqlConnectionStringBuilder(config.GetConnectionString("Default") ?? "")
{
    KeepAlive = 30,
    ConnectionIdleLifetime = 60,
};
builder.Services.AddDbContext<AppDbContext>(o => o.UseNpgsql(dbConnection.ConnectionString, npgsql => npgsql.EnableRetryOnFailure(3)));

builder.Services.AddScoped<DistrictService>();
builder.Services.AddScoped<ReferralService>();
builder.Services.AddHostedService<ReplyTimeoutWorker>();
builder.Services.AddSignalR();
builder.Services.AddSingleton<PresenceTracker>();
builder.Services.AddSingleton<AgoraTokenService>();
builder.Services.AddSingleton<PushService>();
builder.Services.AddScoped<PartyDirectory>();
builder.Services.AddScoped<CallService>();
builder.Services.AddScoped<AuthService>();
builder.Services.AddScoped<InsightsService>();
builder.Services.AddHostedService<MissedCallWorker>();

builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();

var app = builder.Build();

// secrets come from user-secrets (local) or environment variables (server), never appsettings.json
if (string.IsNullOrWhiteSpace(config.GetConnectionString("Default")))
    throw new InvalidOperationException("ConnectionStrings:Default is not set. Locally: dotnet user-secrets set \"ConnectionStrings:Default\" \"<neon connection string>\". On a server: env var ConnectionStrings__Default.");

// apply pending EF Core migrations on startup, then make sure the Devgarh district is there
using (var scope = app.Services.CreateScope())
{
    var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
    db.Database.Migrate();
    // hospitals, ambulances and the PHC are master data. Tonight's check-ins are only pre-filled when Seed:DemoCheckins is true,
    // otherwise a hospital shows "No check-in" until its labour room really checks in
    SeedData.Apply(db, config.GetValue<bool>("Seed:DemoCheckins")).GetAwaiter().GetResult();
}

app.UseRequestLogging();
app.UseSwagger();
app.UseSwaggerUI();

app.MapControllers();
app.MapHub<CallHub>("/hubs/calls");
app.MapGet("/", () => "Matri-Kavach API running");
// for UptimeRobot: cheap, never touches the database, so pings keep Render awake without waking Neon
app.MapGet("/api/health", (PushService push) => Results.Ok(new { status = "ok", time = DateTime.UtcNow, push = push.Enabled, build = config["BUILD_REF"] ?? "local", contract = 2 }));

app.Run();
