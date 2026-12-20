using System;
using Microsoft.EntityFrameworkCore.Migrations;
using Npgsql.EntityFrameworkCore.PostgreSQL.Metadata;

#nullable disable

namespace MatriKavach.Api.Migrations
{
    /// <inheritdoc />
    public partial class DistrictInsights : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "FacilityId",
                table: "CaseEvents",
                type: "text",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "Reply",
                table: "CaseEvents",
                type: "integer",
                nullable: true);

            migrationBuilder.CreateTable(
                name: "CapacityEvents",
                columns: table => new
                {
                    Id = table.Column<int>(type: "integer", nullable: false)
                        .Annotation("Npgsql:ValueGenerationStrategy", NpgsqlValueGenerationStrategy.IdentityByDefaultColumn),
                    FacilityId = table.Column<string>(type: "text", nullable: false),
                    IsFull = table.Column<bool>(type: "boolean", nullable: false),
                    At = table.Column<DateTime>(type: "timestamp with time zone", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CapacityEvents", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "CheckinHistory",
                columns: table => new
                {
                    Id = table.Column<int>(type: "integer", nullable: false)
                        .Annotation("Npgsql:ValueGenerationStrategy", NpgsqlValueGenerationStrategy.IdentityByDefaultColumn),
                    FacilityId = table.Column<string>(type: "text", nullable: false),
                    ItemsJson = table.Column<string>(type: "text", nullable: false),
                    BloodUnitsJson = table.Column<string>(type: "text", nullable: false),
                    NursesOnDuty = table.Column<int>(type: "integer", nullable: false),
                    Time = table.Column<DateTime>(type: "timestamp with time zone", nullable: false),
                    Source = table.Column<string>(type: "text", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CheckinHistory", x => x.Id);
                });

            migrationBuilder.CreateIndex(
                name: "IX_CaseEvents_Type_Time",
                table: "CaseEvents",
                columns: new[] { "Type", "Time" });

            migrationBuilder.CreateIndex(
                name: "IX_CapacityEvents_FacilityId_At",
                table: "CapacityEvents",
                columns: new[] { "FacilityId", "At" });

            migrationBuilder.CreateIndex(
                name: "IX_CheckinHistory_FacilityId_Time",
                table: "CheckinHistory",
                columns: new[] { "FacilityId", "Time" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "CapacityEvents");

            migrationBuilder.DropTable(
                name: "CheckinHistory");

            migrationBuilder.DropIndex(
                name: "IX_CaseEvents_Type_Time",
                table: "CaseEvents");

            migrationBuilder.DropColumn(
                name: "FacilityId",
                table: "CaseEvents");

            migrationBuilder.DropColumn(
                name: "Reply",
                table: "CaseEvents");
        }
    }
}
