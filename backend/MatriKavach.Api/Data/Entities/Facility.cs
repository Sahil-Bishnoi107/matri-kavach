namespace MatriKavach.Api.Data.Entities;

public class Facility
{
    public string Id { get; set; } = "";
    public string Name { get; set; } = "";
    public string ShortName { get; set; } = "";
    public string Kind { get; set; } = "hospital"; // hospital | fallback
    public double Km { get; set; }
    public double Lat { get; set; }
    public double Lng { get; set; }
    public string InCharge { get; set; } = "";
    public string Phone { get; set; } = "";
    public DateTime? FullAt { get; set; }

    public bool IsHospital => Kind == "hospital";
}

public class Phc
{
    public string Id { get; set; } = "";
    public string Name { get; set; } = "";
    public double Lat { get; set; }
    public double Lng { get; set; }
    public string Nurse { get; set; } = "";
    public string Phone { get; set; } = "";
}

public class Ambulance
{
    public string Id { get; set; } = "";
    public string Name { get; set; } = "";
    public string DriverPhone { get; set; } = "";
    public string EmtPhone { get; set; } = "";
}
