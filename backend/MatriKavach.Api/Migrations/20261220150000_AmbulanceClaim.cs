using MatriKavach.Api.Data;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace MatriKavach.Api.Migrations
{
    // one open case per ambulance. If older test data already has two open cases on one ambulance the index is skipped
    // (with a notice) instead of stopping the server; the service still checks after every SEND.
    [DbContext(typeof(AppDbContext))]
    [Migration("20261220150000_AmbulanceClaim")]
    public partial class AmbulanceClaim : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql(@"
DO $$
BEGIN
    CREATE UNIQUE INDEX IF NOT EXISTS ""IX_Cases_AmbulanceId_Open"" ON ""Cases"" (""AmbulanceId"")
    WHERE ""AmbulanceId"" IS NOT NULL AND ""Status"" IN ('SENT', 'ESCALATED', 'CONFIRMED', 'TEAM_READY', 'ARRIVED');
EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'IX_Cases_AmbulanceId_Open not created: two open cases share an ambulance. Close one and restart.';
END $$;");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql(@"DROP INDEX IF EXISTS ""IX_Cases_AmbulanceId_Open"";");
        }
    }
}