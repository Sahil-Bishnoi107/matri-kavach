using MatriKavach.Api.Data.Entities;
using Microsoft.EntityFrameworkCore;

namespace MatriKavach.Api.Data;

public class AppDbContext(DbContextOptions<AppDbContext> options) : DbContext(options)
{
    public DbSet<Facility> Facilities => Set<Facility>();
    public DbSet<Phc> Phcs => Set<Phc>();
    public DbSet<Ambulance> Ambulances => Set<Ambulance>();
    public DbSet<Checkin> Checkins => Set<Checkin>();
    public DbSet<ReferralCase> Cases => Set<ReferralCase>();
    public DbSet<CaseEventLog> CaseEvents => Set<CaseEventLog>();

    public DbSet<CallLog> CallLogs => Set<CallLog>();
    public DbSet<DeviceToken> DeviceTokens => Set<DeviceToken>();
    public DbSet<Account> Accounts => Set<Account>();
    public DbSet<Session> Sessions => Set<Session>();
    public DbSet<CheckinHistory> CheckinHistory => Set<CheckinHistory>();
    public DbSet<CapacityEvent> CapacityEvents => Set<CapacityEvent>();

    public const string OpenAmbulanceFilter = "\"AmbulanceId\" IS NOT NULL AND \"Status\" IN ('SENT', 'ESCALATED', 'CONFIRMED', 'TEAM_READY', 'ARRIVED')";

    protected override void OnModelCreating(ModelBuilder b)
    {
        b.Entity<Facility>().HasKey(f => f.Id);
        b.Entity<Phc>().HasKey(p => p.Id);
        b.Entity<Ambulance>().HasKey(a => a.Id);
        b.Entity<Checkin>().HasIndex(c => c.FacilityId).IsUnique();
        b.Entity<Checkin>().Ignore(c => c.Items).Ignore(c => c.BloodUnits);
        b.Entity<ReferralCase>().Ignore(c => c.Code).Ignore(c => c.IsOpen).Ignore(c => c.IsWaiting).Ignore(c => c.CanCancel);
        b.Entity<ReferralCase>().HasMany(c => c.Events).WithOne().HasForeignKey(e => e.ReferralCaseId).OnDelete(DeleteBehavior.Cascade);
        b.Entity<ReferralCase>().HasIndex(c => c.Status);
        // one open case per ambulance, enforced by the database
        b.Entity<ReferralCase>().HasIndex(c => c.AmbulanceId).IsUnique().HasFilter(OpenAmbulanceFilter).HasDatabaseName("IX_Cases_AmbulanceId_Open");
        b.Entity<CallLog>().Ignore(c => c.Channel);
        b.Entity<CallLog>().HasIndex(c => c.Status);
        b.Entity<DeviceToken>().HasIndex(d => d.Token).IsUnique();
        b.Entity<DeviceToken>().HasIndex(d => d.Party);
        b.Entity<Account>().HasIndex(a => a.Phone).IsUnique();
        b.Entity<Session>().HasIndex(s => s.Token).IsUnique();
        b.Entity<Session>().HasIndex(s => s.AccountId);
        b.Entity<CheckinHistory>().HasIndex(h => new { h.FacilityId, h.Time });
        b.Entity<CapacityEvent>().HasIndex(e => new { e.FacilityId, e.At });
        b.Entity<CaseEventLog>().HasIndex(e => new { e.Type, e.Time });
    }
}
