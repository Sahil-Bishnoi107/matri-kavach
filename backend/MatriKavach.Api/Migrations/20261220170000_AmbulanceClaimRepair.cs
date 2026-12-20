using MatriKavach.Api.Data;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace MatriKavach.Api.Migrations
{
    // AmbulanceClaim skipped its index when old data had two open cases on one ambulance, and never tried again.
    // This repair runs once on every database: the earliest open case keeps the ambulance, any later one loses it
    // (with a timeline line telling the nurse to call 108 control), then the index is built for real. No error is swallowed.
    [DbContext(typeof(AppDbContext))]
    [Migration("20261220170000_AmbulanceClaimRepair")]
    public partial class AmbulanceClaimRepair : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql(@"
WITH open_cases AS (
    SELECT ""Id"", ""AmbulanceId"", ROW_NUMBER() OVER (PARTITION BY ""AmbulanceId"" ORDER BY ""SentAt"" NULLS LAST, ""Id"") AS n
    FROM ""Cases""
    WHERE ""AmbulanceId"" IS NOT NULL AND ""Status"" IN ('SENT', 'ESCALATED', 'CONFIRMED', 'TEAM_READY', 'ARRIVED')
),
moved AS (
    UPDATE ""Cases"" c SET ""AmbulanceId"" = NULL
    FROM open_cases o
    WHERE c.""Id"" = o.""Id"" AND o.n > 1
    RETURNING c.""Id"", o.""AmbulanceId""
)
INSERT INTO ""CaseEvents"" (""ReferralCaseId"", ""Time"", ""Actor"", ""Type"", ""Text"")
SELECT ""Id"", now(), 'System', 'AMBULANCE', 'Ambulance ' || ""AmbulanceId"" || ' was also on an older open case, so it was taken off this one. Call 108 control.'
FROM moved;

DROP INDEX IF EXISTS ""IX_Cases_AmbulanceId_Open"";
CREATE UNIQUE INDEX ""IX_Cases_AmbulanceId_Open"" ON ""Cases"" (""AmbulanceId"")
WHERE ""AmbulanceId"" IS NOT NULL AND ""Status"" IN ('SENT', 'ESCALATED', 'CONFIRMED', 'TEAM_READY', 'ARRIVED');");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
        }
    }
}