using System.Security.Cryptography;
using MatriKavach.Api.Data;
using MatriKavach.Api.Data.Entities;
using MatriKavach.Api.Dtos;
using Microsoft.EntityFrameworkCore;

namespace MatriKavach.Api.Services;

public enum AuthError { None, Invalid, Exists, WrongPassword, NotFound }

public class AuthService(AppDbContext db)
{
    public const string Nurse = "nurse";
    public const string Labour = "labour";
    public const string Ambulance = "ambulance";
    // the district officer only reads reports: no calls, no case actions
    public const string District = "district";
    static readonly string[] Roles = [Nurse, Labour, Ambulance, District];

    // "+91 90000 00001" and "9000000001" are the same phone
    public static string CleanPhone(string phone)
    {
        var digits = new string((phone ?? "").Where(char.IsDigit).ToArray());
        return digits.Length > 10 ? digits[^10..] : digits;
    }

    public async Task<(AccountDto? res, AuthError err)> Register(RegisterRequest req)
    {
        string phone = CleanPhone(req.Phone);
        string role = (req.Role ?? "").Trim().ToLowerInvariant();
        if (phone.Length != 10 || string.IsNullOrWhiteSpace(req.Name) || !Roles.Contains(role) || !ValidPassword(req.Password)) return (null, AuthError.Invalid);
        if (role == Labour && (req.FacilityId == null || !await db.Facilities.AnyAsync(f => f.Id == req.FacilityId))) return (null, AuthError.Invalid);
        if (await db.Accounts.AnyAsync(a => a.Phone == phone)) return (null, AuthError.Exists);
        var account = new Account { Phone = phone, Name = req.Name.Trim(), Role = role, FacilityId = role == Labour ? req.FacilityId : null };
        SetPassword(account, req.Password);
        db.Accounts.Add(account);
        await db.SaveChangesAsync();
        return (ToDto(account), AuthError.None);
    }

    public async Task<AuthError> ChangePassword(SetPasswordRequest req)
    {
        if (!ValidPassword(req.Password)) return AuthError.Invalid;
        string phone = CleanPhone(req.Phone);
        var account = await db.Accounts.FirstOrDefaultAsync(a => a.Phone == phone);
        if (account == null) return AuthError.NotFound;
        SetPassword(account, req.Password);
        // a new password signs every phone out of this account
        db.Sessions.RemoveRange(await db.Sessions.Where(s => s.AccountId == account.Id).ToListAsync());
        await db.SaveChangesAsync();
        return AuthError.None;
    }

    public async Task<(LoginResponse? res, AuthError err)> Login(LoginRequest req)
    {
        string phone = CleanPhone(req.Phone);
        var account = await db.Accounts.AsNoTracking().FirstOrDefaultAsync(a => a.Phone == phone);
        if (account == null || string.IsNullOrEmpty(req.Password)) return (null, AuthError.WrongPassword);
        string hash = Hash(req.Password, Convert.FromBase64String(account.PasswordSalt));
        if (!CryptographicOperations.FixedTimeEquals(Convert.FromBase64String(hash), Convert.FromBase64String(account.PasswordHash))) return (null, AuthError.WrongPassword);
        var session = new Session { Token = Convert.ToHexString(RandomNumberGenerator.GetBytes(32)), AccountId = account.Id };
        db.Sessions.Add(session);
        await db.SaveChangesAsync();
        return (new LoginResponse(session.Token, ToDto(account)), AuthError.None);
    }

    // the account a saved token belongs to, or null when it was signed out
    public async Task<AccountDto?> Me(string? token)
    {
        if (string.IsNullOrWhiteSpace(token)) return null;
        var session = await db.Sessions.FirstOrDefaultAsync(s => s.Token == token);
        if (session == null) return null;
        var account = await db.Accounts.AsNoTracking().FirstOrDefaultAsync(a => a.Id == session.AccountId);
        if (account == null) return null;
        session.LastSeenAt = DateTime.UtcNow;
        await db.SaveChangesAsync();
        return ToDto(account);
    }

    public async Task Logout(string? token)
    {
        var session = await db.Sessions.FirstOrDefaultAsync(s => s.Token == token);
        if (session == null) return;
        db.Sessions.Remove(session);
        await db.SaveChangesAsync();
    }

    public async Task<List<AccountDto>> All() => (await db.Accounts.AsNoTracking().OrderBy(a => a.Id).ToListAsync()).Select(ToDto).ToList();

    static bool ValidPassword(string? password) => password != null && password.Length >= 8;

    static void SetPassword(Account a, string password)
    {
        byte[] salt = RandomNumberGenerator.GetBytes(16);
        a.PasswordSalt = Convert.ToBase64String(salt);
        a.PasswordHash = Hash(password, salt);
    }

    static string Hash(string password, byte[] salt) => Convert.ToBase64String(Rfc2898DeriveBytes.Pbkdf2(password, salt, 100_000, HashAlgorithmName.SHA256, 32));

    // the call system knows the ambulance as the "driver" party
    static string PartyOf(Account a) => a.Role switch
    {
        Labour => PartyDirectory.LabourPrefix + a.FacilityId,
        Ambulance => PartyDirectory.Driver,
        Nurse => PartyDirectory.Nurse,
        // the district officer and any unknown role get no call party
        _ => "",
    };

    static AccountDto ToDto(Account a) => new(a.Phone, a.Name, a.Role, a.FacilityId, PartyOf(a));
}