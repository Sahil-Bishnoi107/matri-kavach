namespace MatriKavach.Api.Services;

public record EmergencyDef(string Id, string Label, string[] Requires, bool NeedsBlood, bool Routed);

// Signed readiness checklists: what each emergency needs from a hospital tonight. Mirrors the app's list.
public static class Checklists
{
    public static readonly string[] BloodGroups = ["A+", "A-", "B+", "B-", "O+", "O-", "AB+", "AB-"];

    public static readonly string[] ItemIds =
    [
        "obstetrician", "anaesthetist", "paed", "theatre", "bed", "hdu", "sncu", "blood", "uterotonics", "iv", "mgso4", "antihtn", "antibiotics", "airway", "lab", "usg", "newborn",
    ];

    public static readonly Dictionary<string, string> Short = new()
    {
        ["obstetrician"] = "obstetrician", ["anaesthetist"] = "anaesthetist", ["paed"] = "paediatrician", ["theatre"] = "free theatre", ["bed"] = "post-op bed",
        ["hdu"] = "HDU bed", ["sncu"] = "SNCU bed", ["blood"] = "blood", ["uterotonics"] = "uterotonics", ["iv"] = "IV fluids", ["mgso4"] = "magnesium sulphate",
        ["antihtn"] = "BP drugs", ["antibiotics"] = "IV antibiotics", ["airway"] = "oxygen and monitor", ["lab"] = "emergency lab", ["usg"] = "ultrasound", ["newborn"] = "newborn corner",
    };

    public static readonly List<EmergencyDef> Emergencies =
    [
        new("pph", "Heavy bleeding after delivery", ["blood", "obstetrician", "anaesthetist", "theatre", "uterotonics", "iv", "bed"], true, true),
        new("eclampsia", "Fits or eclampsia", ["mgso4", "antihtn", "obstetrician", "anaesthetist", "airway", "lab", "theatre", "hdu", "newborn"], false, true),
        new("obstructed", "Obstructed labour", ["obstetrician", "anaesthetist", "theatre", "blood", "iv", "antibiotics", "newborn", "bed"], true, true),
        new("aph", "Bleeding before delivery", ["obstetrician", "anaesthetist", "blood", "theatre", "iv", "airway", "usg", "newborn"], true, true),
        new("sepsis", "Fever after delivery", ["antibiotics", "iv", "airway", "lab", "obstetrician", "anaesthetist", "theatre", "hdu"], false, true),
        new("newborn", "Newborn emergency", ["paed", "sncu", "airway", "newborn"], false, true),
        new("other", "Other", [], false, false),
    ];

    public static EmergencyDef? Emergency(string id) => Emergencies.FirstOrDefault(e => e.Id == id);
}
