namespace MatriKavach.Api.Data.Entities;

// someone who can sign in to the app: the PHC nurse, a labour room or an ambulance. The password is never stored, only its hash.
public class Account
{
    public int Id { get; set; }
    public string Phone { get; set; } = ""; // 10 digits, no spaces
    public string Name { get; set; } = "";
    public string Role { get; set; } = ""; // nurse | labour | ambulance | district
    public string? FacilityId { get; set; } // the hospital, for a labour room
    public string PasswordHash { get; set; } = "";
    public string PasswordSalt { get; set; } = "";
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}

// one signed-in phone: the app keeps the token and sends it back to stay signed in
public class Session
{
    public int Id { get; set; }
    public string Token { get; set; } = "";
    public int AccountId { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime LastSeenAt { get; set; } = DateTime.UtcNow;
}